"""Append a World 9 patch to verified 2.12.0 PCKs without touching other worlds."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import gzip, hashlib, json, os, re, struct, subprocess, sys
C=Path(__file__).resolve().parents[1]
R=C.parent
PREVIOUS=R/'storm'
WORK=Path(os.environ.get("AMG_WORK", C/"build/PortalMarket"))
BASE=PREVIOUS/'publish/web'
APP_BASE=PREVIOUS/'qa/release-packs'
WEB=Path(os.environ['AMG_WEB_OUT']) if 'AMG_WEB_OUT' in os.environ else C/('qa/test-web' if '--fixture' in sys.argv else 'publish/web')
A=R/'baseline-web/files'
OUT=Path(os.environ['AMG_PACKS_OUT']) if 'AMG_PACKS_OUT' in os.environ else C/('qa/test-packs' if '--fixture' in sys.argv else 'qa/release-packs')
for p in (WEB,OUT,A): p.mkdir(exist_ok=True,parents=True)
H=(BASE/'index.html').read_text()
loader_old=re.search(r'src="(portal-loading-storm-[0-9a-f]+[.]js)"',H)[1]
S=(BASE/loader_old).read_text()
assets,packs,recon=(json.loads(re.search(rf'^const {k} = (.*);$',S,re.M)[1]) for k in ['portalAssets','portalPacks','portalRecon'])
BASE_SHA='f58788df32757343894a7f53f4aad1d2260a8d7c'
raw0='https://raw.githubusercontent.com/RemakeAI-site/PortalMarket-Resources/'+BASE_SHA+'/'
sha=lambda b:hashlib.sha256(b).hexdigest()
emitted=set()
startup_bytes={}
def fetch(f, length, digest):
    cached=next((d/f for d in [BASE,R/'web',PREVIOUS/'browser-fixture'] if (d/f).is_file()),None)
    if cached:
        b=cached.read_bytes()
        assert len(b)==length and sha(b)==digest,f
        return b
    if not (A/f).exists():
        tmp=A/(f+'.partial')
        subprocess.run(['curl','-fsSL','--retry','2','--max-time','90',raw0+f,'-o',str(tmp)],check=True)
        tmp.replace(A/f)
    b=(A/f).read_bytes()
    assert len(b)==length and sha(b)==digest,f
    return b
def unpack(key):
    parts,size,_=assets[key]
    b=gzip.decompress(b''.join(fetch(*part) for part in parts))
    assert len(b)==size,key
    return b
def entries(data):
    h=struct.unpack_from('<8I',data)
    assert h==(0x43504447,4,4,7,2,2,112,0),h
    directory=struct.unpack_from('<Q',data,32)[0]
    n,=struct.unpack_from('<I',data,directory)
    off=directory+4
    idx={}
    for _ in range(n):
        l,=struct.unpack_from('<I',data,off)
        off+=4
        name=data[off:off+l].rstrip(b'\0').decode('utf-8')
        off+=l
        pos,size,md,flags=struct.unpack_from('<QQ16sI',data,off)
        off+=36
        assert name and name not in idx
        idx[name]=(pos,size,md,flags)
    return directory,idx
def item(data,index,name):
    pos,size,md,flags=index[name]
    b=data[112+pos:112+pos+size]
    assert len(b)==size and hashlib.md5(b).digest()==md and not flags,name
    return b
def align(arr,base=0): arr.extend(b'\0'*(-(len(arr)+base)%16))
def directory_bytes(idx):
    arr=bytearray(struct.pack('<I',len(idx)))
    for n,v in sorted(idx.items()):
        name=n.encode();name+=b'\0'*(-len(name)%4)
        arr+=struct.pack('<I',len(name))+name+struct.pack('<QQ16sI',*v)
    align(arr)
    return bytes(arr)
def add_payload(payload,idx,work,base=0):
    for name,value in sorted(work.items()):
        if name.endswith('.gd'):
            idx.pop(name+'.remap',None);idx.pop(name+'c',None)
        align(payload,base)
        idx[name]=(base+len(payload)-112,len(value),hashlib.md5(value).digest(),0)
        payload.extend(value)
    align(payload,base)
    return payload,idx

def emit(key, prefix, payload):
    blob=gzip.compress(payload,compresslevel=8,mtime=0)
    parts=[]
    for i in range(0,len(blob),550_000):
        buf=blob[i:i+550_000]; digest=sha(buf)
        name=f'pm213-{prefix}-{digest[:16]}.bin'
        (WEB/name).write_bytes(buf)
        emitted.add(name)
        parts.append([name,len(buf),digest])
    assets[key]=[parts,len(payload),'application/octet-stream']
    return sum(x[1] for x in parts)

def version(data):
    # Godot's string slot is length-prefixed and padded to a multiple of four.
    old=b'2.12.0'; new=b'2.13.0'
    reply=struct.pack('<I',len(new))+new+b'\0'*(-len(new)%4)
    marker=struct.pack('<I',len(old))+old+b'\0'*(-len(old)%4)
    assert data.count(marker)==1 and len(marker)==len(reply)
    return data.replace(marker,reply)

BASE_KEY='pm-world-9.pck'
old_world_key=recon['9']['file']
orig_recon=json.loads(json.dumps(recon))
world_root,world_tail=unpack(BASE_KEY),unpack(old_world_key)
wold=bytearray(world_root+world_tail)
old_directory=recon['9']['directory']
struct.pack_into('<Q',wold,32,old_directory)
d,idx=entries(wold)
assert d==old_directory
(OUT/'before-world-9.pck').write_bytes(wold)
if '--prefetch' in sys.argv:
    print('world resources before:',len(idx),sorted(idx),flush=True)
    for p,cfg in packs.items():
        b=(APP_BASE/f'app-{p}.pck').read_bytes()
        off,slots=entries(b)
        assert off==cfg['directory'] and len(b)==cfg['size']
        cfg2=version(item(b,slots,'project.binary'))
        print(p,len(b),off,len(slots),sha(cfg2),flush=True)
    sys.exit(0)

world_new={}
for parent in ['scripts','assets']:
    for path in (WORK/parent).glob('amg_*'):
        items=path.rglob('*') if path.is_dir() else [path]
        for f in items:
            if f.is_file() and f.suffix not in {'.uid','.import','.blend','.py','.jsonl'}:
                world_new[str(f.relative_to(WORK))]=f.read_bytes()
legacy_tide='scripts/recon/mech_9.gd'
if (WORK/legacy_tide).read_bytes()!=(C/'source/PortalMarket'/legacy_tide).read_bytes():
    world_new[legacy_tide]=(WORK/legacy_tide).read_bytes()
assert 'scripts/amg_world.gd' in world_new and 'scripts/amg_terrain.gd' in world_new
if '--fixture' not in sys.argv:
    assert len(world_new)>15 and b'AMBER_TEST_ONLY_FLOOR' not in world_new['scripts/amg_terrain.gd']
    for role in ['botany','architecture','royal','resin','fauna','micro','surfaces','atmosphere','game','motion']:
        assert 'scripts/amg_'+role+'.gd' in world_new,role
    expected_diff=json.loads((C/'qa/source-diff.json').read_text())
    for name,value in world_new.items():
        assert name in expected_diff and sha(value)==expected_diff[name]['sha256'],('source differs from frozen world manifest',name)
new_len=len(wold)
payload,idx2=add_payload(bytearray(),dict(idx),world_new,new_len)
wsupp=world_tail+payload+directory_bytes(idx2)
fkey='amber-world-213'
wsize=emit(fkey,'amber',wsupp)
recon['9']={'file':fkey,'directory':new_len+len(payload)}
assert {k:v for k,v in recon.items() if k!='9'}=={k:v for k,v in orig_recon.items() if k!='9'}
candidate=bytearray(world_root+wsupp)
struct.pack_into('<Q',candidate,32,recon['9']['directory'])
_,actual=entries(candidate)
assert actual==idx2
for name,val in world_new.items(): assert item(candidate,actual,name)==val,name
(OUT/'world-9.pck').write_bytes(candidate)

for p,cfg in packs.items():
    orig=list(cfg['files'])
    b=(APP_BASE/f'app-{p}.pck').read_bytes()
    before,index=entries(b)
    assert before==cfg['directory'] and len(b)==cfg['size']
    before_sizes=sum(part[1] for key in ['index.wasm',*orig] for part in assets[key][0])
    delta={name:(WORK/name).read_bytes() for name in ['scripts/main.gd','scripts/main_previous.gd','scripts/expedition_frontier.gd','scripts/world_perimeter.gd']}
    # Allow existing catalog/economy data to change only if implementation actually changes it.
    for name in ['scripts/recon_activity.gd','scripts/context_targets.gd','scripts/world_action_card.gd','scripts/recon_activity.gd','scripts/expedition_finds.gd','scripts/world_relics.gd','scripts/ui.gd','scripts/premium_device.gd','scripts/art.gd','data/items.json','data/worlds.json']:
        ref=C/'source/PortalMarket'/name
        file=WORK/name
        if ref.is_file() and file.is_file() and ref.read_bytes()!=file.read_bytes():
            assert name in index or name+'.remap' in index,name
            delta[name]=file.read_bytes()
    if '--fixture' not in sys.argv:
        shared_sources=expected_diff.keys()-world_new.keys()-{'project.godot'}
        assert shared_sources <= delta.keys(), ('editor changes missing from startup patch', sorted(shared_sources-delta.keys()))
        assert all(sha(delta[name])==expected_diff[name]['sha256'] for name in shared_sources), ('startup scripts differ from frozen editor',p)
    delta['project.binary']=version(item(b,index,'project.binary'))
    tail,after=add_payload(bytearray(),dict(index),delta,len(b))
    directory=len(b)+len(tail)
    key=f'amber213-patch-{p}'
    newtail=tail+directory_bytes(after)
    patch_size=emit(key,p+'-patch',newtail)
    startup_bytes[p]={'before':before_sizes,'after':before_sizes+patch_size,'new_patch_only':patch_size}
    cfg.update(size=len(b)+len(newtail),files=[*orig,key],directory=directory)
    product=bytearray(b)+newtail
    struct.pack_into('<Q',product,32,directory)
    offset,verified=entries(product)
    assert offset==directory and verified==after and product[:32]==b[:32] and product[40:len(b)]==b[40:]
    for name,expected in delta.items(): assert item(product,verified,name)==expected,name
    (OUT/f'app-{p}.pck').write_bytes(product)
    print(p,len(b),len(product),sha(product),flush=True)
loader=S
assert loader.count('if (selected.directory)')==1
# The new lazy world is deliberately sent through four real fetch lanes
# rather than arming watchdogs for every part queued by the browser.
# Startup and all earlier world download behavior remain byte-equivalent.
transfer="if (name === 'storm-world-212') {"
bounded="if (name === 'storm-world-212' || name === 'amber-world-213') {"
assert loader.count(transfer)==1
loader=loader.replace(transfer,bounded,1)
for field,obj in [('portalAssets',assets),('portalPacks',packs),('portalRecon',recon)]:
    loader,n=re.subn(rf'^const {field} = .*;$',lambda _:f'const {field} = '+json.dumps(obj,ensure_ascii=False,separators=(',',':'))+';',loader,count=1,flags=re.M)
    assert n==1
name=f'portal-loading-amber-{sha(loader.encode())[:16]}.js'
(WEB/name).write_text(loader)
emitted.add(name)
assert H.count(loader_old)==1
(WEB/'index.html').write_text(H.replace(loader_old,name))
emitted.add('index.html')
release={
    'version':'2.13.0','baseline':BASE_SHA,'world_id':9,'fixture':'--fixture' in sys.argv,
    'files':{n:sha((WEB/n).read_bytes()) for n in sorted(emitted)},'startup_compressed':startup_bytes,
    'world_before_compressed':sum(p[1] for k in [BASE_KEY,old_world_key] for p in assets[k][0]),
    'world_after_compressed':sum(p[1] for p in assets[BASE_KEY][0])+wsize,
    'world_pck_sha256':sha(candidate), 'profiles':packs
}
(OUT/'manifest.json').write_text(json.dumps(release,indent=2)+'\n')
print(json.dumps(release))
