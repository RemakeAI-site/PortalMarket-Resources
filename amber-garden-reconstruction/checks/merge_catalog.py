"""Append six verified Amber products to the original shared catalogue and art."""
from pathlib import Path
import json,os,re,sys
c=Path(__file__).resolve().parents[1]
baseline=c/'source/PortalMarket'
target=Path(os.environ.get('AMG_TARGET',c/'build/PortalMarket'))
delta=Path(sys.argv[1])
add=json.loads((delta/'items.add.json').read_text())
cases={int(k):v for k,v in json.loads((delta/'design-map.json').read_text()).items()}
append=(delta/'art-methods.gd').read_text().strip()
raw=(baseline/'data/items.json').read_text().rstrip()
orig=json.loads(raw)
assert len(orig)==115 and raw.endswith('}') and all(k not in orig for k in add)
prices=[158,176,268,316,206,336]
sizes=[1,1,2,2,1,2]
stacks=[4,4,3,2,3,2]
rarities=[1,2,3,4,2,4]
assert set(add)=={f'x9_{i}' for i in range(4,10)}
assert set(cases)==set(range(94,100))
required=set(orig['x9_0'])
names=[];details=[]
for i in range(4,10):
 key=f'x9_{i}'; x=add[key]; pos=i-4
 assert x['origin']==9 and set(x)>=required,key
 for field,want in [('price',prices[pos]),('size',sizes[pos]),('stack',stacks[pos]),('rarity',rarities[pos])]:
  assert type(x[field]) is int and x[field]==want,(key,field)
 assert .50<=float(x['demand'])<=1.60
 assert set(x['equipment']) & {'display','glass','rack'}
 assert all(str(x[k]).strip() for k in ('name','description','property','category','source','storage','shape','icon'))
 names.append(x['name'].casefold());details.append(x['description'].strip().casefold())
assert len(names)==len(set(names)) and len(details)==len(set(details))
pretty=json.dumps(add,ensure_ascii=False,indent=2)
new=raw[:-1].rstrip()+',\n'+pretty[2:-1]+'}\n'
result=json.loads(new)
assert set(result)-set(orig)==set(add) and all(result[k]==v for k,v in orig.items())
art=target/'scripts/expedition_finds.gd'
initial=art.read_text()
tag='\t\t92: sun_seeds()\n'
assert initial.count(tag)==1
funcs=set(re.findall(r'^func (\w+)\(',initial,re.M))
extra=re.findall(r'^func (\w+)\(',append,re.M)
for k,v in cases.items():assert v in extra and re.fullmatch(r'[a-z_]\w*',v),k
assert len(extra)==len(set(extra)) and not (set(extra)&funcs)
assert not re.search(r'^\s*(extends|class_name|autoload|@tool)\b|\b(?:preload|load)\s*\(|ResourceLoader|res://scripts/amg_',append,re.M)
assert not re.search(r'^\t\t9[4-9]:',initial,re.M),"merge only once after clean Amber legacy art is restored"
result_art=initial.replace(tag,tag+''.join(f'\t\t{k}: {v}()\n' for k,v in sorted(cases.items())))+'\n\n'+append+'\n'
for k,v in cases.items():assert result_art.count(f'\t\t{k}: {v}()')==1
if '--check' not in sys.argv:
 for dest,data in [(target/'data/items.json',new),(art,result_art)]:
  tmp=dest.with_suffix(dest.suffix+'.amg.tmp');tmp.write_text(data);tmp.replace(dest)
print(f'Unchanged prior {len(orig)} catalogue entries; {len(add)} new bounded Amber SKUs by exact visual case.')
