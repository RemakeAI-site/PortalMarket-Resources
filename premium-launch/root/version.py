from pathlib import Path
from pack_overlay import entries
p=Path('baseline/index.pck').read_bytes()
off,n,*_=entries(p)['project.binary']
b=p[112+off:112+off+n]; assert b.count(b'2.2.0')==1
Path('overlay/project.binary').write_bytes(b.replace(b'2.2.0',b'2.3.0'))
f=Path('integrated/project.godot')
f.write_text(f.read_text().replace('config/version="2.2.0"','config/version="2.3.0"'))
