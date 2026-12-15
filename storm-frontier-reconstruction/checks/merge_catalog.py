"""Append the ID8 catalogue and visual cases without touching legacy data."""
from pathlib import Path
import json,os,re,sys
c=Path(__file__).resolve().parents[1]
baseline=c/'source/PortalMarket'
target=Path(os.environ.get('STF_TARGET',c/'build/PortalMarket'))
delta=Path(sys.argv[1])
add=json.loads((delta/'items.add.json').read_text())
routes={int(k):v for k,v in json.loads((delta/'design-map.json').read_text()).items()}
append=(delta/'art-methods.gd').read_text().strip()
raw=(baseline/'data/items.json').read_text().rstrip()
orig=json.loads(raw)
assert len(orig)==111 and raw.endswith('}') and all(origin not in orig for origin in add)
assert 1<=len(add)<=6
assert all(re.fullmatch(r'x8_[4-9]',k) for k in add)
assert set(routes)=={80+int(k[-1]) for k in add}
base_shape=set(orig['x8_0'])
names=[]; skills=[]
for key,item in add.items():
    assert item['origin']==8,key
    assert set(item)>=base_shape,key
    assert type(item['price']) is int and 18<=item['price']<=570,key
    assert type(item['rarity']) is int and 0<=item['rarity']<=5,key
    assert all(type(item[k]) is int and 1<=item[k]<=8 for k in ['size','stack']),key
    assert .50<=float(item['demand'])<=1.60,key
    assert set(item['equipment']) & {'display','glass','rack'},key
    assert all(str(item[k]).strip() for k in ('name','description','property','category','source','storage','shape','icon'))
    names.append(item['name'].casefold())
    skills.append(item['description'].strip().casefold())
assert len(names)==len(set(names))
assert len(skills)==len(set(skills))
pretty=json.dumps(add,ensure_ascii=False,indent=2)
new=raw[:-1].rstrip()+',\n'+pretty[2:-1]+'}\n'
result=json.loads(new)
assert set(result)-set(orig)==set(add) and all(result[k]==v for k,v in orig.items())
art=target/'scripts/expedition_finds.gd'
initial=art.read_text()
tag='\t\t82: phosphor()\n'
assert initial.count(tag)==1
funcs=set(re.findall(r'^func (\w+)\(',initial,re.M))
extra=re.findall(r'^func (\w+)\(',append,re.M)
for k,v in routes.items():
    assert v in extra and re.fullmatch(r'[a-z_]\w*',v),k
assert len(extra)==len(set(extra)) and not (set(extra)&funcs)
assert not re.search(r'^\s*(extends|class_name|autoload|@tool)\b|\b(?:preload|load)\s*\(|ResourceLoader|res://scripts/stf_',append,re.M)
assert not re.search(r'^\t\t8[4-9]:',initial,re.M), "merge is expected once to an explicitly clean art snapshot"
result_art=initial.replace(tag,tag+''.join(f'\t\t{k}: {v}()\n' for k,v in sorted(routes.items())))+'\n\n'+append+'\n'
for k,v in routes.items():assert result_art.count(f'\t\t{k}: {v}()')==1
if '--check' not in sys.argv:
    for dest,data in [(target/'data/items.json',new),(art,result_art)]:
        tmp=dest.with_suffix(dest.suffix+'.stf-tmp')
        tmp.write_text(data)
        tmp.replace(dest)
print(f'Unchanged prior {len(orig)} catalogue entries; {len(add)} new bounded Storm SKUs by exact visual case.')
