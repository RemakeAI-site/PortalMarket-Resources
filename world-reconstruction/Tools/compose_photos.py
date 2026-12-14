"""Generate proof contact sheets from matched actual engine captures only."""
from pathlib import Path
import sys,math,json
from PIL import Image,ImageFont,ImageDraw
before,after,out=[Path(p) for p in sys.argv[1:4]]
out.mkdir(exist_ok=True,parents=True)
worlds={1:"Люмория",2:"Кубариум",3:"Хронос",5:"Морозный Архив",6:"Медная Пустошь",7:"Затонувший Порт",8:"Грозовой Предел",9:"Янтарный Сад",10:"Тихая Орбита",11:"Астральный Рубеж"}
angles={1:"east",2:"east",3:"north",5:"entry",6:"east",7:"west",8:"east",9:"east",10:"east",11:"entry"}
ranks={"entry":"Вход","east":"Восточный маршрут","west":"Западный маршрут","north":"Северная часть"}
font="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
title=ImageFont.truetype(font,26); sub=ImageFont.truetype(font,18); logo=ImageFont.truetype(font,29)
def vecdiff(a,b):return max(abs(x-y) for x,y in zip(a,b))
def names(p): return {k.name:k for k in p.glob("w*.png")}
beforefiles,afterfiles=names(before),names(after)
# Prioritize matching declared view; only compare the same actual pose.
def load(q):
 d=json.loads((q/"results.json").read_text())
 if isinstance(d,dict):
  if 'scenes' in d: return [{'world':scene['id'],**row} for scene in d['scenes'] for row in scene['shots']]
  for key in ["shots","frames","views","metrics","data"]:
   if isinstance(d.get(key),list) and d[key] and isinstance(d[key][0],dict):return d[key]
  vals=[v for v in d.values() if isinstance(v,dict) and 'eye'in v]
  return vals
 return d
def byname(d):
 m={}
 for k in d:
  n=k.get("file") or k.get("image") or k.get("path") or ""
  if n:m[Path(n).name]=k
  elif 'world'in k and 'name'in k:
   m[f"w{int(k['world']):02d}-{k['name']}.png"]=k
 return m
bm,am=byname(load(before)),byname(load(after))
w=1550; width=750; height=422; dy=486
metrics=[]
for group, ids in enumerate([list(worlds)[:4],list(worlds)[4:7],list(worlds)[7:]],1):
 im=Image.new("RGB",(w,60+dy*len(ids)),(10,18,24)); d=ImageDraw.Draw(im);d.text((20,13),f"PORTAL MARKET 2.4.0  /  РЕКОНСТРУКЦИЯ МИРОВ  {group}/3",font=logo,fill=(246,218,168))
 for j,id in enumerate(ids):
  choice=None
  for ang in [angles[id],"entry","east","west","north"]:
   n=f"w{id:02d}-{ang}.png"
   if n not in beforefiles or n not in afterfiles:continue
   b,a=bm.get(n,{}),am.get(n,{})
   if not ('eye'in a and 'eye'in b and 'aim'in a and 'aim'in b): continue
   if vecdiff(a['eye'],b['eye'])>0.030 or vecdiff(a['aim'],b['aim'])>.003:continue
   choice=(ang,n,b,a);break
  if choice is None: raise ValueError(f"No matched image for world {id}")
  ang,n,b,a=choice
  y=55+dy*j
  d.text((20,y),worlds[id]+"  ·  "+ranks[ang],font=title,fill=(240,229,206))
  for column,(directory,label) in enumerate([(before,"До · 2.3.0"),(after,"После · 2.4.0")]):
   x=20+column*768
   d.text((x,y+32),label,font=sub,fill=(183,201,204))
   photo=Image.open(directory/n).convert('RGB').resize((width,height),Image.Resampling.LANCZOS)
   im.paste(photo,(x,y+58))
  metrics.append((id,n,b.get('calls'),a.get('calls'),b.get('primitives'),a.get('primitives')))
 im.save(out/f"Portal Market - Worlds {group}.jpg",quality=89,optimize=True)
(out/"matched.tsv").write_text("\n".join("\t".join(map(str,row)) for row in metrics)+"\n")
