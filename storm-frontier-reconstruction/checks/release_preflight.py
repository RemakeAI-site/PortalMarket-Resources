"""A guard against releasing staging packages or touching any other world."""
import hashlib,json,os,re,subprocess,sys
from pathlib import Path
c=Path(__file__).resolve().parents[1]
base=c.parent/'sunken/publish/web'
web=Path(os.environ.get('STF_WEB_OUT',c/'publish/web'))
packs=Path(os.environ.get('STF_PACKS_OUT',c/'qa/release-packs'))
manifest=json.loads((packs/'manifest.json').read_text())
assert manifest['world_id']==8 and manifest['version']=='2.12.0' and not manifest['fixture']
assert manifest['baseline']=='e886c7f24e3fe61c6cfbb5e7045131f186e86a30'
fresh=[k for k in manifest['files'] if k.startswith('portal-loading-storm-')]
assert len(fresh)==1
oldjs=re.search(r'src="(portal-loading-sunken-[0-9a-f]+[.]js)"',(base/'index.html').read_text())[1]
before=(base/oldjs).read_text()
after=(web/fresh[0]).read_text()
def found(src,name): return json.loads(re.search(r'^const '+name+r' = (.*);$',src,re.M)[1])
a0,a1=found(before,'portalAssets'),found(after,'portalAssets')
r0,r1=found(before,'portalRecon'),found(after,'portalRecon')
p0,p1=found(before,'portalPacks'),found(after,'portalPacks')
assert {k:v for k,v in r0.items() if k!='8'}=={k:v for k,v in r1.items() if k!='8'}
assert r1['8']!=r0['8'] and r1['8']['file']=='storm-world-212'
assert all(a1[k]==v for k,v in a0.items())
for k in p0:
    now=p1[k]
    assert now['files'][:-1]==p0[k]['files']
    assert now['files'][-1].startswith('storm212-patch-')
    assert 'storm-world-212' not in now['files']
    assert now['size']==sum(a1[key][1] for key in now['files'])
assert fresh[0] in (web/'index.html').read_text()
expected=set(manifest['files'])
assert {f[0] for k in ['storm-world-212',*[p1[x]['files'][-1] for x in p1]] for f in a1[k][0]}=={f for f in expected if f.endswith('.bin')}
for name,digest in manifest['files'].items():
    assert hashlib.sha256((web/name).read_bytes()).hexdigest()==digest,name
assert hashlib.sha256((packs/'world-8.pck').read_bytes()).hexdigest()==manifest['world_pck_sha256']
if '--bytecheck-only' in sys.argv:
    print('Exact bytes, startup profiles, World 8 lazy package and all previous worlds verified')
    sys.exit(0)
qa=json.loads((c/'qa/independent-go.json').read_text())
assert qa['decision']=='GO' and qa['world_package']==manifest['world_pck_sha256']
assert qa['verified_profiles'] and len(qa['screenshots'])>=6
for s in qa['screenshots']:
    assert (c/'qa/final-views'/s).is_file(),s
keys=json.loads((c/'publish/web-blobs.json').read_text())
assert set(keys)=={f for f in expected if f.endswith('.bin')}
for f,h in keys.items():
    assert subprocess.check_output(['git','hash-object',str(web/f)],text=True).strip()==h,f
print('VERIFIED FINAL: independent GO, exact bytes, Storm-only lazy data, other worlds unchanged, all staged blobs validated')
