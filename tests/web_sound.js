// Runs the web build's sound output (tools/web/pm_audio.js) against a make-believe browser with a
// clock of its own: the page is kept busy for as long as the test says, and what was handed over by
// then is all there is to play. Run by tests/test_web_sound.gd: node tests/web_sound.js
const fs = require('fs'), path = require('path'), vm = require('vm');
const RATE = 48000, SIZE = 2048;
let now = 0, timers = [], pieces = [], visible = 'visible', made = 0, fails = 0;
const check = (ok, what) => { console.log((ok ? 'PASS ' : 'FAIL ') + what); if (!ok) fails++; };
class Param {
	constructor() { this.ev = []; }
	setValueAtTime(v, t) { this.ev.push([t, v, 's']); }
	linearRampToValueAtTime(v, t) { this.ev.push([t, v, 'l']); }
	cancelScheduledValues(t) { this.ev = this.ev.filter((e) => e[0] < t); }
	at(t) {
		let v = 1, pt = 0;
		for (const e of this.ev.slice().sort((a, b) => a[0] - b[0])) {
			if (e[0] <= t) { v = e[1]; pt = e[0]; } else { return e[2] === 'l' ? v + (e[1] - v) * (t - pt) / (e[0] - pt) : v; }
		}
		return v;
	}
}
class Ctx {
	constructor() { this.sampleRate = RATE; this.state = 'running'; this.destination = {}; }
	get currentTime() { return Math.floor(now * RATE / 128) * 128 / RATE; }
	createGain() { return { gain: new Param(), connect(x) { this.to = x; }, disconnect() { this.gone = true; } }; }
	createBuffer(c, n) { const d = Array.from({ length: c }, () => new Float32Array(n)); return { numberOfChannels: c, length: n, getChannelData: (i) => d[i] }; }
	createBufferSource() {
		return { connect(x) { this.to = x; }, start(t) { this.piece = { from: Math.max(t, now), to: t + SIZE / RATE, late: now - t, gain: this.to, made: this.buffer.made }; pieces.push(this.piece); },
			stop(t) { this.piece.to = Math.min(this.piece.to, t); } };
	}
	addEventListener() {}
	resume() { return Promise.resolve(); }
}
const page = { AudioContext: Ctx, addEventListener() {}, performance: { now: () => now * 1000 }, URL, Blob, Promise, console,
	setInterval: (f, ms) => timers.push({ f, every: ms / 1000, next: now }), setTimeout: (f, ms) => timers.push({ f, next: now + ms / 1000 }),
	document: { addEventListener() {}, get visibilityState() { return visible; } } };
page.window = page;
vm.createContext(page);
vm.runInContext(fs.readFileSync(path.join(__dirname, '../tools/web/pm_audio.js'), 'utf8'), page);
const ctx = new page.AudioContext();
const out = ctx.createScriptProcessor(SIZE, 2, 2);
check(out.bufferSize === SIZE, 'the game gets the size it asked for');
out.onaudioprocess = (e) => { made++; e.outputBuffer.made = now; now += 0.0008; };   // what mixing costs
out.connect(ctx.destination);
// The page works for `busy` seconds, then its timers get a turn
function turn(busy) {
	now += busy;
	for (const t of timers.slice()) {
		if (t.next <= now) { t.f(); if (t.every) { t.next = now + t.every; } else { timers.splice(timers.indexOf(t), 1); } }
	}
}
// Seconds between `a` and `b` with nothing to hear, or something held right down
function silence(a, b) {
	let s = 0;
	for (let t = a; t < b; t += 0.001) {
		if (!pieces.some((p) => p.from <= t && t < p.to && p.gain.gain.at(t) > 0.5)) s += 0.001;
	}
	return s;
}
const run = (secs, busy) => { const end = now + secs; while (now < end) turn(typeof busy === 'function' ? busy() : busy); };

run(14, 0.016);   // the page has settled
let a = now; run(3, 0.016);
check(silence(a, now) === 0, 'it plays on without a break at 60 frames a second');
check(pieces.every((p, i) => i === 0 || Math.abs(p.from - pieces[i - 1].to) < 1e-6), 'each piece starts where the last one ends');
check(pieces[pieces.length - 1].to - now < 0.22, 'with a fifth of a second in hand at most, so a shot is heard as it is fired');
a = now; let k = 0; run(3, () => (k++ % 12 === 0 ? 0.1 : 0.016));
check(silence(a, now) === 0, 'and through frames of a tenth of a second');
page.pmAudio.hold(3); run(0.15, 0.016);
a = now; run(8, () => 0.9);
check(silence(a, now) === 0, 'with hold(3), through one frame of nearly a second after another');
page.pmAudio.hold(3); run(0.3, 0.016);
a = now; turn(2.4);
check(silence(a, now) === 0, 'and one of 2.4 seconds');
run(0.3, 0.016);
const before = pieces.length;
const over = page.pmAudio.release(true); page.pmAudio.pump();
check(over > 2 && over < 3.2, 'release(true) says how much of what it had won\'t be heard, for the music to go back by');
const next = pieces[before];
check(next && next.from - now < 0.1, 'after release(true) what the game plays now is heard now, not three seconds on');
a = now; run(1, 0.016);
check(silence(a + 0.25, now) === 0 && silence(a, a + 0.25) < 0.1, 'the old sound dies away under the new one');
page.pmAudio.hold(8); run(2, 0.016); run(6, () => 0.7);
a = now; const kept = page.pmAudio.release(true, 0.45, 3); page.pmAudio.pump(); turn(0.8); run(2, () => 0.5);
check(kept > 4 && silence(a, now) === 0, 'the first room after a slow loading screen: release(true, 0.45, 3), then long frames, and nothing missing');
run(20, 0.016);
page.pmAudio.hold(0.6); run(0.3, 0.016); a = now; turn(0.5); page.pmAudio.release(); run(1, 0.016);
check(silence(a, now) === 0, 'a door: hold, half a second for the new room, release, and nothing missing');
check(page.pmAudio.breaks === 0, 'no break counted so far');
run(20, 0.016);   // it forgets the slow frames
a = now; turn(1.5); run(1, 0.016);
check(page.pmAudio.breaks === 1 && page.pmAudio.summary().includes('ran out 1 times'), 'a second and a half it was not told of is a break, and the play log hears of it');
check(silence(a + 1.6, now) === 0, 'and the sound comes back after it');
visible = 'hidden'; run(0.2, 0.016); a = now; run(10, 1.0);
check(silence(a, now) === 0, 'in a tab at the back it plays on with one turn a second');
visible = 'visible'; run(5, 0.016);
// A slow machine: mixing costs a sixth of the time it lasts, and the loading works on and on
const cost = out.onaudioprocess;
out.onaudioprocess = (e) => { cost(e); now += 0.0066; };
page.pmAudio.hold(8); run(2, 0.03);
check(page.pmAudio.ready() === 'yes', 'hold(8) is in hand within two seconds on a slow machine');
a = now; run(40, () => 2.8);
check(silence(a, now) === 0, 'and forty seconds of frames of 2.8 seconds each don\'t run it dry');
page.pmAudio.mute(true); check(page.pmAudio.loud.every((g) => g.gain.value === 0), 'mute is heard at once, with eight seconds in hand');
page.pmAudio.mute(false); check(page.pmAudio.loud.every((g) => g.gain.value === 1), 'and so is the sound coming back');
console.log(fails ? fails + ' FAILED' : 'ALL PASSED');
process.exit(fails ? 1 : 0);
