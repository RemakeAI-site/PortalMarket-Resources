from pathlib import Path
import zlib,gzip,hashlib,re,json,sys
w=Path('baseline/web'); loader=w/'portal-loading-store-d142d718047a3df2.js'; s=loader.read_text()
a=json.loads(re.search('const portalAssets = (.+);',s)[1])
seg=json.loads(re.search('const atlasSegments = (.+);',s)[1])
def unpack(key):
 parts,size,mime=a[key]
 out=[]
 for nm,n,h in parts:
  b=(w/nm).read_bytes()
  assert len(b)==n and hashlib.sha256(b).hexdigest()==h,nm
  out.append(b)
 raw=gzip.decompress(b''.join(out))
 assert len(raw)==size,key
 return raw
old=[unpack(k) for k in ('index-base.pck','index-update.bin','index-polish.bin')]
tail=unpack('index-store.bin')
raw=tail[:112]+b''.join(old[n][o:o+l] for n,o,l in seg)[112:25977600]+tail[112:]
assert len(raw)==27124528
sha=hashlib.sha256(raw).hexdigest();print(sha); assert sha.startswith('21aa8c0d') and sha.endswith('d921a1')
Path('baseline/index.pck').write_bytes(raw)
sys.path.insert(0,str(Path('baseline/BuildDocs').resolve()))
from pack_overlay import entries
e=entries(raw)
for k,(o,n,md,f) in sorted(e.items(),key=lambda i:-i[1][1])[:40]: print(n,k)
