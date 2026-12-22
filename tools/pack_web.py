#!/usr/bin/env python3
"""Packs the Web export for the playable claude.ai page.

That host caps a file at 32 MiB and serves no .pck, so the engine and the
game data ship as gzipped base64 text and index.html unpacks them.

  godot --headless --path . --export-release Web build/web/index.html
  python3 tools/pack_web.py build/web build/page
"""
import base64
import gzip
import pathlib
import shutil
import sys

SHIM = """<script>
// The host caps files at 32 MiB and serves no .pck, so the engine and game data ship as gzipped base64 text and are unpacked here.
(function(){const f=window.fetch.bind(window);
function unpack(t){let b;if(Uint8Array.fromBase64){b=Uint8Array.fromBase64(t);}else{const s=atob(t);b=new Uint8Array(s.length);for(let i=0;i<s.length;i++)b[i]=s.charCodeAt(i);}return new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip')));}
window.fetch=function(u,o){const s=String(u&&u.url||u);const m=s.match(/index\\.(wasm|pck)(\\?|$)/);
if(!m)return f(u,o);
return f(s.replace('index.'+m[1],'index.'+m[1]+'.gz.txt'),o).then(r=>{if(!r.ok)return r;return r.text().then(t=>unpack(t).arrayBuffer()).then(buf=>new Response(buf,{status:200,headers:{'Content-Type':m[1]==='wasm'?'application/wasm':'application/octet-stream','Content-Length':String(buf.byteLength)}}));});};})();
		</script>
		"""
SEARCH = ('<meta name="claude:search" content="Overdrive Angels, an adults-only (18+) arcade air hockey game '
          'with a synthwave neon look. Play one-on-one matches with mouse, keyboard or touch, use power '
          'shots, and climb a story ladder of rivals.">')

src, dst = map(pathlib.Path, sys.argv[1:3])
dst.mkdir(parents=True, exist_ok=True)
for p in src.iterdir():
    if p.suffix in (".wasm", ".pck"):
        (dst / (p.name + ".gz.txt")).write_bytes(base64.b64encode(gzip.compress(p.read_bytes(), 9, mtime=0)))
    elif p.name != "index.html" and p.suffix != ".import":
        shutil.copy(p, dst / p.name)
html = (src / "index.html").read_text()
tag = '<script src="index.js"></script>'
assert html.count(tag) == 1 and html.count("</title>") == 1
html = html.replace(tag, SHIM + tag).replace("</title>", "</title>\n\t\t" + SEARCH)
(dst / "index.html").write_text(html)
