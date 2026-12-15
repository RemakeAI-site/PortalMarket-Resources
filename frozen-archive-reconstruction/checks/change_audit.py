"""Fail closed if the Frozen Archive build overwrites another world's source."""
import hashlib,json,re,os
from pathlib import Path
R=Path(__file__).resolve().parents[1]
base=R/'source/PortalMarket'
cand=R/'build/PortalMarket'
shared=set(('project.godot','scripts/main.gd','scripts/expedition_frontier.gd',
            'scripts/world_perimeter.gd','scripts/context_targets.gd','scripts/world_action_card.gd',
            'scripts/recon/mech_5.gd'))
def authored(path):
    for root,dirs,files in os.walk(path):
        dirs[:]=[n for n in dirs if not n.startswith('.')]
        for name in files:
            if not name.startswith('.') and not name.endswith(('.uid','.import','.new')):
                yield (Path(root)/name).relative_to(path).as_posix()
a=set(authored(base));b=set(authored(cand)); assert not a-b, a-b
diff={}
for name in sorted(b):
    path=cand/name
    if name in a:
        before=base/name
        if os.path.samefile(path,before) or path.read_bytes()==before.read_bytes(): continue
        assert name in shared,name
    else:
        assert re.match(r'^scripts/frozen_[a-z0-9_]+\.(gd|gdshader|bin|res|tres|tscn)$',name),name
    raw=path.read_bytes()
    diff[name]={'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest()}
assert shared <= set(diff),shared-set(diff)
(R/'qa'/'source-diff.json').write_text(json.dumps(diff,indent=2)+'\n')
print('SOURCE CHANGE SCOPE VERIFIED',len(diff),len(a),'baseline files')
