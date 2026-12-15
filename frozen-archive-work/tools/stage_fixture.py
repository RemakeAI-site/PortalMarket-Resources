import concurrent.futures, json, os, re, shutil, subprocess
from pathlib import Path
R=Path(__file__).resolve().parents[1]
src=R/'baseline-web'; now=R/'web'
base='https://raw.githubusercontent.com/RemakeAI-site/PortalMarket-Resources/aaa8fdc1b819166e0a011b621b7a2fa1c7d880f9/'
new=(now/'index.html').read_text()
loader=re.search(r'<script src="(portal-loading-frozen-[a-z0-9]+\.js)"',new)[1]
manifest=json.loads(re.search(r'^const portalAssets = (.*);$',(now/loader).read_text(),re.M)[1])
configs=json.loads(re.search(r'^const portalPacks = (.*);$',(now/loader).read_text(),re.M)[1])
filekeys=set(['index.wasm','pm-world-5.pck','frozen-world-29','recon-world-5']+[k for c in configs.values() for k in c['files']])
filelist=set(re.findall(r'(?:src|href)=["\']([^"\']+)["\']',(src/'index.html').read_text()))
filelist|={'index.audio.worklet.js','index.audio.position.worklet.js', 'index.icon.png','index.apple-touch-icon.png'}
filelist={p for p in filelist if re.fullmatch(r'[-.\w]+\.(?:png|webp|js|ico|svg)',p)}
filelist.update(x[0] for k in filekeys for x in manifest[k][0])
dest=R/'browser-fixture'
dest.mkdir(exist_ok=True)
def stage(f):
    cur=now/f
    if not cur.exists(): cur=src/'files'/f
    if not cur.exists(): cur=src/f
    if not cur.exists():
        cur=src/'files'/f
        subprocess.run(['curl','-fsSL','--retry','2','--max-time','60',base+f,'-o',str(cur)],check=True)
    (dest/f).unlink(missing_ok=True)
    os.link(cur,dest/f)
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex: list(ex.map(stage,sorted(filelist)))
for p in now.glob('*'):
    if p.is_file():
        (dest/p.name).unlink(missing_ok=True)
        os.link(p,dest/p.name)
print('browser fixture staged', len(filelist))
