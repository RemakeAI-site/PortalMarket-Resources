"""Copy the verified, owned Storm modules atomically. Never touch baseline."""
from hashlib import sha256
import json, os, sys
from pathlib import Path

C=Path(__file__).resolve().parents[1]
T=Path(os.environ.get("STF_TARGET",C/"build/PortalMarket"))
PREFIX={
    1:('terrain',),2:('geology',),3:('micro',),4:('architecture',),5:('paths',),
    6:('power',),7:('station',),8:('surfaces',),9:('atmosphere',),10:('game','field','reaction','journal','grid'),
    11:('motion','sound','audio')
}
RUNTIME={'.gd','.gdshader','.gdshaderinc','.res','.tscn','.tres','.bin','.wav','.ogg','.png','.webp','.mesh'}
def path_owned(path, role):
    lead=path.name.partition('.')[0]
    return any(lead==f'stf_{key}' or lead.startswith(f'stf_{key}_') for key in PREFIX[role])

def accept(role):
    roots=C/f'w{role:02d}'
    files={}
    folders=['scripts','assets']
    for base in folders:
        d=roots/base
        if not d.is_dir(): continue
        for p in d.glob('*'):
            if not path_owned(p,role): continue
            leaves=sorted(p.rglob('*')) if p.is_dir() else [p]
            for f in leaves:
                if f.is_file() and not f.is_symlink() and f.suffix in RUNTIME:
                    name=f.relative_to(roots)
                    files[str(name)]=(f,sha256(f.read_bytes()).hexdigest())
    assert files, (role,'none')
    marker='scripts/stf_'+PREFIX[role][0]+'.gd'
    assert marker in files,(role,'missing main script')
    for k,(f,hash_) in files.items():
        t=T/k
        t.parent.mkdir(parents=True,exist_ok=True)
        b=f.read_bytes()
        assert sha256(b).hexdigest()==hash_,(role,'concurrent edit during handoff')
        temp=t.with_name(t.name+'.t')
        temp.write_bytes(b)
        temp.replace(t)
        assert sha256(t.read_bytes()).hexdigest()==hash_
    return {k:h for k,(_,h) in files.items()}

def main():
    roles=[int(arg) for arg in sys.argv[1:]]
    assert roles and all(r in PREFIX for r in roles)
    index=Path(os.environ.get("STF_MANIFEST",C/"qa/integrated-modules.json"))
    inventory=json.loads(index.read_text()) if index.exists() else {}
    for role in roles:
        result=accept(role)
        inventory[str(role)]=result
        print('integrated',role,len(result))
    seen=set()
    for role,items in inventory.items():
        assert not (seen & items.keys()),role
        seen.update(items)
    index.write_text(json.dumps(inventory,indent=2,sort_keys=True)+'\n')
if __name__=='__main__': main()
