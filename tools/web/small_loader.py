"""Adds the loader for the packed index.wasm and index.pck, and the share helper (pm_share.js), to an exported index.html (see build_web.sh)."""
import os
import sys

LOADER = """<script>
// This copy of the build is for hosts that cap file sizes and serve only some file types. The
// engine (index.wasm) and the game data (index.pck) ship gzipped and written out as base64 text
// (index.wasm.txt, index.pck.txt). When the Godot loader asks for either, fetch the text and
// turn it back into the original bytes here.
(function () {
	const realFetch = window.fetch.bind(window);
	const packed = { 'index.wasm': 'application/wasm', 'index.pck': 'application/octet-stream' };
	function fromBase64(text) {
		const bin = atob(text.replace(/\\s+/g, ''));
		const out = new Uint8Array(bin.length);
		for (let i = 0; i < bin.length; i++) {
			out[i] = bin.charCodeAt(i);
		}
		return out;
	}
	window.fetch = function (input, init) {
		const url = typeof input === 'string' ? input : (input && input.url) || '';
		const name = Object.keys(packed).find((n) => url === n || url.endsWith('/' + n));
		if (!name) {
			return realFetch(input, init);
		}
		return realFetch(url + '.txt', init).then(async (r) => {
			if (!r.ok) {
				return r;
			}
			let bytes = fromBase64(await r.text());
			if (bytes[0] === 0x1f && bytes[1] === 0x8b) {
				const unpacked = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
				bytes = new Uint8Array(await new Response(unpacked).arrayBuffer());
			}
			return new Response(bytes, { status: 200, headers: { 'Content-Type': packed[name], 'Content-Length': String(bytes.length) } });
		});
	};
})();
</script>
"""
SEARCH = ('<meta name="claude:search" content="P.M. is a PS1-style survival horror game played in the browser. '
          'A reporter explores an occult compound at night with fixed camera angles. WASD walks the way you press, and tank controls are a choice in Settings. '
          'On a touchscreen it shows a d-pad, A, B, X and Y buttons and R1 to raise a weapon; a keyboard or game controller also works. '
          'Similar to classic Resident Evil and Silent Hill style games.">\n'
          '\t\t<meta name="apple-mobile-web-app-capable" content="yes">\n')

path = sys.argv[1]
html = open(path, encoding="utf-8").read()
anchor = '<script src="index.js"></script>'
assert anchor in html, "index.js script tag not found"
share = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "pm_share.js"), encoding="utf-8").read()
html = html.replace(anchor, LOADER + "\t\t<script>\n" + share + "</script>\n\t\t" + anchor, 1)
html = html.replace("</title>\n", "</title>\n\t\t" + SEARCH, 1)
open(path, "w", encoding="utf-8").write(html)
print("added the gzip loader to", path)
