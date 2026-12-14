"""Inject scoped inline loading screen and native first-frame bootstrap into release shell."""
import argparse,re,sys
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('out'); p.add_argument('--loader'); p.add_argument('--engine'); p.add_argument('--size',type=int)
args=p.parse_args()
root=Path(__file__).absolute().parent.parent
doc=(root/'baseline/web/index.html').read_text()
splash=(root/'w04/splash.html').read_text().strip()
css=(root/'w04/splash.css').read_text().strip()
boot=(root/'root/bootstrap.js').read_text().strip()
if args.size: boot=boot.replace('"index.pck":27124528',f'"index.pck":{args.size}')
start=doc.index('#status{position:fixed;')
stop=doc.index('#portal-mouse{',start)
doc=doc[:start]+css+'\n'+doc[stop:]
start=doc.index('<div id="status" data-mode="progress">')
stop=doc.index('<aside id="orientation"',start)
doc=doc[:start]+splash+'\n\t\t'+doc[stop:]
start=doc.index('const GODOT_CONFIG')
stop=doc.index('</script>',start)
doc=doc[:start]+boot+'\n\t\t'+doc[stop:]
if args.loader: doc=re.sub(r'portal-loading-store-[a-f0-9]+\.js',args.loader,doc)
if args.engine: doc=re.sub(r'index-engine-pc-3a4f5f9a6c4b8780\.js',args.engine,doc)
doc=doc.replace(' #orientation{display:block;', ' html[data-portal-stage=playing] #orientation{display:block;')
doc=doc.replace('<html lang="en">','<html lang="ru">')
for id in ['status','status-label','status-notice','status-retry','status-progress','canvas']:
 assert doc.count(f'id="{id}"')==1, id
Path(args.out).write_text(doc)
