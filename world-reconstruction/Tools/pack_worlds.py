"""Preserve original atlas downloads and append only one small reconstruction pack per visited world."""
from pathlib import Path
import gzip,sys,re,json,hashlib,struct,os
sys.path.insert(0,str(Path(os.environ.get("PORTAL_LAUNCH_ROOT","/tmp/portal-launch"))/"w06"))
from make_launch import read_dir,append_segment,append_dir
WORLDS=(1,2,3,5,6,7,8,9,10,11)
overlay,delta,proof=map(Path,sys.argv[1:4])
assert proof.is_dir()
recon={}
old_loader,=list(delta.glob("portal-loading-launch-*.js"))
src=old_loader.read_text()
m=re.search(r"const portalAssets = (.+);",src)
manifest=json.loads(m[1])
for id in WORLDS:
 root=overlay/str(id)
 files={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob("*") if p.is_file()}
 assert f"scripts/recon/land_{id}.gd" in files,id
 assert f"scripts/recon/mech_{id}.gd" in files,id
 # current proof carries the original forest appendix for world 1.
 p=proof/f"pm-world-{id}.pck"
 old=p.read_bytes()
 data=bytearray(old)
 idx=read_dir(old)
 append_segment(data,idx,files)
 directory=append_dir(data,idx)
 assert data[:32]==old[:32] and data[40:len(old)]==old[40:]
 suffix=bytes(data[len(old):])
 b=gzip.compress(suffix,compresslevel=9,mtime=0)
 sha=hashlib.sha256(b).hexdigest()
 name=f"pm-recon-world-{id}-{sha[:16]}.bin"
 (delta/name).write_bytes(b)
 key=f"recon-world-{id}"
 manifest[key]=[[[name,len(b),sha]],len(suffix),"application/octet-stream"]
 recon[str(id)]={"file":key,"directory":directory}
 p.write_bytes(data)
 print(id,"delta",len(b),"bytes",len(files),"files",flush=True)
src=src[:m.start(1)]+json.dumps(manifest,separators=(',',':'))+src[m.end(1):]
src=src.replace('const portalForest = ', 'const portalRecon = '+json.dumps(recon,separators=(',',':'))+';\nconst portalForest = ',1)
needle='    const files = key === 1 ? [file, portalForest.file] : [file];'
assert src.count(needle)==1
src=src.replace(needle,needle+'\n    const reconstruction = portalRecon[key];\n    if (reconstruction) files.push(reconstruction.file);',1)
needle='      if (key === 1) new DataView(buffer).setUint32(32, portalForest.directory, true);'
assert src.count(needle)==1
src=src.replace(needle,'      if (reconstruction) new DataView(buffer).setUint32(32, reconstruction.directory, true);\n      else '+needle.strip(),1)
s=src.encode()
loader=f"portal-loading-reconstruction-{hashlib.sha256(s).hexdigest()[:16]}.js"
(delta/loader).write_bytes(s)
page=delta/'index.html'
html=page.read_text()
assert old_loader.name in html
page.write_text(html.replace(old_loader.name,loader,1))
old_loader.unlink()
print(loader)
