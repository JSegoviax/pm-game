// Sound for the web build, above all on an iPad (Safari, or the Claude app's page).
//
// iPads start Web Audio silent: an AudioContext begins "suspended", and only a tap may start it.
// iPadOS can also stop a running one ("interrupted") when the app goes to the background, a call
// comes in or the screen locks, and it doesn't start it again by itself. Godot's own code resumes
// its context on a touch only when it thinks the context is suspended, and it doesn't know the
// "interrupted" state. So this script keeps a list of every AudioContext the page makes and, on
// every tap, click or key press, and when the page comes back into view, starts any that isn't
// running. On the first tap it also plays one silent sample through each context, which is what
// unlocks Web Audio on older iPads.
//
// Godot's web sound also loads two small helper scripts (AudioWorklets: index.audio.worklet.js and
// index.audio.position.worklet.js) as separate files. If a host or a sandboxed frame keeps them
// from loading, Godot doesn't notice and every sound waits for them forever. This build plays
// through Godot's ScriptProcessor output, which needs neither file (project.godot:
// audio/driver/driver.web and audio/general/default_playback_type.web), and as a second line, if a
// helper script fails to load from its file, this loads the copy written into the page below.
//
// The browser asks for the ScriptProcessor's next twentieth of a second on the page's one thread, the
// one the game runs on. If the game is busy just then (a room's first picture, a shader), the browser
// plays what it has again, and the sound breaks up. So the game's output doesn't go to a real
// ScriptProcessor here: steadyOutput() mixes ahead and hands the browser each piece with the time it
// is to be played at, and the browser's own sound thread plays them whatever the page is doing. How
// far ahead goes by how long the page has been kept waiting lately (LEAD_MIN to LEAD_MAX). Before
// work that will hold the page longer (the loading bar), the game asks for more with hold().
//
// window.pmAudio.summary() says what happened; the play log writes it in its Audio line.
(function () {
	const W = window;
	const st = {
		contexts: [],
		worklets: {},
		taps: 0,
		resumes: 0,
		unlocked: 0,
		outputs: [],
		loud: [],
		quiet: false,   // the game's sound is off
		want: 0,        // seconds of sound the game asked to have in hand (hold)
		breaks: 0,      // times it ran out all the same
		broken: 0,      // the longest of those, in seconds
		errors: [],
	};
	W.pmAudio = st;
	function note(e) {
		const m = String((e && e.message) || e);
		if (st.errors.length < 6 && st.errors.indexOf(m) < 0) {
			st.errors.push(m);
		}
	}
	// Filled in by tools/web/web_audio.py with the two worklet scripts, keyed by file name ending.
	const INLINE = (W.__pmWorklets = W.__pmWorklets || {});

	const Real = W.AudioContext || W.webkitAudioContext;
	if (!Real) {
		st.errors.push('this browser has no Web Audio');
		st.summary = function () {
			return 'no Web Audio in this browser';
		};
		return;
	}

	function silentSample(ctx) {
		try {
			const b = ctx.createBuffer(1, 1, ctx.sampleRate || 44100);
			const s = ctx.createBufferSource();
			s.buffer = b;
			s.connect(ctx.destination);
			s.start(0);
			st.unlocked++;
		} catch (e) {
			note(e);
		}
	}

	function wake(fromTap) {
		st.contexts.forEach(function (ctx) {
			if (fromTap && !ctx.__pmUnlocked) {
				ctx.__pmUnlocked = true;
				silentSample(ctx);
			}
			if (ctx.state !== 'running' && ctx.state !== 'closed') {
				st.resumes++;
				try {
					const p = ctx.resume();
					if (p && p.catch) {
						p.catch(note);
					}
				} catch (e) {
					note(e);
				}
			}
		});
	}

	function track(ctx) {
		st.contexts.push(ctx);
		try {
			ctx.addEventListener('statechange', function () {
				// "interrupted" (iPadOS) and "suspended" after a pause in the background: try
				// again now, and the next tap tries again if this one is refused.
				if (ctx.state !== 'running' && ctx.state !== 'closed' && document.visibilityState === 'visible') {
					wake(false);
				}
			});
		} catch (e) {
			note(e);
		}
	}

	const LEAD_MIN = 0.15;      // seconds of sound in hand when the page answers quickly
	const LEAD_MAX = 0.35;      // and when it's slow: any more and a shot is heard after its flash
	const LEAD_HIDDEN = 2.5;    // in a tab at the back, where the browser runs timers once a second
	const FADE = 0.012;         // if it does run out, it goes and comes back softly instead of with a crack
	const CROSS = 0.4;          // how long the old sound takes to die away under the new (release)
	const KEEP_MAX = 1.2;       // seconds kept after a loading screen, at most (release)
	const TURN_MS = 25;         // mixing at one go, so that filling up is no hold of its own
	const TURN_SHARE = 0.4;     // or this much of what's in hand: while the page is loading, a turn has
	                            // to put back all that the last long frame used up, or it runs dry

	// Stands where Godot expects its ScriptProcessor: a node it connects to the output, with an
	// onaudioprocess it sets.
	function steadyOutput(ctx, size, channels) {
		const node = ctx.createGain();
		const rate = ctx.sampleRate;
		const silence = ctx.createBuffer(2, size, rate);
		let line = null;        // what's in hand: {gain, queue, end, up}
		let from = 0;           // the last time pump() had a turn
		let slowest = 0.2;      // the longest it waited for one lately (a page has only just loaded)
		node.bufferSize = size;
		node.onaudioprocess = null;

		// A run of pieces with a volume of its own, starting at `at`. `end` is the frame after the
		// last piece handed over; `up` is when it has come all the way up.
		function begin(at, rise) {
			const gain = ctx.createGain();
			gain.connect(node);
			line = { gain: gain, queue: [], end: Math.ceil(at * rate), up: at + rise, rise: rise };
			gain.gain.setValueAtTime(0, 0);
		}

		function lead() {
			const usual = Math.min(LEAD_MAX, Math.max(LEAD_MIN, slowest * 1.5 + 0.03));
			return Math.max(usual, st.want, document.visibilityState === 'hidden' ? LEAD_HIDDEN : 0);
		}

		// How loud the run is at `t`: coming up at its start, going down at the end of what's in hand.
		function level(t) {
			const down = (line.end / rate - t) / FADE;
			return Math.min(1, Math.max(0, Math.min(down, 1 - (line.up - t) / line.rise)));
		}

		function shape(now, was) {
			const g = line.gain.gain;
			g.cancelScheduledValues(0);
			g.setValueAtTime(was, now);
			let full = now;
			if (was < 1) {
				full = Math.max(line.up, now + FADE);
				if (full - line.rise > now) {
					g.setValueAtTime(was, full - line.rise);
				}
				g.linearRampToValueAtTime(1, full);
			}
			const stop = line.end / rate;
			g.setValueAtTime(1, Math.max(full, stop - FADE));
			g.linearRampToValueAtTime(0, Math.max(full + FADE, stop));
		}

		// Fills what's in hand up to `goal` (a frame), for one turn at most.
		function fill(goal) {
			const began = performance.now();
			const turn = st.want > 0 ? Math.max(TURN_MS, (line.end / rate - ctx.currentTime) * TURN_SHARE * 1000) : TURN_MS;
			while (line.end < goal) {
				const out = ctx.createBuffer(channels, size, rate);
				node.onaudioprocess({ inputBuffer: silence, outputBuffer: out });
				const src = ctx.createBufferSource();
				src.buffer = out;
				src.connect(line.gain);
				src.start(line.end / rate);
				line.queue.push([src, line.end]);
				line.end += size;
				if (performance.now() - began > turn) {
					break;
				}
			}
		}

		function pump() {
			if (!node.onaudioprocess || ctx.state === 'closed') {
				return;
			}
			const now = ctx.currentTime;
			if (ctx.state === 'running' && from > 0) {
				slowest = Math.max(slowest * 0.998, Math.min(1, now - from));
			}
			from = now;
			if (line === null) {
				begin(now + 0.01, FADE);
			}
			while (line.queue.length && (line.queue[0][1] + size) / rate < now) {
				line.queue.shift();
			}
			const goal = (now + lead()) * rate;
			if (line.end >= goal) {
				return;
			}
			let was = level(now);
			if (line.end / rate < now + 0.003) {
				if (line.queue.length || line.end / rate < now) {
					st.breaks++;
					st.broken = Math.max(st.broken, now - line.end / rate);
				}
				line.end = Math.ceil((now + 0.01) * rate);
				line.up = now + 0.01 + FADE;
				line.rise = FADE;
				was = 0;
			}
			fill(goal);
			shape(now, was);
		}

		// Lets the run in hand die away and starts a new one under it, so nothing is heard seconds
		// late once the loading is over. Gives back how many seconds of the old one won't be heard:
		// the game takes its music back by that much, and then the new run (from the next pump) plays
		// what the old one is playing, and nobody hears the change. The old one plays on for `keep`
		// seconds first, so there is never less in hand than that while the new one is filled.
		function drop(keep) {
			const now = ctx.currentTime;
			if (line === null || !node.onaudioprocess || line.end / rate - now < LEAD_MAX) {
				return 0;
			}
			const from = Math.min(now + Math.max(0.04, keep), line.end / rate - 0.04);
			const over = line.end / rate - from;
			const old = line;
			const was = level(now);
			const gone = Math.min(old.end / rate, from + CROSS);
			old.gain.gain.cancelScheduledValues(0);
			old.gain.gain.setValueAtTime(was, now);
			if (from - now > FADE + 0.04) {
				old.gain.gain.linearRampToValueAtTime(1, now + FADE);
				old.gain.gain.setValueAtTime(1, from);
			}
			old.gain.gain.linearRampToValueAtTime(0, gone);
			old.queue.forEach(function (q) {
				try {
					q[0].stop(gone);
				} catch (e) {
					note(e);
				}
			});
			W.setTimeout(function () {
				old.gain.disconnect();
			}, (gone - now) * 1000 + 500);
			begin(from, CROSS);
			return over;
		}

		// Sound in hand, in seconds.
		function inHand() {
			return line === null ? 0 : line.end / rate - ctx.currentTime;
		}

		function slow() {
			return slowest;
		}

		st.outputs.push({ pump: pump, drop: drop, inHand: inHand, slow: slow, node: node });
		const plain = node.connect;
		node.connect = function (to) {
			// Off and on again is heard at once, whatever is in hand (mute)
			const loud = ctx.createGain();
			st.loud.push(loud);
			loud.gain.value = st.quiet ? 0 : 1;
			loud.connect(to);
			return plain.call(node, loud);
		};
		W.setInterval(pump, 10);
		return node;
	}

	// Asks for `seconds` of sound in hand, until release(). `sharp` drops what's left of it then.
	st.hold = function (seconds) {
		st.want = Math.min(12, Math.max(0, +seconds || 0));
	};
	st.ready = function () {
		return st.outputs.every(function (o) {
			return o.inHand() > st.want * 0.8;
		}) ? 'yes' : 'no';
	};
	// Back to a moment's worth, or `keep` seconds, for the next `secs` (0: until told otherwise): more
	// than `keep` on a machine that has been slow, since what comes next is likely to be slow too.
	// `sharp` drops what's left and says how many seconds of it went.
	st.release = function (sharp, keep, secs) {
		const now = keep ? st.outputs.reduce(function (most, o) {
			return Math.max(most, Math.min(KEEP_MAX, o.slow() * 1.2));
		}, keep) : 0;
		st.want = now;
		if (now && secs) {
			W.setTimeout(function () {
				if (st.want === now) {
					st.want = 0;
				}
			}, secs * 1000);
		}
		let over = 0;
		if (sharp) {
			st.outputs.forEach(function (o) {
				over = Math.max(over, o.drop(now));
			});
		}
		return over;
	};
	st.pump = function () {
		st.outputs.forEach(function (o) {
			o.pump();
		});
	};
	st.mute = function (on) {
		st.quiet = !!on;
		st.loud.forEach(function (g) {
			g.gain.value = on ? 0 : 1;
		});
	};

	// Godot makes its context with `new (window.AudioContext || window.webkitAudioContext)(opts)`.
	class PMAudioContext extends Real {
		constructor(opts) {
			super(opts);
			track(this);
		}

		createScriptProcessor(size, inputs, outputs) {
			try {
				return steadyOutput(this, size, outputs || 2);
			} catch (e) {
				note(e);
				return super.createScriptProcessor(size, inputs, outputs);
			}
		}
	}
	W.AudioContext = PMAudioContext;
	if (W.webkitAudioContext) {
		W.webkitAudioContext = PMAudioContext;
	}

	['touchend', 'click', 'keydown', 'pointerup', 'mousedown'].forEach(function (t) {
		W.addEventListener(t, function () {
			st.taps++;
			wake(true);
		}, true);
	});
	document.addEventListener('visibilitychange', function () {
		if (document.visibilityState === 'visible') {
			wake(false);
		}
	});
	W.addEventListener('pageshow', function () {
		wake(false);
	});
	W.addEventListener('focus', function () {
		wake(false);
	});

	// A worklet script that fails to load from its file is loaded from the copy in the page.
	const AW = W.AudioWorklet;
	if (AW && AW.prototype && AW.prototype.addModule) {
		const realAdd = AW.prototype.addModule;
		AW.prototype.addModule = function (url, options) {
			const self = this;
			const u = String(url);
			const key = Object.keys(INLINE).find(function (k) {
				return u.endsWith(k);
			});
			const name = key || u;
			return realAdd.call(self, url, options).then(function (r) {
				st.worklets[name] = 'loaded';
				return r;
			}, function (err) {
				note(err);
				if (!key) {
					st.worklets[name] = 'failed';
					throw err;
				}
				const blobUrl = URL.createObjectURL(new Blob([INLINE[key]], { type: 'text/javascript' }));
				return realAdd.call(self, blobUrl, options).then(function (r) {
					st.worklets[name] = 'loaded from the copy in the page';
					return r;
				}, function (err2) {
					note(err2);
					st.worklets[name] = 'failed';
					throw err2;
				});
			});
		};
	}

	st.summary = function () {
		const ctxs = st.contexts.map(function (c) {
			return c.state + ' at ' + c.sampleRate + ' Hz';
		});
		const wk = Object.keys(st.worklets).map(function (k) {
			return k + ' ' + st.worklets[k];
		});
		return 'Web Audio: ' + (ctxs.length ? ctxs.join(', ') : 'no context yet') +
			'; taps ' + st.taps + ', starts asked ' + st.resumes + ', unlocked ' + st.unlocked +
			'; ran out ' + st.breaks + ' times' + (st.breaks ? ', longest ' + Math.round(st.broken * 1000) + ' ms' : '') +
			(wk.length ? '; helper scripts: ' + wk.join(', ') : '') +
			(st.errors.length ? '; errors: ' + st.errors.join(' | ') : '');
	};
})();
