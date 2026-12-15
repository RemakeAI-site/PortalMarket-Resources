"""Validate and atomically merge Copper-only additions to shared store code."""
from pathlib import Path
from typing import Any
import json, os, re, sys

c=Path(__file__).resolve().parents[1]
base=c/'source/PortalMarket'
out=Path(os.environ.get('COPPER_TARGET',c/'build/PortalMarket'))
proposed_catalog, proposed_art=map(Path,sys.argv[1:3])
prior=json.loads((base/'data/items.json').read_text())
candidate=json.loads(proposed_catalog.read_text())
assert isinstance(prior,dict) and isinstance(candidate,dict)
expected={f'x6_{i}' for i in range(4,8)}
assert set(candidate)-set(prior) == expected
assert all(k in candidate and candidate[k]==v for k,v in prior.items()),"Existing catalog entries must be byte-semantically unchanged"
canonical_keys=set(prior['x6_2'])
stations={'rack','display','glass'}
icons={d.get('icon') for d in prior.values()}
for sku in sorted(expected):
    item: dict[str,Any]=candidate[sku]
    assert set(item)>=canonical_keys,sku
    assert item['origin']==6 and item['icon'] in icons,sku
    assert 1<=item['rarity']<=5 and 1<=item['size']<=3 and 1<=item['stack']<=10,sku
    assert 120<=item['price']<=550 and .7<=item['demand']<=1.4,sku
    assert bool(set(item['equipment']) & stations),sku
    assert all(item[k] and isinstance(item[k],str) for k in ['name','description','category','shape','property','source']),sku
print('Source catalog preserved',len(prior),'items; Copper additions:',sorted(expected))

art_name='scripts/expedition_finds.gd'
before=(base/art_name).read_text()
after=proposed_art.read_text()
# The originally exported shared model library stays intact. Allow only four
# supplemental design routes and additive Copper models/helpers.
def routes(s):
    match=re.search(r'(?ms)^func design\(sku: int\).*?:(.*?)^func ',s)
    assert match
    return {int(id):v for id,v in re.findall(r'^\t\t(\d+): ([a-zA-Z_][a-zA-Z_0-9]+)\(\)\s*$',match[1],re.M)}
old, new=routes(before),routes(after)
assert all(new.get(k)==v for k,v in old.items()) and set(new)-set(old)=={64,65,66,67}
from difflib import SequenceMatcher
obsolete=[a for code,i,j,k,l in SequenceMatcher(a=before.splitlines(),b=after.splitlines(),autojunk=False).get_opcodes() if code in ['delete','replace'] for a in before.splitlines()[i:j] if a.strip()]
assert not obsolete,obsolete
for id in range(64,68):
    assert bool(re.search(r'^func '+re.escape(new[id])+r'\(',after,re.M)),(id,new[id])
def atomic(relative,read):
    dst=out/relative
    temp=dst.with_name(dst.name+'.cpr-update')
    temp.write_bytes(read.read_bytes())
    temp.replace(dst)
if '--check' not in sys.argv:
    atomic('data/items.json',proposed_catalog)
    atomic(art_name,proposed_art)
print('Shared art has four additional models with all original cases retained.')
