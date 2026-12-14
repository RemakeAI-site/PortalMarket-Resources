"""Integrity checks that compare every packed file to the input, independently of the builder."""
import os, json, gzip, hashlib, re, struct, sys
from pathlib import Path
src, web, root = map(Path, sys.argv[1:4])
proof=Path(sys.argv[4]) if len(sys.argv)>4 else root/'proof'
def decompress(path, spec):
    files, size, mime = spec
    pieces=[]
    for name,length,sha in files:
        piece=(path/name).read_bytes()
        assert len(piece)==length and hashlib.sha256(piece).hexdigest()==sha
        pieces.append(piece)
    content=gzip.decompress(b''.join(pieces))
    assert len(content)==size
    return content
def entries(data):
    base=struct.unpack_from('<Q',data,24)[0]
    directory=struct.unpack_from('<Q',data,32)[0]
    n=struct.unpack_from('<I',data,directory)[0]; i=directory+4
    out={}
    for _ in range(n):
        k=struct.unpack_from('<I',data,i)[0]; i+=4
        key=data[i:i+k].decode('utf8').rstrip('\0'); i+=k
        off,size,md,flags=struct.unpack_from('<QQ16sI',data,i); i+=36
        value=data[base+off:base+off+size]
        assert len(value)==size and hashlib.md5(value).digest()==md and flags==0
        assert key not in out
        out[key]=value
    assert len(out)==n and i<=len(data)
    return out
def manifest(path):
    html=(path/'index.html').read_text()
    loader=re.search('src="(portal-loading-[^"]+\\.js)"',html)[1]
    content=(path/loader).read_text()
    return json.loads(re.search('const portalAssets = (.+);',content)[1])
before=manifest(web)
full=entries(src.read_bytes())
assets=manifest(root)
basecost=sum(c[1] for n,a in before.items() if not n.startswith('pm-world') for c in a[0])
# Regression: do not transfer the unused 6 MB tree in the base pack under any GPU configuration.
assert 'index-base.pck' not in assets, "Unused forest textures still loaded before the main menu"
report=json.loads((proof/'manifest.json').read_text())
forest={k for k in full if any(s in k for s in ('Bark_NormalTree','Leaves_NormalTree_C','CommonTree_1.gltf'))}
assert len(forest)==8
for script in ('engine','loader'):
    expected=report[script]
    assert hashlib.sha256((root/expected).read_bytes()).hexdigest()[:16] in expected
    assert expected in (root/'index.html').read_text()
for variant in report['packs']:
    desc=report['packs'][variant]
    total=sum(c[1] for file in ['index.wasm',*desc['files']] for c in assets[file][0])
    assert total < basecost*(.835 if variant=='both' else .657),total
    assembled=b''.join(decompress(root,assets[k]) for k in desc['files'])
    assert len(assembled)==desc['size']
    assert assembled==(proof/f'{variant}.pck').read_bytes()
    check=entries(assembled)
    omitted={k for k in full if variant!='both' and k.endswith('.'+('etc2' if variant=='s3tc' else 's3tc')+'.ctex')}
    assert set(full)-set(check)==forest|omitted
    assert set(check)<=set(full)
    for k,data in check.items():
        if data==full[k]: continue
        assert variant!='both' and k.endswith('.import') and b'path.s3tc=' in full[k] and b'path.etc2=' in full[k],k
        path=re.search(rb'\npath="res://([^"]+)"',data)[1].decode()
        assert path in check and path.endswith('.'+variant+'.ctex')
        assert b'path.s3tc=' not in data and b'path.etc2=' not in data
        assert 'path.'+variant+'="res://'+path+'"' in full[k].decode('utf8')
    print(variant,total,round(100*(1-total/basecost),2),'% fewer bytes than',basecost)
for name,a in before.items():
    if name.startswith('pm-world-') or name=='index.wasm':
        assert assets[name]==a,name
        if name=='index.wasm':continue
        original=decompress(web,a)
        staged=(proof/name).read_bytes()
        if name=='pm-world-1.pck':
            merged=bytearray(original+decompress(root,assets[report['forest']['file']]))
            struct.pack_into('<I',merged,32,report['forest']['directory'])
            assert bytes(merged)==staged
            expected=entries(original)
            assert not set(expected)&forest
            expected.update({k:full[k] for k in forest})
            assert entries(staged)==expected
        else: assert staged==original,name
print('All source paths accounted for. Original WASM, 10 worlds and shared chunk URLs preserved.')
