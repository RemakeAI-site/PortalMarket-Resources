from pathlib import Path
import shutil
P=Path
base=P('baseline/PortalMarket/scripts');out=P('built/overlay/scripts');out.mkdir(parents=True,exist_ok=True)
for old in out.glob('*'):old.unlink()
owners={1:'store_architecture',2:'store_openings',3:'store_ceiling',4:'store_materials',5:'store_retail',6:'store_warehouse',7:'store_lab',8:'store_city',9:'store_lighting',10:'store_motion',11:'store_performance'}
included=[]
for id,name in owners.items():
 d=P(f'w{id:02}'); p=d/(name+'.gd')
 if not (d/'READY').exists() or not p.exists():continue
 for f in d.glob('store_*.*'):
  if f.suffix not in ('.gd','.gdshader','.tres','.tscn'):continue
  if (out/f.name).exists():raise RuntimeError('conflict: '+f.name)
  shutil.copyfile(f,out/f.name)
 included.append(id)
def call(id):
 return f'\t\tSTA{id}.apply(self, level, shop, int(g.settings.quality))\n'
def inject(s,needle,to):
 if s.count(needle)!=1:raise RuntimeError((needle,s.count(needle)))
 return s.replace(needle,to,1)
if included:
 s=(base/'main.gd').read_text()
 header=''.join(f'const STA{i} = preload("res://scripts/{owners[i]}.gd")\n' for i in included)
 s=inject(s,'const SHAPED_PERIMETER =',header+'\nconst SHAPED_PERIMETER =')
 pre=[i for i in included if i in (1,2,3,4,5,6,7,8)]
 post=[i for i in included if i in (9,10,11)]
 before='\tif id == 0 and is_instance_valid(level) and shop:\n'+''.join(call(i) for i in pre) if pre else ''
 after='\tif id == 0 and is_instance_valid(level) and shop:\n'+''.join(call(i) for i in post) if post else ''
 s=inject(s,'\tsuper.load_level()\n','\tsuper.load_level()\n'+before)
 line='\tif id == 0: GLOBAL_LIGHT.apply(self, id, int(g.settings.quality))\n'
 s=inject(s,line,line+after)
 if 9 in included:
  qline='\tif is_instance_valid(level) and s and int(s.world) == 0: GLOBAL_LIGHT.apply(self, 0, int(g.settings.quality))\n'
  s=inject(s,qline,qline+'\tif is_instance_valid(level) and s and int(s.world) == 0 and shop:\n\t\tSTA9.apply(self, level, shop, int(g.settings.quality))\n')
 (out/'main.gd').write_text(s)
if 8 in included:
 s=(base/'shop.gd').read_text()
 s=inject(s,'\tstreet(h)\n','\t# Exterior city replaced by store_city, drawn outside the existing bounds.\n')
 (out/'shop.gd').write_text(s)
print('Integrated owners',included)
