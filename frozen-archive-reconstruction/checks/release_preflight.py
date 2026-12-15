"""Verify 2.9.0 release data and keep the nine untouched worlds byte-addressed."""
import hashlib,json,re,subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]
manifest=json.loads((root/'qa/release-packs/manifest.json').read_text())
web=root/'web'
old=(root/'baseline-web/loading.js').read_text()
fresh=[k for k in manifest['files'] if k.startswith('portal-loading-frozen-')]
assert len(fresh)==1
new=(web/fresh[0]).read_text()
def get(src,name): return json.loads(re.search(r'^const '+name+r' = (.*);$',src,re.M)[1])
a0,a1=get(old,'portalAssets'),get(new,'portalAssets')
r0,r1=get(old,'portalRecon'),get(new,'portalRecon')
p0,p1=get(old,'portalPacks'),get(new,'portalPacks')
assert all(a1[k]==v for k,v in a0.items())
assert all(r1.get(str(k))==r0.get(str(k)) for k in (1,2,3,6,7,8,9,10,11))
assert r1['5']!=r0['5'] and r1['5']['file']=='frozen-world-29'
for name in p0:
 assert p1[name]['files'][:-1]==p0[name]['files']
 assert p1[name]['files'][-1].startswith('frozen29-patch-') and 'frozen-world-29' not in p1[name]['files']
 assert p1[name]['size']==sum(a1[f][1] for f in p1[name]['files'])
assert fresh[0] in (web/'index.html').read_text()
changed_web=set(manifest['files'])
assert {f[0] for k in ['frozen-world-29',*[p1[x]['files'][-1] for x in p1]] for f in a1[k][0]}=={f for f in changed_web if f.endswith('.bin')}
for name,want in manifest['files'].items():
 assert hashlib.sha256((web/name).read_bytes()).hexdigest()==want,name
assert hashlib.sha256((root/'qa/release-packs/world-5.pck').read_bytes()).hexdigest()==manifest['world_pck_sha256']
keys=json.loads((root/'publish/web-blobs.json').read_text())
assert set(keys)=={f for f in changed_web if f.endswith('.bin')}
for f,sha in keys.items():
 assert subprocess.check_output(['git','hash-object',str(web/f)],text=True).strip()==sha,f
print('VERIFIED: exact digests, frozen-only lazy package, nine unchanged world manifests, three cached startup variants and all staged Git blobs')
