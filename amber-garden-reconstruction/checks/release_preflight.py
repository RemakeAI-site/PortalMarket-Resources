"""A guard against releasing staging packages or touching any other world."""
import hashlib,json,os,re,subprocess,sys
from pathlib import Path
c=Path(__file__).resolve().parents[1]
base=c.parent/'storm/publish/web'
web=Path(os.environ.get('AMG_WEB_OUT',c/'publish/web'))
packs=Path(os.environ.get('AMG_PACKS_OUT',c/'qa/release-packs'))
manifest=json.loads((packs/'manifest.json').read_text())
assert manifest['world_id']==9 and manifest['version']=='2.13.0' and not manifest['fixture']
assert manifest['baseline']=='f58788df32757343894a7f53f4aad1d2260a8d7c'
fresh=[k for k in manifest['files'] if k.startswith('portal-loading-amber-')]
assert len(fresh)==1
oldjs=re.search(r'src="(portal-loading-storm-[0-9a-f]+[.]js)"',(base/'index.html').read_text())[1]
before=(base/oldjs).read_text()
after=(web/fresh[0]).read_text()
def found(src,name): return json.loads(re.search(r'^const '+name+r' = (.*);$',src,re.M)[1])
a0,a1=found(before,'portalAssets'),found(after,'portalAssets')
r0,r1=found(before,'portalRecon'),found(after,'portalRecon')
p0,p1=found(before,'portalPacks'),found(after,'portalPacks')
assert {k:v for k,v in r0.items() if k!='9'}=={k:v for k,v in r1.items() if k!='9'}
assert r1['9']!=r0['9'] and r1['9']['file']=='amber-world-213'
assert all(a1[k]==v for k,v in a0.items())
for k in p0:
    now=p1[k]
    assert now['files'][:-1]==p0[k]['files']
    assert now['files'][-1].startswith('amber213-patch-')
    assert 'amber-world-213' not in now['files']
    assert now['size']==sum(a1[key][1] for key in now['files'])
assert fresh[0] in (web/'index.html').read_text()
expected=set(manifest['files'])
assert {f[0] for k in ['amber-world-213',*[p1[x]['files'][-1] for x in p1]] for f in a1[k][0]}=={f for f in expected if f.endswith('.bin')}
for name,digest in manifest['files'].items():
    assert hashlib.sha256((web/name).read_bytes()).hexdigest()==digest,name
assert hashlib.sha256((packs/'world-9.pck').read_bytes()).hexdigest()==manifest['world_pck_sha256']
if '--bytecheck-only' in sys.argv:
    print('Exact bytes, startup profiles, World 9 lazy package and all previous worlds verified')
    sys.exit(0)
qa=json.loads((c/'qa/independent-go.json').read_text())
assert qa['decision']=='GO' and qa['world_package']==manifest['world_pck_sha256']
assert qa['web_manifest_sha256']==hashlib.sha256((packs/'manifest.json').read_bytes()).hexdigest()
assert qa['source_diff_sha256']==hashlib.sha256((c/'qa/source-diff.json').read_bytes()).hexdigest()
assert set(qa['verified_profiles'])==set(p1) and len(qa['screenshots'])>=6
for s in qa['screenshots']:
    assert (c/'qa/final-views'/s).is_file(),s
keys=json.loads((c/'publish/web-blobs.json').read_text())
assert set(keys)=={f for f in expected if f.endswith('.bin')}
for f,h in keys.items():
    assert subprocess.check_output(['git','hash-object',str(web/f)],text=True).strip()==h,f
print('VERIFIED FINAL: independent GO, exact bytes, Amber-only lazy data, other worlds unchanged, all staged blobs validated')
