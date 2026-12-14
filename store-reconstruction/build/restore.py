import gzip, hashlib, json, re, subprocess, concurrent.futures, pathlib
P=pathlib.Path
S=P('upstream/loader.js').read_text()
A=json.loads(re.search(r'const portalAssets = (.+);',S)[1])
seg=json.loads(re.search(r'const atlasSegments = (.+);',S)[1])
root='https://raw.githubusercontent.com/RemakeAI-site/PortalMarket-Resources/21a3da6adec78d5e3b0798be47424564f5258ff0/'
for d in ['upstream/chunks','baseline','upstream/web']: P(d).mkdir(exist_ok=True)
def get(part):
 n,sz,h=part; p=P('upstream/chunks')/n
 if not p.exists() or p.stat().st_size!=sz:
  subprocess.run(['curl','-fsSL','--connect-timeout','8','--max-time','90','--retry','3',root+n,'-o',str(p)],check=True)
 b=p.read_bytes(); assert len(b)==sz and hashlib.sha256(b).hexdigest()==h,n;return b
def core():
 with concurrent.futures.ThreadPoolExecutor(12) as p:
  fs={n:[p.submit(get,x) for x in A[n][0]] for n in ('index-base.pck','index-update.bin','index-polish.bin','index-global.bin')}
  def unpack(v):
   b=gzip.decompress(b''.join(i.result() for i in v));return b
  b,u,k,t=[unpack(v) for v in fs.values()]
  b0=[b,u,k];f=b''.join(b0[n][o:o+l] for n,o,l in seg)
  j=t[:112]+f[112:25977600]+t[112:]
  h=hashlib.sha256(j).hexdigest();assert len(j)==26921664 and h=='4319f54d0ff2f7e02b783df0e20cedc8e0dbda6cc2a2c53b492f4c08259899ec',h
  P('baseline/base.pck').write_bytes(j)
  print('Pinned core SHA',h,flush=True)
def rest():
 with concurrent.futures.ThreadPoolExecutor(12) as p:
  fs={n:[p.submit(get,x) for x in A[n][0]] for n in A if n.startswith('pm-') or n=='index.wasm'}
  for n,v in fs.items():
   if n.startswith('pm-'):
    d=gzip.decompress(b''.join(i.result() for i in v));assert len(d)==A[n][1]
    (P('baseline')/n).write_bytes(d);print(n,flush=True)
   else: [i.result() for i in v]
if __name__=='__main__':
 import sys
 (rest if len(sys.argv)>1 else core)()
