import json,sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
d=Path('/tmp/lumoria')
old,new,out=map(Path,sys.argv[1:4])
out.mkdir(parents=True,exist_ok=True)
before={s['name']:s for s in json.loads((old/'results.json').read_text())['shots']}
after={s['name']:s for s in json.loads((new/'results.json').read_text())['shots']}
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
title=ImageFont.truetype(font,24); fine=ImageFont.truetype(font,18); logo=ImageFont.truetype(font,32)
panels=[
 [('entry','Первый шаг в Люмории'),('tree','Древнее дерево и его корни'),('west','Западная тропа')],
 [('grotto','Каскадный грот'),('north','Подход к Стеклянному саду'),('greenhouse','Внутри оранжереи')],
 [('east','Сад фонарей'),('ground','Мох, грибы и опавшие семена'),('home','Обратный портал')],
]
rows=[]
def draw_pair(draw,im,y,old,new,name,label):
    draw.text((30,y),label,font=title,fill=(245,235,213))
    for k,(root,c) in enumerate([(old,'ДО / 2.4.0'),(new,'ПОСЛЕ / 2.5.0')]):
        x=30+k*759
        draw.text((x,y+34),c,font=fine,fill=(185,204,192))
        pic=Image.open(root/(name+'.png')).convert('RGB').resize((736,414),Image.Resampling.LANCZOS)
        im.paste(pic,(x,y+63))
    draw.line((30,y+498,1525,y+498),fill=(59,74,67),width=1)
    b,a=before[name],after[name]
    if max(abs(x-y) for x,y in zip(b['side'],a['side']))>.01 or max(abs(x-y) for x,y in zip(b['aim'],a['aim']))>.001:
        raise ValueError(f'Unmatched view {name} {b} {a}')
    rows.append([name,label,b['calls'],a['calls'],b['primitives'],a['primitives'],b['eye'][1],a['eye'][1]])
for i,panel in enumerate(panels,1):
    im=Image.new('RGB',(1555,70+514*len(panel)),(11,21,17));dr=ImageDraw.Draw(im)
    dr.text((30,18),f'PORTAL MARKET / ЛЮМОРИЯ / {i}/3',font=logo,fill=(244,209,152))
    for j,(name,label) in enumerate(panel): draw_pair(dr,im,72+514*j,old,new,name,label)
    im.save(out/f'Люмория 2.5.0 — до и после {i}.jpg',quality=90,optimize=True)
extras=[('chime','Цветочный звон'),('atlas','Стеклянный сад: наблюдение за бабочкой'),('sunward','Свет сквозь кроны')]
parts=[(k,t) for k,t in extras if (new/(k+'.png')).is_file()]
if parts:
 im=Image.new('RGB',(1555,64+495*len(parts)),(11,21,17));dr=ImageDraw.Draw(im);dr.text((30,17),'ЛЮМОРИЯ 2.5.0 / ДЕТАЛИ',font=logo,fill=(244,209,152))
 for i,(tag,label) in enumerate(parts):
  y=64+495*i;dr.text((30,y),label,font=title,fill=(245,235,213))
  pic=Image.open(new/(tag+'.png')).convert('RGB').resize((810,456),Image.Resampling.LANCZOS);im.paste(pic,(30,y+31))
 im.crop((0,0,870,im.height)).save(out/'Люмория 2.5.0 — детали.jpg',quality=92,optimize=True)
(out/'compare.tsv').write_text('view\tlabel\tcalls_old\tcalls_new\ttris_old\ttris_new\teye_old\teye_new\n'+'\n'.join('\t'.join(map(str,row)) for row in rows)+'\n')
