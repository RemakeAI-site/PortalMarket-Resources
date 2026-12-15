"""Private durable reconstruction checkpoint. Excludes user files and export binaries."""
import sys, hashlib, zipfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
suffixes={'.py','.gd','.gdshader','.md','.sh','.res','.bin','.tres','.tscn','.json','.txt','.c','.cjs','.conf'}
target=root/'snapshots'/f'Frozen-Archive-{sys.argv[1]}.zip'
target.parent.mkdir(exist_ok=True)
files=list((root/'tools').glob('*'))
build=root/'build'/'PortalMarket'
files.extend([build/'project.godot',*[build/'scripts'/name for name in ('main.gd','expedition_frontier.gd','world_perimeter.gd','context_targets.gd','world_action_card.gd','frozen_world.gd')]])
for w in root.glob('w[0-9][0-9]'):
 for d in ['scripts','qa','tests','tools','authoring','work']:
  for p in (w/d).glob('*'):
   if p.is_file() and p.suffix in suffixes and p.stat().st_size<2500000:
    files.append(p)
files.extend((root/'qa'/'before').glob('*.jpg'))
files.extend((root/'qa'/'before').glob('metrics.json'))
files.extend(p for p in (root/'qa').glob('*.log') if p.stat().st_size<500000)
with zipfile.ZipFile(target,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
 z.writestr('CHECKPOINT.txt','Unfinished Frozen Archive, Portal Market 2.8.0 baseline. Not a game build, not a public release.')
 for p in sorted(set(files)):
  if p.is_file(): z.write(p,p.relative_to(root).as_posix())
with zipfile.ZipFile(target) as z: assert z.testzip() is None
print(target, target.stat().st_size, hashlib.sha256(target.read_bytes()).hexdigest())
