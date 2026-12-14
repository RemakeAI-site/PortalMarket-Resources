"""Reproducibly append reviewed files to the exact Godot 4.7.2 web game pack."""
import hashlib, struct, sys
from pathlib import Path
CUT=25977600
def sha(x):return hashlib.sha256(x).hexdigest()
def entries(data):
 if struct.unpack_from('<8I',data)[:8]!=(0x43504447,4,4,7,2,2,112,0): raise ValueError('unsupported PCK')
 off=struct.unpack_from('<Q',data,32)[0]
 n,=struct.unpack_from('<I',data,off);off+=4
 out={}
 for _ in range(n):
  l,=struct.unpack_from('<I',data,off);off+=4
  name=data[off:off+l].rstrip(b'\0').decode('utf-8');off+=l
  o,size,sig,flags=struct.unpack_from('<QQ16sI',data,off);off+=36
  assert name and name not in out
  out[name]=(o,size,sig,flags)
 return out
def patch(src, path):
 idx=entries(src)
 payload=bytearray(src[:struct.unpack_from('<Q',src,32)[0]])
 assert Path(path).exists()
 for p in sorted(Path(path).rglob('*')):
  if not p.is_file(): continue
  name=p.relative_to(path).as_posix()
  assert not name.startswith('.') and p.suffix in {'.gd','.gdshader','.tres','.tscn','.png','.webp','.svg','.binary'}, name
  if p.suffix=='.gd':
   idx.pop(name+'.remap',None)
   idx.pop(name+'c',None)
  raw=p.read_bytes()
  payload.extend(b'\0'*(-len(payload)%16))
  idx[name]=(len(payload)-112,len(raw),hashlib.md5(raw).digest(),0)
  payload.extend(raw)
 payload.extend(b'\0'*(-len(payload)%16))
 struct.pack_into('<Q',payload,32,len(payload))
 payload.extend(struct.pack('<I',len(idx)))
 for name, val in sorted(idx.items()):
  b=name.encode();b+=b'\0'*(-len(b)%4)
  payload+=struct.pack('<I',len(b))+b+struct.pack('<QQ16sI',*val)
 payload.extend(b'\0'*(-len(payload)%16)); out=bytes(payload)
 assert entries(out)==idx
 for name,(offset,n,h,flags) in idx.items():
  assert flags==0 and hashlib.md5(out[offset+112:offset+112+n]).digest()==h, name
 assert src[112:CUT]==out[112:CUT]
 return out
if __name__=='__main__':
 source, overlay, dest=sys.argv[1:]; d=patch(Path(source).read_bytes(),overlay)
 Path(dest).write_bytes(d); print(len(d),sha(d))
