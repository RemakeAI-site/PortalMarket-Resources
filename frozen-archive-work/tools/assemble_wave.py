"""Merge exactly authored role prefixes into the staging-only editable tree."""
import hashlib, json, shutil, sys
from pathlib import Path
R=Path(__file__).resolve().parents[1]
P=R/'build/PortalMarket'; Q=R/'qa'
roles={1:"terrain",2:"ice",3:"detail",4:"station",5:"lab",6:"glacier",7:"bank",8:"materials",9:"atmosphere",10:"game",11:"motion"}
requested=[int(s) for s in sys.argv[1:]]
assert len(set(requested))==len(requested), requested
result={}
for role in requested:
    stem='frozen_'+roles[role]
    source=R/f'w{role:02}'/'scripts'
    entries={}
    for p in sorted(source.glob(stem+'*')):
        if not p.is_file() or p.suffix not in ('.gd','.gdshader','.bin','.res','.tres','.tscn'): continue
        target=P/'scripts'/p.name
        tmp=target.with_name(target.name+'.incoming')
        shutil.copyfile(p,tmp)
        tmp.replace(target)
        data=target.read_bytes()
        entries[target.name]={"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()}
    assert stem+'.gd' in entries, (role,entries)
    result[role]=entries
stamp=Q/'wave-runtime.json'
past=json.loads(stamp.read_text()) if stamp.exists() else {}
past.update({str(k):v for k,v in result.items()})
stamp.write_text(json.dumps(past,indent=2)+'\n')
print(json.dumps({key:len(value) for key,value in result.items()}))
