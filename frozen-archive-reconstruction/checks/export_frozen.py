"""Lossless narrow web patch for 2.8.0. No asset of another world is rewritten."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import gzip, hashlib, json, re, struct, subprocess, sys
R=Path(__file__).resolve().parents[1]
C=R/'build/PortalMarket'; BASE=R/'baseline-web'; WEB=R/'web'
A=BASE/'files'; OUT=R/'qa/release-packs'
for directory in (A,OUT,WEB): directory.mkdir(exist_ok=True,parents=True)
S=BASE.joinpath('loading.js').read_text()
H=BASE.joinpath('index.html').read_text()
assets,packs,recon=(json.loads(re.search(rf'^const {k} = (.*);$',S,re.M)[1]) for k in ['portalAssets','portalPacks','portalRecon'])
sha=lambda b:hashlib.sha256(b).hexdigest()
emitted=set()
startup_bytes={}
raw0='https://raw.githubusercontent.com/RemakeAI-site/PortalMarket-Resources/aaa8fdc1b819166e0a011b621b7a2fa1c7d880f9/'
def fetch(f, length, digest):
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

need=set(['index.wasm','recon-world-5','pm-world-5.pck']+
 [key for cfg in packs.values() for key in cfg['files']])
with ThreadPoolExecutor(max_workers=10) as ex: results=dict(zip(sorted(need),ex.map(unpack,sorted(need))))
print('Verified original compressed part sizes and digests',flush=True)
wold=bytearray(results['pm-world-5.pck']+results[recon['5']['file']])
struct.pack_into('<Q',wold,32,recon['5']['directory'])
(OUT/'before-world-5.pck').write_bytes(wold)
if '--prefetch' in sys.argv:
    for p,cfg in packs.items():
        b=b''.join(results[key] for key in cfg['files'])
        d,idx=entries(b)
        print(p,d,len(idx),[n for n in idx if any(f in n for f in ('main.gd','expedition_frontier','world_perimeter','project.binary'))])
    d,idx=entries(wold); print('W5',d,len(idx),sorted(idx))
    sys.exit(0)
work_w={}
for p in (C/'scripts').rglob('frozen_*'):
    if p.is_file() and p.suffix in {'.gd','.gdshader','.bin','.res','.tres','.tscn'}:
        work_w[str(p.relative_to(C))]=p.read_bytes()
for p in ['scripts/recon/mech_5.gd']:
    if (C/p).read_bytes() != (R/'source/PortalMarket'/p).read_bytes():
        work_w[p]=(C/p).read_bytes()
if '--stub' not in sys.argv: assert len(work_w)>18,len(work_w)
def emit(key,prefix,b):
    blob=gzip.compress(b,compresslevel=9,mtime=0)
    parts=[]
    for i in range(0,len(blob),550_000):
        z=blob[i:i+550_000]; h=sha(z)
        name='pm29-'+prefix+'-'+h[:16]+'.bin'
        (WEB/name).write_bytes(z)
        emitted.add(name)
        parts.append([name,len(z),h])
    assets[key]=[parts,len(b),'application/octet-stream']
    return sum(p[1] for p in parts)
d,idx=entries(wold)
old_tail=results[recon['5']['file']]
base=len(wold)
payload,idx2=add_payload(bytearray(),dict(idx),work_w,base)
wsupp=old_tail+payload+directory_bytes(idx2)
wsize=emit('frozen-world-29','frozen',wsupp)
recon['5']={'file':'frozen-world-29','directory':base+len(payload)}
candidate=bytearray(results['pm-world-5.pck']+wsupp)
struct.pack_into('<Q',candidate,32,recon['5']['directory'])
_,actual=entries(candidate);assert actual==idx2
for name,val in work_w.items(): assert item(candidate,actual,name)==val,name
(OUT/'world-5.pck').write_bytes(candidate)
for p,cfg in packs.items():
    orig=list(cfg['files'])
    b=b''.join(results[key] for key in orig)
    before,idx=entries(b)
    assert before==sum(len(results[key]) for key in orig[:-1])
    delta={}
    for name in ['scripts/main.gd','scripts/expedition_frontier.gd','scripts/world_perimeter.gd','scripts/context_targets.gd','scripts/world_action_card.gd']:
        assert name in idx or name+'.remap' in idx or name.endswith('expedition_frontier.gd')
        delta[name]=(C/name).read_bytes()
    cfgname='project.binary'
    old=item(b,idx,cfgname)
    assert old.count(b'2.8.0')==1
    delta[cfgname]=old.replace(b'2.8.0',b'2.9.0')
    tail,afteridx=add_payload(bytearray(),dict(idx),delta,len(b))
    directory=len(b)+len(tail)
    key=f'frozen29-patch-{p}'
    newtail=tail+directory_bytes(afteridx)
    patch_bytes=emit(key,p+'-patch',newtail)
    cold=sum(part[1] for k in ['index.wasm',*orig] for part in assets[k][0])
    startup_bytes[p]={'before':cold,'after':cold+patch_bytes,'new_patch_only':patch_bytes}
    cfg.update(size=len(b)+len(newtail),files=[*orig,key],directory=directory)
    product=bytearray(b)+newtail
    struct.pack_into('<Q',product,32,directory)
    assert product[:32]==b[:32] and product[40:len(b)]==b[40:]
    offset,verified=entries(product); assert offset==directory and verified==afteridx
    for name,expected in delta.items(): assert item(product,verified,name)==expected,name
    (OUT/('app-'+p+'.pck')).write_bytes(product)
    print(p,len(b),len(product),sha(product))
loader=S.replace('const pack = await assemble(selected.files, selected.size);',
    'const pack = await assemble(selected.files, selected.size);\n      if (selected.directory) new DataView(pack).setUint32(32, selected.directory, true);')
assert 'if (selected.directory)' in loader
for field,obj in [('portalAssets',assets),('portalPacks',packs),('portalRecon',recon)]:
    loader=re.sub(rf'^const {field} = .*;$',lambda _:f'const {field} = '+json.dumps(obj,ensure_ascii=False,separators=(',',':'))+';',loader,count=1,flags=re.M)
name=f'portal-loading-frozen-{sha(loader.encode())[:16]}.js'
(WEB/name).write_text(loader)
emitted.add(name)
page=re.sub(r'portal-loading-alchemy-[0-9a-f]+\.js',name,H,count=1)
assert name in page
(WEB/'index.html').write_text(page)
emitted.add('index.html')
release={'version':'2.9.0','baseline':'aaa8fdc1b819166e0a011b621b7a2fa1c7d880f9','world_id':5,'files':{n:sha((WEB/n).read_bytes()) for n in sorted(emitted)},'startup_compressed':startup_bytes,'world_before_compressed':sum(p[1] for p in assets['pm-world-5.pck'][0])+sum(p[1] for p in assets['recon-world-5'][0]),'world_after_compressed':sum(p[1] for p in assets['pm-world-5.pck'][0])+wsize,'world_pck_sha256':sha(candidate),'profiles':packs}
(OUT/'manifest.json').write_text(json.dumps(release,indent=2)+'\n')
print(json.dumps(release))
