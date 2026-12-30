// Plays a web build outside a browser: the page's own scripts and the real web engine (the same
// index.html, index.js, index.wasm and index.pck a browser gets) run in Node, on a stand-in page
// with a stand-in graphics card and sound output. It shows that the build loads, that a night can be
// played in the web engine without an error, and how long the page is ever held still. It can't show
// a picture or a sound: those need a real browser.
//
// Usage: node tools/web/play_in_node.cjs <build folder> [options]
//   --args "a b c"    what the game finds in OS.get_cmdline_user_args() (for a pack from play_pack.sh)
//   --link MS         how long the stand-in graphics card takes over each new shader (30)
//   --fast            the page's clock runs 1/60 s a frame, as fast as Node can (no timings)
//   --seconds N       stop after this many real seconds (120)
//   --store FILE      keep the browser's storage (the saves) in this file, and start from it
//   --keys "2:Enter 4:KeyW*1.5"   keys to press, at a second, held for so many seconds (0.1)
'use strict';
const process = globalThis.process; // kept here only: the engine is to take this for a page, not for Node
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const argv = process.argv.slice(2);
const dir = argv[0];
const opt = { args: '', link: 30, seconds: 120, fast: false, keys: '', store: '' };
for (let i = 1; i < argv.length; i++) {
	const k = argv[i].replace(/^--/, '');
	opt[k] = k === 'fast' ? true : argv[++i];
}
opt.link = Number(opt.link);
opt.seconds = Number(opt.seconds);

const stats = { frames: 0, longest: 0, holds: [], programs: 0, draws: 0, sounds: 0, errors: 0 };
const began = process.hrtime.bigint();
const real = () => Number(process.hrtime.bigint() - began) / 1e6;
let clock = 0; // --fast: the page's own time, in ms
const now = () => (opt.fast ? clock : real());
Object.defineProperty(globalThis, 'performance', { value: { now, timeOrigin: Date.now(), mark() {}, measure() {} }, writable: true, configurable: true });

