from pathlib import Path
import re, json, gzip, hashlib, sys
from pack_overlay import CUT
commit=Path(sys.argv[1]).read_bytes()
stage=Path(sys.argv[2]); stage.mkdir(parents=True,exist_ok=True)
for pattern in ('index-store-*.bin','portal-loading-store-*.js'):
 for old in stage.glob(pattern): old.unlink()
raw=commit[:112]+commit[CUT:];packed=gzip.compress(raw,compresslevel=9,mtime=0)
d=hashlib.sha256(packed).hexdigest(); name=f'index-store-{d[:16]}.bin'
loader=Path('upstream/loader.js').read_text()
m=re.search(r'const portalAssets = (.+);',loader)
manifest=json.loads(m[1]); del manifest['index-global.bin']
manifest['index-store.bin']=[[[name,len(packed),d]],len(raw),'application/octet-stream']
loader=loader[:m.start(1)]+json.dumps(manifest,separators=(',',':'))+loader[m.end(1):]
loader=loader.replace("'index-global.bin'", "'index-store.bin'").replace('const pcPackLength = 26921664;',f'const pcPackLength = {len(commit)};')
assert "index-global" not in loader and f"const pcPackLength = {len(commit)};" in loader
loader_name='portal-loading-store-'+hashlib.sha256(loader.encode()).hexdigest()[:16]+'.js'
html=Path('upstream/index.html').read_text()
html,n=re.subn(r'portal-loading-global-[a-f0-9]+\.js',loader_name,html);assert n==1
html=html.replace('"index.pck":26921664',f'"index.pck":{len(commit)}')
(stage/'index.html').write_text(html);(stage/loader_name).write_text(loader);(stage/name).write_bytes(packed)
print(name,len(packed),loader_name,len(commit))
