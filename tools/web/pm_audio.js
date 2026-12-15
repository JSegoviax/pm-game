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
// window.pmAudio.summary() says what happened; the play log writes it in its Audio line.
(function () {
	const W = window;
	const st = {
		contexts: [],
		worklets: {},
		taps: 0,
		resumes: 0,
		unlocked: 0,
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

	// Godot makes its context with `new (window.AudioContext || window.webkitAudioContext)(opts)`.
	class PMAudioContext extends Real {
		constructor(opts) {
			super(opts);
			track(this);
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
			(wk.length ? '; helper scripts: ' + wk.join(', ') : '') +
			(st.errors.length ? '; errors: ' + st.errors.join(' | ') : '');
	};
})();