// ---- the page
class Target {
	constructor() { this._l = {}; }
	addEventListener(t, f) { (this._l[t] = this._l[t] || []).push(f); }
	removeEventListener(t, f) { this._l[t] = (this._l[t] || []).filter((x) => x !== f); }
	dispatchEvent(e) {
		e.target = e.target || this;
		for (const f of (this._l[e.type] || []).slice()) { (f.handleEvent || f).call(f.handleEvent ? f : this, e); }
		return true;
	}
}
class Element extends Target {
	constructor(tag) {
		super();
		this.tagName = tag.toUpperCase(); this.style = { setProperty() {} }; this.children = []; this.attributes = {};
		this.classList = { add() {}, remove() {}, contains: () => false };
		this.width = 1280; this.height = 720; this.tabIndex = 0; this.textContent = '';
	}
	appendChild(c) { this.children.push(c); c.parentElement = this; return c; }
	removeChild(c) { this.children = this.children.filter((x) => x !== c); return c; }
	insertAdjacentElement(_w, c) { return c; }
	insertBefore(c) { return this.appendChild(c); }
	remove() {}
	get lastChild() { return this.children[this.children.length - 1] || null; }
	setAttribute(k, v) { this.attributes[k] = v; }
	getAttribute(k) { return this.attributes[k] ?? null; }
	removeAttribute(k) { delete this.attributes[k]; }
	getBoundingClientRect() { return { x: 0, y: 0, left: 0, top: 0, right: 1280, bottom: 720, width: 1280, height: 720 }; }
	focus() { document.activeElement = this; this.dispatchEvent({ type: 'focus' }); }
	blur() {} click() {} play() { return Promise.resolve(); } pause() {} load() {}
	getContext(kind) { return /webgl2/.test(kind) ? (this._gl = this._gl || card(this)) : null; }
	requestPointerLock() { return Promise.resolve(); }
	requestFullscreen() { return Promise.resolve(); }
}
const byId = {};
const document = new Target();
Object.assign(document, {
	createElement: (t) => new Element(t), createTextNode: (t) => ({ textContent: t }), readyState: 'complete', visibilityState: 'visible',
	hidden: false, title: '', body: new Element('body'), head: new Element('head'), documentElement: new Element('html'), fullscreenEnabled: true,
	getElementById: (id) => (byId[id] = byId[id] || Object.assign(new Element(id === 'canvas' ? 'canvas' : 'div'), { id, parentElement: document.body })),
	querySelector: (q) => document.getElementById(q.replace(/^#/, '')), querySelectorAll: () => [], getElementsByTagName: (t) => (t === 'canvas' ? [document.getElementById('canvas')] : []),
	exitPointerLock() {}, exitFullscreen() { return Promise.resolve(); }, hasFocus: () => true,
});
document.activeElement = document.body;

// ---- the graphics card: takes every call, says yes, and takes its time over a new shader
function card(canvas) {
	const known = { VERSION: 0x1F02, RENDERER: 0x1F01, VENDOR: 0x1F00 };
	const busy = (ms) => { const t = real() + ms; while (real() < t); };
	const nums = { 0x0D33: 8192, 0x8073: 2048, 0x88FF: 2048, 0x851C: 8192, 0x84E8: 8192, 0x8872: 16, 0x8B4D: 32, 0x8B4C: 16, 0x8A2F: 72, 0x8A2B: 14, 0x8A2D: 14,
		0x8A30: 65536, 0x8A34: 256, 0x8869: 16, 0x8DFB: 1024, 0x8DFC: 31, 0x8DFD: 1024, 0x8CDF: 8, 0x8824: 8, 0x8D57: 4, 0x8B4A: 4096, 0x8B49: 4096, 0x8C8A: 64, 0x8C8B: 4, 0x8C80: 4,
		0x84FF: 16, 0x8B4B: 124, 0x9122: 64, 0x9125: 60, 0x8E8F: 0 };
	const made = {
		getParameter(p) {
			if (p === 0x1F02) return 'WebGL 2.0 (stand-in)'; if (p === 0x8B8C) return 'WebGL GLSL ES 3.00'; if (p === 0x1F01 || p === 0x9246) return 'Stand-in'; if (p === 0x1F00 || p === 0x9245) return 'Node';
			if (p === 0x0D3A) return new Int32Array([8192, 8192]); if (p === 0x0BA2 || p === 0x0C10) return new Int32Array([0, 0, 1280, 720]);
			if (p === 0x846E || p === 0x846D) return new Float32Array([1, 64]);
			if (p === 0x8CA6 || p === 0x8CAA || p === 0x8894 || p === 0x8B8D || p === 0x8069) return null;
			return nums[p] ?? 0;
		},
		getSupportedExtensions: () => ['EXT_color_buffer_float', 'OES_texture_float_linear', 'EXT_texture_filter_anisotropic', 'WEBGL_debug_renderer_info', 'EXT_color_buffer_half_float'],
		getExtension: (n) => (/multi_draw|parallel|lose_context|draw_instanced_base|multiview|disjoint|vertex_array|draw_buffers|instanced_arrays/i.test(n) ? null : new Proxy({}, { get: (_o, k) => (typeof k === 'string' && /^[a-z]/.test(k) ? () => null : undefined) })),
		getContextAttributes: () => ({ alpha: false, antialias: false, depth: true, stencil: true, majorVersion: 2 }),
		isContextLost: () => false, getError: () => 0, checkFramebufferStatus: () => 0x8CD5,
		getShaderParameter: () => true, getProgramParameter: (_p, w) => (w === 0x8B86 || w === 0x8B89 || w === 0x8A36 || w === 0x8B87 || w === 0x8B8A || w === 0x8A35 ? 0 : true),
		getShaderInfoLog: () => '', getProgramInfoLog: () => '', getUniformBlockIndex: () => 0, getAttribLocation: () => 0,
		getUniformLocation: (_p, n) => ({ n }), clientWaitSync: () => 0x911A, getSyncParameter: () => 0x9119, getQueryParameter: () => 0,
		linkProgram() { stats.programs++; if (!opt.fast && opt.link) busy(opt.link); },
		getInternalformatParameter: () => new Int32Array([4]), getActiveUniform: () => null, getActiveAttrib: () => null,
		getShaderPrecisionFormat: () => ({ rangeMin: 127, rangeMax: 127, precision: 23 }),
		getBufferSubData() {}, readPixels() {},
	};
	for (const n of ['Shader', 'Program', 'Buffer', 'Texture', 'Framebuffer', 'Renderbuffer', 'VertexArray', 'Sampler', 'Query', 'TransformFeedback']) made['create' + n] = () => ({ kind: n });
	made.fenceSync = () => ({ kind: 'Sync' });
	for (const n of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements']) made[n] = () => { stats.draws++; };
	return new Proxy(Object.assign(made, { canvas, drawingBufferWidth: 1280, drawingBufferHeight: 720, known }), {
		get(o, k) { if (k in o) return o[k]; if (typeof k === 'symbol') return undefined; if (/^[A-Z0-9_]+$/.test(k)) return undefined; return (o[k] = () => {}); },
		has: () => true,
	});
}

// ---- the sound output: asks for a piece of sound whenever the last one is over
class Param { constructor() { this.value = 1; } setValueAtTime() { return this; } linearRampToValueAtTime() { return this; } setTargetAtTime() { return this; } cancelScheduledValues() { return this; } }
class SoundNode extends Target {
	constructor(c) { super(); this.context = c; this.gain = new Param(); this.playbackRate = new Param(); this.pan = new Param(); this.numberOfOutputs = 1; }
	connect(n) { return n; } disconnect() {} start() { stats.sounds++; setTimeout(() => this.onended && this.onended({}), 50); } stop() {}
}
class AudioContext extends Target {
	constructor(o = {}) { super(); this.sampleRate = o.sampleRate || 48000; this.state = 'running'; this.destination = Object.assign(new SoundNode(this), { channelCount: 2, maxChannelCount: 2 }); this.audioWorklet = { addModule: () => Promise.resolve() }; this.baseLatency = 0.01; this.outputLatency = 0.02; this._t = real(); }
	get currentTime() { return (opt.fast ? clock : real() - this._t) / 1000; }
	resume() { return Promise.resolve(); } suspend() { return Promise.resolve(); } close() { return Promise.resolve(); }
	createGain() { return new SoundNode(this); } createBufferSource() { return new SoundNode(this); } createChannelSplitter() { return new SoundNode(this); } createChannelMerger() { return new SoundNode(this); } createStereoPanner() { return new SoundNode(this); } createMediaStreamSource() { return new SoundNode(this); }
	createBuffer(ch, len, rate) { const d = Array.from({ length: ch }, () => new Float32Array(len)); return { length: len, numberOfChannels: ch, sampleRate: rate, duration: len / rate, getChannelData: (i) => d[i], copyToChannel(a, i) { d[i].set(a.subarray(0, len)); } }; }
	createScriptProcessor(size, _i, ch) {
		const n = new SoundNode(this);
		const out = this.createBuffer(ch || 2, size, this.sampleRate);
		const inp = this.createBuffer(ch || 2, size, this.sampleRate);
		const go = () => { if (n.onaudioprocess) n.onaudioprocess({ outputBuffer: out, inputBuffer: inp, playbackTime: this.currentTime }); setTimeout(go, (size / this.sampleRate) * 1000); };
		setTimeout(go, 20);
		return n;
	}
}

// ---- everything the page's scripts look for
const window = globalThis;
const events = new Target();
const readLocal = (u) => path.join(dir, path.basename(String(u && u.url ? u.url : u).split('?')[0]));
const define = (k, v) => Object.defineProperty(globalThis, k, { value: v, writable: true, configurable: true });
define('window', window); define('self', window); define('document', document); define('AudioContext', AudioContext);
define('addEventListener', events.addEventListener.bind(events)); define('removeEventListener', events.removeEventListener.bind(events)); define('dispatchEvent', events.dispatchEvent.bind(events));
define('location', { href: 'https://pm.invalid/index.html', protocol: 'https:', host: 'pm.invalid', hostname: 'pm.invalid', pathname: '/index.html', search: '', hash: '', origin: 'https://pm.invalid', reload() {} });
define('navigator', { userAgent: 'Mozilla/5.0 (Node stand-in) Chrome/140.0.0.0', platform: 'Linux x86_64', language: 'en-US', languages: ['en-US'], hardwareConcurrency: 4, getGamepads: () => [], vibrate() {}, maxTouchPoints: 0, onLine: true });
define('screen', { width: 1280, height: 720, orientation: { type: 'landscape-primary', lock: () => Promise.resolve() } });
define('innerWidth', 1280); define('innerHeight', 720); define('devicePixelRatio', 1); define('isSecureContext', true); define('crossOriginIsolated', false);
define('matchMedia', () => ({ matches: false, addEventListener() {}, addListener() {}, removeEventListener() {} }));
define('Audio', class extends Element { constructor() { super('audio'); } }); define('Image', class extends Element { constructor() { super('img'); } });
define('HTMLElement', Element); define('HTMLCanvasElement', Element); define('getComputedStyle', () => ({}));
define('WebGL2RenderingContext', class {});
define('AudioWorkletNode', class extends SoundNode { constructor(c) { super(c); this.port = { postMessage() {}, onmessage: null, addEventListener() {}, start() {} }; } });
define('localStorage', { getItem: () => null, setItem() {}, removeItem() {} });
define('ResizeObserver', class { observe() {} disconnect() {} });
define('fetch', async (u) => { const p = readLocal(u); if (!fs.existsSync(p)) return new Response('', { status: 404 }); const b = fs.readFileSync(p); return new Response(b, { status: 200, headers: { 'Content-Type': p.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream', 'Content-Length': String(b.length) } }); });

// The browser's storage, where the page keeps saves: in memory, or in a file with --store
const kept = opt.store && fs.existsSync(opt.store) ? require('v8').deserialize(fs.readFileSync(opt.store)) : {};
const later = (r, result) => { r.result = result; setTimeout(() => r.onsuccess && r.onsuccess({ target: r, preventDefault() {} }), 0); return r; };
function shelf(map) {
	return {
		get: (k) => later({}, map.get(k)), put: (v, k) => { map.set(k, v); return later({}, k); }, delete: (k) => { map.delete(k); return later({}); },
		indexNames: { contains: () => true }, createIndex() {},
		index: () => ({ openKeyCursor() {
			const all = [...map.entries()]; const r = {}; let i = 0;
			const step = () => later(r, i < all.length ? { primaryKey: all[i][0], key: all[i][1].timestamp, continue() { i++; step(); } } : null);
			step(); return r;
		} }),
	};
}
define('indexedDB', { open(name) {
	const stores = kept[name] = kept[name] || {};
	const db = {
		objectStoreNames: { contains: (n) => n in stores }, createObjectStore: (n) => shelf(stores[n] = new Map()), close() {},
		transaction() {
			const tx = { objectStore: (n) => shelf(stores[n]) };
			setTimeout(() => { if (tx.oncomplete) tx.oncomplete({}); if (opt.store) fs.writeFileSync(opt.store, require('v8').serialize(kept)); }, 30);
			return tx;
		},
	};
	const r = { result: db, transaction: { objectStore: (n) => shelf(stores[n]) } };
	setTimeout(() => { if (!Object.keys(stores).length && r.onupgradeneeded) r.onupgradeneeded({ target: r }); r.onsuccess && r.onsuccess({ target: r }); }, 0);
	return r;
} });

// Frames: one at a time, 60 a second, with how long each held the page
let nextFrame = 1;
let queue = new Map();
define('requestAnimationFrame', (f) => { queue.set(nextFrame, f); return nextFrame++; });
define('cancelAnimationFrame', (i) => queue.delete(i));
function frame() {
	const q = queue; queue = new Map();
	const t = real();
	if (opt.fast) clock += 1000 / 60;
	for (const f of q.values()) {
		try { f(now()); } catch (e) { stats.errors++; console.log('PAGE ERROR ' + (e && e.stack || e)); finish(1); }
	}
	const took = real() - t;
	if (q.size) {
		stats.frames++;
		stats.longest = Math.max(stats.longest, took);
		if (took > 250) stats.holds.push([+(t / 1000).toFixed(1), Math.round(took)]);
	}
	if (real() > opt.seconds * 1000) return finish(0);
	if (opt.fast) setImmediate(frame); else setTimeout(frame, Math.max(0, 1000 / 60 - took));
}
let over = false;
function finish(code) {
	if (over) return;
	over = true;
	const summary = window.pmAudio && window.pmAudio.summary ? window.pmAudio.summary() : '';
	console.log(`NODE PAGE: ${(real() / 1000).toFixed(0)} s, ${stats.frames} frames, longest ${Math.round(stats.longest)} ms, ${stats.programs} shaders, ${stats.draws} draws, script errors ${stats.errors}${summary ? ', ' + summary : ''}`);
	console.log('held over 250 ms, [second, ms]: ' + JSON.stringify(stats.holds.slice(0, 60)));
	process.exit(code || (stats.errors ? 1 : 0));
}

// What the game says
const say = (tag) => (...a) => {
	const s = a.map(String).join(' ');
	if (/SCRIPT ERROR|^ERROR|USER ERROR/.test(s) && !/in use (exist )?at exit/.test(s)) stats.errors++;
	process.stdout.write(tag + s + '\n');
};
console.log = say(''); console.error = (...a) => { say('! ')(...a.map((x) => (x && x.stack) || x)); if (!stats.frames || a[0] instanceof TypeError) { stats.errors++; } }; console.warn = say('? '); console.info = say('');

for (const k of opt.keys.split(/\s+/).filter(Boolean)) {
	const [at, rest] = k.split(':');
	const [code, held] = rest.split('*');
	const key = code.replace(/^Key/, '').replace(/^Digit/, '').toLowerCase();
	const send = (type) => { const e = { type, code, key: code.length > 4 && !code.startsWith('Key') ? code : key, repeat: false, location: 0, preventDefault() {}, stopPropagation() {}, getModifierState: () => false }; document.getElementById('canvas').dispatchEvent(e); events.dispatchEvent(e); };
	setTimeout(() => { send('keydown'); setTimeout(() => send('keyup'), Number(held || 0.1) * 1000); }, Number(at) * 1000);
}

window.__done = finish;
define('process', undefined);

// The page's own scripts, in order
const html = fs.readFileSync(path.join(dir, 'index.html'), 'utf8').replace(/<!--[\s\S]*?-->/g, '');
for (const m of html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/g)) {
	const src = /src="([^"]+)"/.exec(m[1]);
	let code = src ? fs.readFileSync(path.join(dir, src[1]), 'utf8') : m[2];
	if (/type="application/.test(m[1])) continue;
	code = code.replace('"args":[]', `"args":${JSON.stringify(opt.args ? ['--', ...opt.args.split(/\s+/).filter(Boolean)] : [])}`)
		.replace('engine.startGame({', 'engine.startGame({ onExit: (c) => window.__done(c),');
	vm.runInThisContext(code, { filename: src ? src[1] : 'index.html' });
}
frame();
