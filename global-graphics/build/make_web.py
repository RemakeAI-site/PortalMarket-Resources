"""Replace only the revised PCK tail. All WASM and independent world packs stay cached."""
from pathlib import Path
import re, json, gzip, hashlib, sys, shutil
from pack_overlay import CUT
commit=Path(sys.argv[1]).read_bytes()
stage=Path(sys.argv[2]); stage.mkdir(parents=True,exist_ok=True)
raw=commit[:112]+commit[CUT:]
packed=gzip.compress(raw,compresslevel=9,mtime=0)
d=hashlib.sha256(packed).hexdigest(); name=f'index-global-{d[:16]}.bin'
loader=Path('upstream/loader.js').read_text()
m=re.search(r'const portalAssets = (.+);',loader)
manifest=json.loads(m[1]); del manifest['index-triad.bin']
manifest['index-global.bin']=[[[name,len(packed),d]],len(raw),'application/octet-stream']
loader=loader[:m.start(1)]+json.dumps(manifest,separators=(',',':'))+loader[m.end(1):]
loader=loader.replace("'index-triad.bin'", "'index-global.bin'").replace('const pcPackLength = 26538208;',f'const pcPackLength = {len(commit)};')
assert "index-triad" not in loader and f"const pcPackLength = {len(commit)};" in loader
loader_name='portal-loading-global-'+hashlib.sha256(loader.encode()).hexdigest()[:16]+'.js'
html=Path('upstream/index.html').read_text()
html,n=re.subn(r'portal-loading-triad-[a-f0-9]+\.js',loader_name,html);assert n==1
html=html.replace('"index.pck":26538208',f'"index.pck":{len(commit)}')
optional=Path('w18/global_loading.css')
if Path('w18/READY').exists() and optional.exists():
 css=optional.read_text()
 assert '</style' not in css.lower() and '@import' not in css.lower()
 assert html.count('</head>')==1
 html=html.replace('</head>','<style>\n'+css+'\n</style>\n</head>')
(stage/'index.html').write_text(html)
(stage/loader_name).write_text(loader)
(stage/name).write_bytes(packed)
print(name,len(packed),loader_name,len(commit))
