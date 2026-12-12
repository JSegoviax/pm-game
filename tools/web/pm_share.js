// Ways for the web build to hand files out of the claude.ai page it runs in (see docs/web.md).
// That page runs in a sandboxed frame where a plain download is refused, so the game calls
// window.pmShare instead:
//   pmShare.send(text, name)        the play log, saved into the page's own data, where Claude reads it
//   pmShare.save(base64, name)      a file, offered through the page's Save (the share sheet on iPad)
// Each shows its own small notice over the game, since it finishes after the game's menu has closed.
(function () {
	const PART = 100000; // characters a stored part holds (a stored document is capped at 256 KiB)
	let note = null;
	let noteTimer = 0;
	let busy = false;

	function say(text, ms) {
		if (!note) {
			note = document.createElement('div');
			note.setAttribute('role', 'status');
			note.style.cssText = 'position:fixed;left:50%;top:12px;transform:translateX(-50%);max-width:90vw;' +
				'padding:10px 16px;background:#141210;color:#ebe6dc;border:2px solid #6b5a3e;' +
				'font:16px/1.4 system-ui,sans-serif;z-index:10;pointer-events:none;text-align:center';
			document.body.appendChild(note);
		}
		note.textContent = text;
		note.style.display = 'block';
		clearTimeout(noteTimer);
		if (ms) {
			noteTimer = setTimeout(() => { note.style.display = 'none'; }, ms);
		}
	}

	// The page's own capability, or null where this view can't run it (or doesn't answer in time).
	function use(name) {
		const c = window.claude;
		if (!c || typeof c.use !== 'function') {
			return Promise.resolve(null);
		}
		return Promise.race([
			c.use(name).catch(() => null),
			new Promise((done) => setTimeout(() => done(null), 20000)),
		]);
	}

	function fromBase64(text) {
		const bin = atob(text);
		const out = new Uint8Array(bin.length);
		for (let i = 0; i < bin.length; i++) {
			out[i] = bin.charCodeAt(i);
		}
		return out;
	}

	window.pmShare = {
		async send(text, name) {
			if (busy) {
				return;
			}
			busy = true;
			say('Sending the log to Claude...');
			try {
				const db = await use('db');
				if (!db) {
					say("Sending isn't available here. Try Save the log instead.", 6000);
					return;
				}
				const id = String(name).replace(/[^A-Za-z0-9_.~:@+-]/g, '_').replace(/^\.+$/, '_') || 'log';
				const ref = db.doc('playlogs/' + id);
				const parts = Math.max(1, Math.ceil(text.length / PART));
				for (let i = 0; i < parts; i++) {
					await ref.collection('parts').doc(String(i).padStart(3, '0'))
						.set({ part: i, text: text.slice(i * PART, (i + 1) * PART) });
				}
				await ref.set({ name: String(name), parts: parts, chars: text.length, sent: new Date().toString() });
				say('Sent. Tell Claude in the chat that the log is in.', 6000);
			} catch (e) {
				say("The log didn't send (" + ((e && e.code) || 'error') + '). Try Save the log instead.', 8000);
			} finally {
				busy = false;
			}
		},

		async save(base64, name) {
			if (busy) {
				return;
			}
			busy = true;
			try {
				const downloads = await use('downloads');
				if (!downloads) {
					say("Saving files isn't available here.", 6000);
					return;
				}
				await downloads.save({ filename: String(name), data: fromBase64(base64) });
				say('Saved ' + name + '.', 4000);
			} catch (e) {
				const code = (e && e.code) || 'error';
				say(code === 'declined' ? 'Not saved.' : "That didn't save (" + code + ').', 6000);
			} finally {
				busy = false;
			}
		},
	};
})();
