"""Bundle only S03, never project fixtures, caches or other contributors' sources."""
from pathlib import Path
import hashlib,zipfile,os
root=Path(__file__).resolve().parents[1]
os.chdir(root)
parts=[]
for line in Path('SHA256SUMS').read_text().splitlines():
    digest,src=line.split()
    assert src.startswith('scripts/stf_micro')
    path=Path(src)
    assert hashlib.sha256(path.read_bytes()).hexdigest()==digest
    parts.append(path)
assert len(parts)==3
for folder in ('authoring','tests'):
    parts.extend(sorted(p for p in Path(folder).iterdir() if p.suffix in ('.py','.gd','.sh')))
parts.extend(map(Path,['README.md','project.godot','SHA256SUMS','qa/audit.json','qa/authoring.json','qa/result.json','qa/contact.json','qa/approved/coats.sha256']))
out=Path('stf_micro_source.zip')
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    for p in parts:
        assert not p.is_symlink() and p.is_file() and not p.is_absolute()
        info=zipfile.ZipInfo(p.as_posix(),date_time=(2026,12,15,0,0,0))
        info.compress_type=zipfile.ZIP_DEFLATED
        info.external_attr=(0o100755 if p.suffix=='.sh' else 0o100644)<<16
        z.writestr(info,p.read_bytes())
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
    print(len(z.infolist()),'files;',out.stat().st_size,'bytes;',hashlib.sha256(out.read_bytes()).hexdigest())
