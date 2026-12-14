extends RefCounted

## Lumoria • The Copperleaf still. On the east face of the first mossy rise.
## Mesh positions, camera and the 7 fixed action anchors share LOCAL bench space.
## This module is a read-only view of the save. No local recipe / reward timer.
const SITE := Vector2(-4.15,-.45)
const NAMES := [&"Ledger",&"Mortar",&"Scales",&"Cauldron",&"Condenser",&"Stabilizer",&"Bottling"]
const PHASE := {"select":0,"prep":1,"dose":2,"stir":3,"heat":3,"refine":4,"stabilize":5,"pack":6,"ready":6,"failed":3}
const POS := [Vector3(-2.,1.02,.16),Vector3(-1.34,1.05,.14),Vector3(-.69,1.11,.1),Vector3(0,1.19,.13),Vector3(.69,1.24,.11),Vector3(1.34,1.18,.1),Vector3(2.,1.08,.14)]
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const OFF:=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const GOLD:=Color("edb556")
const HONEY:=Color("ffe1a1")
const BRASS:=Color("bb7137")
const COPPER:=Color("cc6942")
const DARK:=Color("482d2b")
const LEAF:=Color("5bbf83")
const IVORY:=Color("fff1ca")
const GLASS:=Color("9cecdf")
const JADE:=Color("187066")
const TEAL:=Color("0d3a3b")
const OAK:=Color("a36138")
const JADE_LIGHT:=Color("4c9a7e")
const BLUE:=Color("315977")
const HOT:=Color("ff9857")
const AQUA:=Color("75fbd3")
const ORCHID:=Color("cd78e4")
const SEAL:=Color("c24944")
const TOP:=.83

static func build(root:Node3D,at:Callable,q:int) -> Node3D:
 if not is_instance_valid(root) or not at.is_valid():return null
 var existing:=root.get_node_or_null("AlchemyLab") as Node3D
 if existing:return existing
 var lab:=Node3D.new()
 lab.name="AlchemyLab"
 lab.position=at.call(SITE.x,SITE.y)
 lab.rotation.y=PI*.5
 root.add_child(lab)
 for i in NAMES.size():
  var use:=Node3D.new()
  use.name=NAMES[i]
  use.position=POS[i]
  lab.add_child(use)
 var island:=StaticBody3D.new()
 island.name="Carcass"
 island.collision_layer=1
 island.collision_mask=0
 lab.add_child(island)
 # Only the volume of the carpentry is solid. Sightlines above the counter
 # reach the glass and instruments; there is no wall across the approach.
 for pair in [[Vector3(0,.15,-.025),Vector3(4.74,1.31,1.03)],[Vector3(0,1.495,-.404),Vector3(4.69,1.39,.14)]]:
  var shape:=BoxShape3D.new()
  shape.size=pair[1]
  var block:=CollisionShape3D.new()
  block.shape=shape
  block.position=pair[0]
  island.add_child(block)
 var artist=new()
 artist._install(lab,q)
 quality(null,lab,q)
 update(lab,{},q)
 return lab

static func _bench(parent:Node3D)->Node3D:
 if not is_instance_valid(parent):return null
 return parent if parent.name==&"AlchemyLab" else parent.get_node_or_null("AlchemyLab")

static func quality(_app,root:Node3D,q:int)->void:
 var lab:=_bench(root)
 if not lab:return
 q=clampi(q,0,2)
 lab.set_meta(&"gfx",q)
 for node in lab.get_children():
  if node is GeometryInstance3D:
   var structural:bool=node.name in [&"Joinery",&"Gallery",&"Pavilion",&"Lanterns",&"Alchemy"]
   node.visibility_range_end=[19.,25.,36.][q] if structural else [9.5,13.5,18.][q]
   node.visibility_range_end_margin=1.
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q>0 and node.name==&"Joinery" else OFF

## Center a real object in the aperture left open by the crafting overlay.
## Keep world verticals parallel: solve yaw then pitch, without camera roll.
static func camera_pose(lab:Node3D,s:Dictionary,cam:Camera3D)->Transform3D:
 var k:=int(PHASE.get(s.get("phase","select"),0))
 var target:Vector3=POS[k]
 var eye:Vector3=target+Vector3(-.16 if k>=4 else .18,.38,1.60)
 match k:
  0:
   target+=Vector3(.285,.084,-.06)
   eye=target+Vector3(.54,.65,2.38)
  1:eye=target+Vector3(.14,.46,1.30)
  2:eye=target+Vector3(.10,.24,1.50)
  3:
   target.y=1.23
   eye=target+Vector3(-.15,.85,1.68)
  4:
   target.y=1.327
   eye=target+Vector3(.05,.35,2.24)
  5:eye=target+Vector3(-.17,.23,1.58)
  6:
   target.y=1.101
   eye=target+Vector3(-.115,.29,1.46)
 var viewport:=Vector2(1280,720)
 if cam.is_inside_tree():viewport=cam.get_viewport().get_visible_rect().size
 var aspect:=clampf(viewport.x/maxf(1.,viewport.y),.4,4.)
 var half:=tan(deg_to_rad(cam.fov*.5))
 if cam.keep_aspect==Camera3D.KEEP_WIDTH:half/=aspect
 var ray:=Vector3(-.51*aspect*half,.29*half,-1.).normalized()
 var to_obj:=(target-eye).normalized()
 var pitch:=asin(clampf(to_obj.y/maxf(.01,Vector2(ray.y,ray.z).length()),-.98,.98))-atan2(ray.y,-ray.z)
 var tilt:=Basis(X,pitch)
 var inclined:=tilt*ray
 var yaw:=atan2(-to_obj.x,-to_obj.z)-atan2(-inclined.x,-inclined.z)
 return lab.global_transform*Transform3D(Basis(Y,yaw)*tilt,eye)

static func update(root:Node3D,s:Dictionary,q:int)->void:
 var lab:=_bench(root)
 if not lab:return
 if int(lab.get_meta(&"gfx",q))!=q:quality(null,lab,q)
 if not lab.has_meta(&"instruments"):return
 var motion=lab.get_meta(&"instruments")
 if motion:motion.sample(s,q)

# One shared writer for turned profiles, rifled rails and botanical reliefs.
# Packed vertex colors are artist sRGB. Faceted solids and smooth rings share
# one opaque surface per material instead of instantiating each screw.
class Ink:
 var p:=PackedVector3Array()
 var normal:=PackedVector3Array()
 var paint:=PackedColorArray()
 var ix:=PackedInt32Array()
 func point(a:Vector3,n:Vector3,c:Color)->void:
  p.append(a)
  normal.append(n)
  paint.append(c)
 func face(a:int,b:int,c:int,d:int)->void:
  ix.append(a);ix.append(c);ix.append(b)
  ix.append(a);ix.append(d);ix.append(c)
 func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:Color,fade:=1.)->void:
  var n:=(b-a).cross(c-a).normalized()
  if n.length_squared()<.2:n=(c-a).cross(d-a).normalized()
  var i:=p.size()
  var f:=Color(t.r*fade,t.g*fade,t.b*fade,t.a)
  point(a,n,t);point(b,n,t);point(c,n,f);point(d,n,f)
  face(i,i+1,i+2,i+3)
 func box(o:Vector3,d:Vector3,t:Color,b:=Basis.IDENTITY)->void:
  var x:=b.x*d.x*.5
  var y:=b.y*d.y*.5
  var z:=b.z*d.z*.5
  panel(o-x-y+z,o+x-y+z,o+x+y+z,o-x+y+z,t,.97)
  panel(o+x-y-z,o-x-y-z,o-x+y-z,o+x+y-z,t,.97)
  panel(o-x+y+z,o+x+y+z,o+x+y-z,o-x+y-z,t)
  panel(o-x-y-z,o+x-y-z,o+x-y+z,o-x-y+z,t.darkened(.13))
  panel(o+x-y+z,o+x-y-z,o+x+y-z,o+x+y+z,t,.94)
  panel(o-x-y-z,o-x-y+z,o-x+y+z,o-x+y-z,t,.94)
 func span(a:Vector3,b:Vector3,w:float,d:float,t:Color)->void:
  var line:=b-a
  var y:=line.normalized()
  var x:=(y.cross(Vector3.BACK if absf(y.z)<.88 else Vector3.RIGHT)).normalized()
  box((a+b)*.5,Vector3(w,line.length(),d),t,Basis(x,y,x.cross(y)))
 # Profile = alternating radius, rise. Revolve about local Y. Supports rims,
 # bowl returns, pointed tips and inward turned surfaces without nested shells.
 func lathe(o:Vector3,profile:Array,t:Color,steps:int=12,axis:=Vector3.UP)->void:
  var up:=axis.normalized()
  var right:=(up.cross(Vector3.BACK if absf(up.z)<.97 else Vector3.DOWN)).normalized()
  var face_axis:=right.cross(up)
  var rings:=profile.size()>>1
  var start:=p.size()
  var radial:=PackedVector3Array()
  for j in steps:
   var a:=TAU*float(j)/steps
   radial.append(right*cos(a)+face_axis*sin(a))
  for r in rings:
   var k:=2*r
   var lo:=maxi(0,k-2)
   var hi:=mini(k+2,profile.size()-2)
   var side:=float(profile[hi+1])-float(profile[lo+1])
   var lift:=float(profile[lo])-float(profile[hi])
   var center:=o+up*float(profile[k+1])
   var radius:=float(profile[k])
   for j in steps:
    var v:=radial[j]
    point(center+v*radius,(v*side+up*lift).normalized(),t)
    if r>0:
     var a:=start+(r-1)*steps+j
     var b:=start+(r-1)*steps+(j+1)%steps
     face(a,a+steps,b+steps,b)
 func disk(o:Vector3,r:float,h:float,t:Color,steps:=12,axis:=Vector3.UP)->void:
  lathe(o,[r,-h*.5,r,h*.5],t,steps,axis)
  var start:=p.size()-steps
  for k in 2:
   var s:=p.size()
   var up:=axis.normalized()*(1. if k else -1.)
   point(o+up*h*.5,up,t)
   for j in steps:
    point(p[start+(k-1)*steps+j],up,t)
    ix.append(s)
    ix.append(s+1+(j if k else (j+1)%steps))
    ix.append(s+1+((j+1)%steps if k else j))
 func bead(o:Vector3,r:float,t:Color,steps:=8,stretch:=1.)->void:
  lathe(o,[0.,-r*stretch,r*.78,-r*.62*stretch,r,0.,r*.78,r*.62*stretch,0.,r*stretch],t,steps)
 func pipe(path:Array,r:float,t:Color,steps:int=6,loop:=false)->void:
  var m:=path.size()
  var start:=p.size()
  var n:=Vector3.ZERO
  for i in m:
   var o:Vector3=path[i]
   var prev:Vector3=path[posmod(i-1,m)] if loop else path[maxi(0,i-1)]
   var after:Vector3=path[(i+1)%m] if loop else path[mini(i+1,m-1)]
   var up:=((o-prev).normalized()+(after-o).normalized()).normalized()
   if i==0:n=Vector3.BACK if absf(up.z)<.9 else Vector3.RIGHT
   var side:=up.cross(n).normalized()
   if side.length_squared()<.2:side=up.cross(Vector3.UP if absf(up.y)<.8 else Vector3.RIGHT).normalized()
   n=side.cross(up)
   for j in steps:
    var a:=TAU*float(j)/steps
    var u:=side*cos(a)+n*sin(a)
    point(o+u*r,u,t)
    if i>0 or loop:
     var a1:=start+posmod(i-1,m)*steps+j
     var a2:=start+posmod(i-1,m)*steps+(j+1)%steps
     face(a1,start+i*steps+j,start+i*steps+(j+1)%steps,a2)
 func hoop(o:Vector3,rx:float,ry:float,r:float,t:Color,b:=Basis.IDENTITY,m:=16,steps:=5)->void:
  var path:=[]
  for j in m:
   var a:=TAU*float(j)/m
   path.append(o+b.x*cos(a)*rx+b.y*sin(a)*ry)
  pipe(path,r,t,steps,true)
 func gem(o:Vector3,sz:Vector3,t:Color,b:=Basis.IDENTITY)->void:
  var x:=b.x*sz.x
  var y:=b.y*sz.y
  var z:=b.z*sz.z
  for i in 4:
   var u:Vector3=[x,z,-x,-z][i]
   var v:Vector3=[z,-x,-z,x][i]
   var shade:=t.darkened(.09*(i%2))
   panel(o+u,o+u*.44+y*.73,o+v*.44+y*.73,o+v,shade,1.18)
   panel(o+u*.44+y*.73,o+y,o+y,o+v*.44+y*.73,shade,1.12)
   panel(o+u,o+v,o-y,o-y,shade,.63)
 func mesh()->ArrayMesh:
  var a:=[]
  a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=p
  a[Mesh.ARRAY_NORMAL]=normal
  a[Mesh.ARRAY_COLOR]=paint
  a[Mesh.ARRAY_INDEX]=ix
  var surface:=ArrayMesh.new()
  surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  return surface

# The only dynamic controller is sampled by the host's capped 20 Hz visual tick.
# Dropping a level releases the per-batch materials together with its geometry.
class Instruments:
 var lab:Node3D
 var pestle:Node3D
 var balance:Node3D
 var paddle:Node3D
 var whirl:Node3D
 var liquid:Node3D
 var fire:Node3D
 var valve:Node3D
 var gauge:Node3D
 var drops:Node3D
 var steam:Node3D
 var axis:Node3D
 var orbit:Node3D
 var stone:Node3D
 var level:Node3D
 var vial:Node3D
 var cap:Node3D
 var jet:Node3D
 var brew:StandardMaterial3D
 var core:StandardMaterial3D
 var flame:StandardMaterial3D
 var fog:StandardMaterial3D
 var last:=0
 var t:=0.
 var stroke:=0.
 var tilt:=0.
 var grind:=0.
 var marked:=-1
 var shape:=-1
 var bottles:=[]
 var fills:=[]
 func sample(s:Dictionary,q:int)->void:
  var now:=Time.get_ticks_msec()
  var dt:=clampf((now-last)*.001,0.,.11)
  last=now
  var phase:=str(s.get("phase","select"))
  var fresh:=phase=="select"
  if fresh and marked==0:
   if q>0:
    stone.rotation.y=now*.00063
    stone.position.y=1.20+.014*sin(now*.0018)
   return
  var stage:=int(PHASE.get(phase,0))
  var changed:=marked!=stage
  marked=stage
  var progress:=clampf(float(s.get("progress",0.)),0.,1.)
  var active:=not phase in ["select","failed","ready"]
  var temp:=clampf(float(s.get("temperature",20.))*.01,0.,1.)
  var power:=clampf(float(s.get("power",0.))*.01,0.,1.)
  var pressure:=clampf(float(s.get("pressure",0.))*.01,0.,1.)
  var flow:=float(s.get("flow",0.))*.01
  var stirring:=phase=="stir"
  var turn:=float(s.get("turn",1.))*float(s.get("intensity",0.)) if stirring else 0.
  var flame_on:bool=phase=="heat" or (phase=="refine" and s.get("refine","none")=="distill")
  var heat:=float(s.get("heat",0.))*.01 if flame_on else 0.
  var filling:=phase=="pack" and bool(s.get("pour",false))
  var color:=Color.from_string(str(s.get("color","")),Color("67edc3")) if not fresh else Color("58bdb3")
  if phase=="failed" or str(s.get("reaction","")) in ["burnt","failed"]:color=Color("763a35")
  elif str(s.get("reaction","")) in ["unstable","surge"]:color=color.lerp(Color("ff743d"),.37)
  # Tie the condenser and mixing paddle to simulated time. When the
  # host suspends a batch, neither can secretly continue through a menu.
  if active:
   var prior:=t
   t=float(s.get("seconds",t+dt)) if stage>=3 else t+dt
   if stage>=3:dt=clampf(t-prior,0.,.11)
  if phase=="prep":
   if changed or not is_equal_approx(progress,grind):
    stroke=1.
    grind=progress
   stroke=maxf(stroke-dt*.84,0.)
  else:stroke=0.
  pestle.rotation.z=.38+stroke*.28*sin(t*16.)
  pestle.position.y=.95+stroke*(.048-.045*cos(t*16.))
  var lean:=.16-progress*.32 if phase=="dose" else 0.
  balance.rotation.z=lerpf(balance.rotation.z,lean,minf(1.,dt*10.))
  tilt+=dt*turn*6.2
  paddle.visible=stirring
  paddle.rotation.y=tilt
  whirl.visible=stage==3 or stage==4
  whirl.rotation.y=tilt+(.5*t if not stirring else 0.)
  var fill:=.05
  if phase=="dose":fill=progress*.8
  if stage>=3:fill=1.
  if phase=="pack":fill=1.-progress*.91
  if phase=="ready":fill=.05
  liquid.position.y=1.179+fill*.188
  liquid.scale=Vector3.ONE*(.895+.105*fill)
  whirl.position.y=liquid.position.y+.003
  brew.albedo_color=color
  brew.emission=color
  brew.emission_energy_multiplier=.23+.32*temp if active else .15
  fire.visible=heat>.008
  fire.scale.y=maxf(.03,(.23+.72*heat)*(.94+.09*cos(t*18.)))
  flame.albedo_color=Color("ff6930").lerp(Color("ffd568"),heat)
  flame.emission=flame.albedo_color
  steam.visible=temp>.34 and stage in [3,4] and phase!="failed"
  if steam.visible:
   var u:=fposmod(t*1.04+.18,1.)
   fog.albedo_color=Color(.81,.98,.95,(.07+.24*temp)*sin(u*PI))
   steam.position=Vector3(.04*sin(5.*t),1.4+.39*u,.04)
   steam.scale=Vector3(1.+u,.46+u,1.+u)
  gauge.rotation.z=1.89-3.78*pressure
  valve.rotation.z=-TAU*(flow if s.get("refine","")=="filter" else float(s.get("cooling",0.))*.01)
  var flowing:bool=s.get("refine","")=="filter" and flow>0.
  var distilling:bool=s.get("refine","")=="distill" and int(s.get("fraction",0))>0 and int(s.get("cooling",0))>0
  drops.visible=phase=="refine" and progress<1. and (flowing or distilling)
  drops.position.y=1.34-fposmod(t*(.7+flow*2.7),1.)*.22
  var field:=float(s.get("field",0.))*.01
  axis.rotation=Vector3(.22,.38+field*1.2,.15)
  orbit.rotation=Vector3(.12,.2,-.77)
  if phase=="stabilize" and bool(s.get("hold",false)):
   axis.rotation.y+=t*power*1.14
   orbit.rotation.x=.25+t*(.4+power*1.95)
  stone.position.y=1.2+(.044*sin(t*3.) if phase=="stabilize" else 0.)
  core.albedo_color=Color("8effda").lerp(color,.49 if stage>=3 else .05)
  core.emission=core.albedo_color
  core.emission_energy_multiplier=.31+(.52*power if phase=="stabilize" else .13)
  var next:=maxi(0,["flask","vial","ampoule"].find(str(s.get("vessel","flask"))))
  if next!=shape:
   shape=next
   vial.mesh=bottles[next]
   level.mesh=fills[next]
   cap.scale=Vector3.ONE*[1.,.79,.65][next]
  cap.visible=phase=="ready"
  level.visible=phase=="ready" or (phase=="pack" and progress>.002)
  var amount:=maxf(.002,1. if phase=="ready" else progress)
  var throat:=lerpf(.72,.955,smoothstep(.02,.39,amount)) if shape!=1 else .955
  level.scale=Vector3(throat,amount,throat)
  jet.visible=filling and progress<1.

var wood:=Ink.new()
var metal:=Ink.new()
var stonework:=Ink.new()
var leaves:=Ink.new()
var pupils:=Ink.new()
var glass:=Ink.new()
var vessel:=Ink.new()
var stone:Material
var passives:Material
var brass:Material
var foliage:Material
var honey:StandardMaterial3D
var clear:StandardMaterial3D
var lab:Node3D
var motor:=Instruments.new()
var tier:=1
var segments:=14
var flat:=Basis(Vector3.RIGHT,PI*.5)

func _finish(a:Ink,id:String,mat:Material,where:=Vector3.ZERO)->MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.name=id
 node.mesh=a.mesh()
 node.material_override=mat
 node.position=where
 node.cast_shadow=OFF
 lab.add_child(node)
 return node
func _coat(light:=false,paint:=true)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=paint
 m.vertex_color_is_srgb=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.roughness=.26
 m.metallic_specular=.49
 if light:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 return m
func _luminous()->StandardMaterial3D:
 var m:=_coat()
 m.emission_enabled=true
 m.emission_energy_multiplier=.28
 return m
func _install(parent:Node3D,q:int)->void:
 _inks(parent,q)
 if not _cached():_forge()
 _title(Vector3(0,2.251,.539),"А Л Х И М И Я",.00292)
 parent.set_meta(&"instruments",motor)

# This world-only MeshLibrary is a compressed, material-free bake of _forge.
# The editor fallback and actual authoring code remain in the same file. A
# missing cache never takes down the seven actions or the rest of the world.
const PARTS:={"GrindingPestle":"pestle","DoseBalance":"balance","Infusion":"liquid","Vortex":"whirl","Whisk":"paddle","HeatCrown":"fire","Vapour":"steam","PressureNeedle":"gauge","CoolingValve":"valve","Condensate":"drops","FieldAxis":"axis","FieldOrbit":"orbit","LivingQuartz":"stone","BottleGlass":"vial","PourLevel":"level","Stopper":"cap","Pouring":"jet"}
func _cached()->bool:
 var path:String=get_script().resource_path.get_base_dir().path_join("alc_art_shapes.res")
 if not ResourceLoader.exists(path):return false
 var library:=load(path) as MeshLibrary
 if not library or library.get_item_list().size()!=28:return false
 var finishes:=[passives,brass,foliage,honey,clear,motor.core,motor.brew,motor.flame,motor.fog,stone]
 for item in library.get_item_list():
  var name:=library.get_item_name(item)
  var mesh:=library.get_item_mesh(item)
  if name=="bottles":
   motor.bottles.append(mesh)
   continue
  if name=="fills":
   motor.fills.append(mesh)
   continue
  var key:=name.get_slice(":",0)
  var node:=MeshInstance3D.new()
  node.name=key
  node.mesh=mesh
  node.material_override=finishes[int(name.get_slice(":",1))]
  node.transform=library.get_item_mesh_transform(item)
  node.cast_shadow=OFF
  lab.add_child(node)
  if PARTS.has(key):motor.set(PARTS[key],node)
  if key=="BottleGlass":motor.bottles.append(mesh)
  if key=="PourLevel":motor.fills.append(mesh)
 return true

func _inks(parent:Node3D,q:int)->void:
 tier=clampi(q,0,2)
 segments=[12,16,20][tier]
 lab=parent
 motor.lab=parent
 var surf:GDScript=load("res://scripts/lum_surface.gd")
 stone=surf.stone()
 passives=surf.wood()
 brass=surf.metal()
 foliage=surf.leaf()
 honey=_coat(true)
 clear=_coat()
 clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 clear.cull_mode=BaseMaterial3D.CULL_BACK
 clear.albedo_color=Color(.91,1.,1.,.32)
 clear.roughness=.11
 clear.metallic_specular=1.
 clear.rim_enabled=true
 clear.rim=.86
 clear.rim_tint=.25
 motor.core=_luminous()
 motor.brew=_luminous()
 motor.flame=_luminous()
 motor.fog=_coat(true)
 motor.fog.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA

func _forge()->void:
 _furniture()
 _atlas()
 _grindstone()
 _balance()
 _cauldron()
 _distillery()
 _armillary()
 _decanter()
 _awning()
 _finish(wood,"Joinery",passives)
 _finish(metal,"Pavilion",brass)
 _finish(stonework,"Gallery",stone)
 _finish(leaves,"Garden",foliage)
 _finish(pupils,"Lanterns",honey)
 _finish(glass,"Retorts",clear)

func _title(where:Vector3,txt:String,scale_px:float)->void:
 var label:=Label3D.new()
 label.name="Alchemy"
 label.text=txt
 label.position=where
 label.font_size=62
 label.pixel_size=scale_px
 label.outline_size=4
 label.modulate=Color("fff0ba")
 label.outline_modulate=Color("342b20")
 label.double_sided=false
 lab.add_child(label)

func _furniture()->void:
 # Wedged foundation stones run below the underlying rise at both ends.
 for i in 11:
  var x:=(i-5)*.424
  stonework.box(Vector3(x,-.183,0),Vector3(.419,.552,.921),[Color("8d9581"),Color("737b65"),Color("9b9f82")][i%3])
 wood.box(Vector3(0,.388,0),Vector3(4.62,.62,.91),DARK)
 wood.box(Vector3(0,.139,.014),Vector3(4.75,.111,.98),OAK)
 metal.box(Vector3(0,.177,.019),Vector3(4.76,.026,.985),BRASS)
 for i in 7:
  var x:=(i-3)*.65
  wood.box(Vector3(x,.437,.472),Vector3(.605,.452,.074),Color("523322"))
  wood.box(Vector3(x,.437,.52),Vector3(.553,.394,.033),JADE.darkened(.22))
  wood.box(Vector3(x,.437,.54),Vector3(.505,.352,.023),TEAL)
  for side:float in [-1.,1.]:
   metal.box(Vector3(x+side*.236,.438,.554),Vector3(.019,.311,.013),BRASS)
   metal.box(Vector3(x,.438+.153*side,.554),Vector3(.479,.013,.013),BRASS)
  metal.box(Vector3(x,.46,.566),Vector3(.108,.108,.021),GOLD,Basis(Z,PI*.25))
  metal.disk(Vector3(x,.46,.589),.035,.051,BRASS,8,Z)
  metal.hoop(Vector3(x,.4,.61),.065,.063,.01,GOLD,Basis.IDENTITY,10,4)
 for side:float in [-1.,1.]:
  for z in [-.39,.405]:
   var p:=Vector3(2.289*side,0,z)
   wood.box(p+Y*.428,Vector3(.152,.575,.168),OAK)
   for y in [.2,.615]:metal.box(p+Y*y,Vector3(.176,.081,.19),BRASS)
  wood.box(Vector3(2.303*side,.449,0),Vector3(.076,.384,.587),TEAL)
  metal.box(Vector3(2.344*side,.449,0),Vector3(.018,.19,.19),GOLD,Basis(X,.785))
  metal.gem(Vector3(2.356*side,.449,0),Vector3(.035,.117,.086),JADE_LIGHT)
 wood.box(Vector3(0,.705,0),Vector3(4.77,.091,1.019),DARK)
 for i in 5:wood.box(Vector3(0,.787,(i-2)*.214),Vector3(4.86,.086,.211),OAK.lightened(.03*(i%3)))
 metal.box(Vector3(0,.756,.539),Vector3(4.862,.035,.021),GOLD)
 metal.box(Vector3(0,.699,.516),Vector3(4.79,.015,.022),BRASS)
 # Continuous work felt and inlaid outlines for the seven genuine tools.
 wood.box(Vector3(0,.834,.11),Vector3(4.55,.007,.708),TEAL)
 for i in 7:
  var p:Vector3=POS[i]
  var x:=p.x
  metal.box(Vector3(x,.84,.456),Vector3(.56,.007,.015),GOLD)
  metal.gem(Vector3(x,.842,.455),Vector3(.041,.009,.031),HONEY)
  metal.box(Vector3(x,.782,.54),Vector3(.238,.062,.015),DARK)
  for j in i+1:
   metal.box(Vector3(x+.023*(j-i*.5),.786,.553),Vector3(.01,.033,.011),HONEY,Basis(Z,-.2))
 for i in 15:
  var x:=(i-7)*.309
  wood.box(Vector3(x,1.43,-.481),Vector3(.304,1.33,.1),[Color("374139"),Color("2b3b37"),Color("3f4437")][(i*5)%3])
 for side:float in [-1.,1.]:
  var x:=2.316*side
  wood.box(Vector3(x,1.654,-.389),Vector3(.141,1.856,.19),OAK)
  wood.box(Vector3(x,1.56,-.256),Vector3(.075,1.47,.07),DARK)
  for y in [.95,1.96,2.38]:
   metal.box(Vector3(x,y,-.379),Vector3(.164,.084,.236),GOLD)
  wood.span(Vector3(x,1.775,-.342),Vector3(x,2.35,.405),.085,.087,OAK)
  wood.span(Vector3(x,1.96,-.41),Vector3(x-side*.77,2.384,-.41),.124,.105,OAK)
  # A pair of narrow shelving wings frame a clear central boiler niche.
  for y in [1.474,1.91]:
   wood.box(Vector3(x*.665,y,-.302),Vector3(1.462,.063,.292),OAK)
   metal.box(Vector3(x*.665,y-.02,-.147),Vector3(1.485,.023,.024),GOLD)
  for z in [-.39,-.27]:
   metal.box(Vector3(.859*side,1.655,z),Vector3(.051,.493,.05),BRASS)
  for i in 8:
   var j:=i%4
   var h:=.18+.082*absf(sin(i*3.53+side))
   var p:=Vector3(side*(1.015+j*.331),1.511+.437*(i>>2),-.295)
   if i in [3,4,6]:
    _crop(p,.79+.13*(j%2),i)
   else:
    _jar(p,.076+.013*absf(cos(i*1.8)),h,[ORCHID,HONEY,AQUA,LEAF,COPPER,Color("ff8895")][posmod(i+int(side),6)])
 metal.box(Vector3(0,1.976,-.404),Vector3(4.55,.051,.035),BRASS)
 wood.box(Vector3(0,2.225,-.461),Vector3(4.58,.346,.131),TEAL)
 wood.box(Vector3(0,2.426,-.412),Vector3(4.79,.12,.19),OAK)
 for i in 8:
  wood.box(Vector3((i-3.5)*.621,1.42,-.557),Vector3(.069,1.195,.078),OAK)
 wood.box(Vector3(0,1.963,-.569),Vector3(4.723,.102,.107),OAK)

func _jar(p:Vector3,r:float,h:float,t:Color)->void:
 var neck:=r*.53
 glass.lathe(p,[r*.78,0.,r,.022,r,h*.61,neck,h*.77,neck,h],GLASS,9)
 metal.lathe(p,[r*.86,.011,r*.903,h*.45,r*.801,h*.489,0.,h*.49],t,9)
 metal.disk(p+Y*.012,r*.99,.019,BRASS,8)
 metal.disk(p+Y*h*.884,neck*1.26,h*.08,GOLD,9)
 wood.disk(p+Y*h*.98,neck*.87,h*.147,Color("bc8747"),8)
 pupils.span(p+Vector3(-r*.53,h*.24,r*.849),p+Vector3(-r*.53,h*.56,r*.849),.009,.008,Color("b8edcf"))
func _leaf(p:Vector3,v:Vector3,w:float,t:Color,lobes:=0)->void:
 var side:=v.normalized().cross(Y)
 if side.length()<.05:side=X
 side=side.normalized()
 var m:=p+v*.45+Y*w*.914
 var n:=m+Y*w*.45
 var end:=p+v
 leaves.panel(p,m-side*w,end,n,t,.79)
 leaves.panel(p,n,end,m+side*w,t,.95)
 if lobes>0:
  for i in [-1.,1.]:
   leaves.panel(p+v*.36,n,n+v*.165+side*w*1.4*i,n+side*w*i,t,.74)
func _crop(p:Vector3,s:float,k:int)->void:
 metal.lathe(p,[.071*s,0.,.095*s,.121*s,.1*s,.142*s,0.,.142*s],Color("b85739") if k%2 else JADE,9)
 metal.disk(p+Y*.128*s,.104*s,.023*s,GOLD,9)
 var stalk:=p+Y*.142*s
 for i in 7:
  var theta:=i*2.39+k*1.42
  var v:=Vector3(cos(theta)*.156,.04+sin(i*4.344)*.072,sin(theta)*.122)
  _leaf(stalk,v*s,.037*s,[LEAF,Color("87bd59"),Color("94c956"),JADE_LIGHT][i%4])
 for j in 3:
  var end:=stalk+Vector3(.051*(j-1),.124+.044*sin(j*4.+k),.053*cos(j+k))*s
  leaves.span(stalk,end,.007,.008,LEAF)
  pupils.gem(end,Vector3(.024,.043,.023)*s,[HOT,ORCHID,HONEY][(j+k)%3])

func _atlas()->void:
 var center:=Vector3(-2.,1.005,.117)
 var view:=Basis(X,.61)
 for side:float in [-1.,1.]:
  var book:=view*Basis(Z,.078*side)
  var o:=center+book.x*(.134*side)
  var board:=book.y*.027
  wood.box(o-board,Vector3(.279,.024,.425),SEAL,book)
  wood.box(o,Vector3(.257,.035,.402),Color("e5c688"),book)
  leaves.box(o+book.y*.02,Vector3(.256,.004,.39),IVORY,book)
  for j in 3:
   var y:=.203-.007*j
   metal.box(o+book.z*y+book.y*(.013-.011*j),Vector3(.253,.002,.003),BRASS,book)
  var paper:=o+board
  for i in 10:
   if side<0. and i<6:continue
   var h:=.13+.036*cos(i*2.7)
   wood.box(paper+book.z*(i*.032-.157),Vector3(h,.003,.008 if i else .013),DARK if i else SEAL,book)
  if side<0.:
   var p:=paper-book.z*.074
   metal.hoop(p,.064,.08,.006,BRASS,book*flat,14,4)
   leaves.gem(p,Vector3(.029,.006,.062),JADE,book)
  wood.box(center+Vector3(.125*side,-.11,-.048),Vector3(.046,.124,.136),OAK)
 metal.pipe([center+view.z*.206,center-view.z*.211],.014,GOLD,7)
 leaves.box(center+view*Vector3(.059,.034,.16),Vector3(.027,.005,.186),SEAL,view)
 var quill:=Vector3(-1.78,.845,-.111)
 metal.lathe(quill,[.051,0.,.053,.052,.025,.069,.031,.087],BLUE,10)
 metal.disk(quill+Y*.085,.034,.015,GOLD,8)
 var tip:=quill+Vector3(.099,.39,-.026)
 metal.pipe([quill+Y*.043,tip],.006,HONEY,4)
 leaves.gem(tip-Y*.083,Vector3(.041,.125,.021),AQUA,Basis(Z,-.31))

func _grindstone()->void:
 var p:=Vector3(-1.34,.842,.128)
 stonework.lathe(p,[.122,0.,.145,.021,.108,.053,.136,.075,.198,.157,.209,.211,.174,.213,.141,.129,.100,.083,0.,.076],Color("c2d6c6"),segments)
 metal.disk(p+Y*.037,.134,.021,BRASS,segments)
 metal.hoop(p+Y*.202,.204,.204,.013,GOLD,flat,segments,5)
 metal.hoop(p+Y*.121,.175,.175,.009,JADE,flat,segments,4)
 for i in 8:
  var a:=2.399*i
  var b:=Vector3(.087*sin(a),.128+.011*cos(2.1*i),.087*cos(a))
  _leaf(p+b,Vector3(.061*sin(a+.32),.041,.071*cos(a+.32)),.029,[JADE_LIGHT,LEAF,Color("bdd858")][i%3])
  pupils.gem(p+b,Vector3(.015,.018,.02),[ORCHID,HONEY,HOT][i%3])
 var shaft:=Ink.new()
 shaft.lathe(Vector3.ZERO,[.012,-.035,.051,-.01,.058,.048,.036,.113,.029,.245,.042,.328,.04,.353,0.,.357],Color("c4d2b4"),11)
 shaft.disk(Y*.25,.042,.045,BRASS,10)
 shaft.disk(Y*.316,.045,.02,GOLD,10)
 motor.pestle=_finish(shaft,"GrindingPestle",brass,p+Y*.108)
 # The small hand press and herbal steeping spoon share this preparation pad.
 var tray:=p+Vector3(-.109,.006,.224)
 wood.box(tray,Vector3(.243,.014,.086),Color("97683d"))
 for i in 3:leaves.bead(tray+Vector3(.063*(i-1),.027,0),.024,[SEAL,HOT,Color("ab5ba7")][i],6)
 metal.pipe([p+Vector3(.178,.019,.188),p+Vector3(.274,.02,.231)],.009,GOLD,5)
 metal.disk(p+Vector3(.175,.021,.184),.041,.011,GOLD,9)

func _balance()->void:
 var p:=Vector3(-.69,.844,.091)
 metal.lathe(p,[.149,0.,.157,.041,.087,.058,.042,.111,.023,.163,.022,.479,.045,.526,.014,.553],BRASS,segments)
 metal.disk(p+Y*.054,.125,.016,GOLD,segments)
 metal.gem(p+Y*.585,Vector3(.047,.075,.033),AQUA)
 var fulcrum:=p+Y*.464+Z*.047
 var bar:=Ink.new()
 for side:float in [-1.,1.]:
  var hook:=Vector3(.196*side,-.027,0.)
  bar.pipe([Vector3.ZERO,Vector3(.083*side,.019,0.),hook],.016,GOLD,7)
  bar.pipe([Vector3(0,-.045,0),Vector3(.151*side,-.042,0),hook],.008,BRASS,5)
  var bottom:=hook-Y*.189
  for j in 3:
   var a:=j*TAU/3.
   bar.pipe([hook,bottom+Vector3(cos(a)*.1,0.,sin(a)*.1)],.004,HONEY,4)
  bar.lathe(bottom,[.0,-.045,.065,-.028,.105,-.003,.104,.009],GOLD,12)
  bar.disk(bottom,.101,.008,BRASS,12)
  if side>0.:
   bar.disk(bottom+Y*.032,.035,.056,GOLD,7)
   bar.disk(bottom+Y*.066,.017,.024,BRASS,7)
  else:
   for j in 3:bar.gem(bottom+Vector3(.037*(j-1),.026,0.),Vector3(.027,.038,.019),[ORCHID,LEAF,AQUA][j],Basis(Z,.3*j))
 bar.disk(Z*.018,.049,.043,GOLD,10,Z)
 bar.gem(Z*.054,Vector3(.032,.036,.017),JADE_LIGHT)
 motor.balance=_finish(bar,"DoseBalance",brass,fulcrum)

func _cauldron()->void:
 var base:=Vector3(0,.841,.088)
 metal.lathe(base,[.275,0.,.296,.014,.296,.057,.257,.081,.224,.103,0.,.103],TEAL,segments)
 metal.disk(base+Y*.056,.298,.021,BRASS,segments)
 metal.disk(base+Y*.088,.244,.017,GOLD,segments)
 metal.disk(base+Y*.107,.201,.018,DARK,segments)
 for i in 5:
  var a:=i*TAU/5.
  var d:=Vector3(cos(a),0,sin(a))
  metal.span(base+d*.235+Y*.036,base+d*.204+Y*.235,.047,.048,BRASS)
  metal.gem(base+d*.295+Y*.029,Vector3(.016,.029,.018),HOT)
 var pan:=Vector3(0,1.04,.088)
 metal.lathe(pan,[0.,0.,.135,.011,.227,.072,.296,.163,.309,.225,.277,.309,.275,.34,.251,.344,.239,.251,.21,.117,0.,.081],COPPER,segments+6)
 metal.hoop(pan+Y*.094,.252,.252,.016,BRASS,flat,segments+4,5)
 metal.hoop(pan+Y*.345,.273,.273,.022,GOLD,flat,segments+4,6)
 metal.hoop(pan+Y*.276,.294,.294,.008,HONEY,flat,segments+4,4)
 for side:float in [-1.,1.]:
  var hoop:=pan+X*.293*side+Y*.235
  metal.hoop(hoop,.081,.064,.02,GOLD,Basis(X,.74),11,5)
  metal.disk(hoop,.036,.045,BRASS,8,X)
 for i in 14:
  var a:=i*TAU/14.
  metal.gem(pan+Vector3(sin(a)*.303,.195,cos(a)*.303),Vector3(.021,.051,.011),JADE if i%2 else GOLD,Basis(Y,a))
 var liquid:=Ink.new()
 liquid.lathe(Vector3.ZERO,[.245,-.027,.255,-.004,.243,.002,.15,.003,0.,0.],Color.WHITE,segments+4)
 motor.liquid=_finish(liquid,"Infusion",motor.brew,Vector3(0,1.2,.088))
 var pattern:=Ink.new()
 for j in 3:
  var path:=[]
  for i in 13:
   var a:=j*TAU/3.+i*.223
   var r:=.056+i*.013
   path.append(Vector3(cos(a)*r,.007,sin(a)*r))
  pattern.pipe(path,.003,Color("e0f9cb"),4)
  for i in 4:
   var p:Vector3=path[(3+2*i+j)%13]
   pattern.bead(p,.008+.005*(i%3),HONEY if j==2 else AQUA,5,.73)
 motor.whirl=_finish(pattern,"Vortex",honey,Vector3(0,1.37,.088))
 var wood_paddle:=Ink.new()
 wood_paddle.pipe([Vector3(.09,-.071,0),Vector3(.16,.29,0)],.017,OAK,8)
 wood_paddle.bead(Vector3(.16,.288,0),.029,GOLD,8,1.2)
 motor.paddle=_finish(wood_paddle,"Whisk",passives,Vector3(0,1.37,.088))
 var burner:=Ink.new()
 for i in 12:
  var a:=i*TAU/12.
  burner.gem(Vector3(.143*sin(a),.047,.143*cos(a)),Vector3(.039,.093+.029*sin(i*1.41),.039),Color.WHITE,Basis(Z,.16*sin(a)))
 motor.fire=_finish(burner,"HeatCrown",motor.flame,Vector3(0,.937,.088))
 var fog:=Ink.new()
 for i in 5:
  var a:=i*TAU/5.
  var o:=Vector3(.084*cos(a),.065*sin(a*2.),.064*sin(a))
  fog.pipe([o,o+Vector3(.021,.094,-.016),o+Vector3(-.017,.17,.011),o+Vector3(.009,.249,.022)],.007,Color.WHITE,4)
 motor.steam=_finish(fog,"Vapour",motor.fog,Vector3(0,1.4,.08))
 # Divided brass and enamel heat shield behind the copper bowl.
 var emblem:=Vector3(0,1.469,-.39)
 metal.disk(emblem,.458,.045,BRASS,segments+8,Z)
 metal.disk(emblem+Z*.025,.419,.038,TEAL,segments+8,Z)
 for r in [.371,.282,.127]:
  metal.hoop(emblem+Z*.05,r,r,.008,GOLD,Basis.IDENTITY,segments+8,4)
 for i in 16:
  var a:=i*PI/8.
  var p:=emblem+Vector3(.324*sin(a),.324*cos(a),.05)
  metal.gem(p,Vector3(.017,.041,.021),GOLD if i%2 else JADE_LIGHT,Basis(Z,-a))
 for i in 2:
  var pts:=[]
  for j in 3:
   var a:=(i+2*j)*PI/3.
   pts.append(emblem+Vector3(.26*sin(a),.26*cos(a),.055))
  metal.pipe(pts,.007,HONEY,4,true)
 pupils.gem(emblem+Z*.066,Vector3(.044,.075,.019),AQUA)

func _distillery()->void:
 # Evaporator > gooseneck > water jacket with continuous copper helix >
 # condensate receiver > pressurised line. The pressure face has a real hand.
 var p:=Vector3(.699,.844,.102)
 metal.disk(p+Y*.018,.202,.036,JADE,segments)
 metal.disk(p+Y*.048,.177,.024,GOLD,segments)
 metal.pipe([Vector3(.201,1.352,-.034),Vector3(.281,1.633,-.104),Vector3(.315,1.71,-.089),Vector3(.368,1.749,-.058),Vector3(.438,1.771,.014),Vector3(.557,1.78,.075),Vector3(.628,1.758,.102),Vector3(.699,1.681,.102)],.024,COPPER,9)
 for side:float in [-1.,1.]:
  var a:=p+X*side*.155-Z*.063
  metal.pipe([a,a+Y*.779,a+Y*.811-X*.022*side,p+Y*.811-Z*.063],.014,GOLD,6)
  metal.disk(a+Y*.069,.026,.097,BRASS,8)
 glass.lathe(p,[.09,.064,.125,.11,.115,.182,.056,.243,.054,.276],GLASS,segments)
 metal.hoop(p+Y*.257,.057,.057,.01,GOLD,flat,12,4)
 vessel.lathe(p,[.098,.089,.111,.134,0.,.134],Color.WHITE,12)
 glass.lathe(p,[.027,.503,.133,.547,.13,.766,.101,.81,.062,.828],GLASS,segments)
 var helix:=[]
 for i in 41:
  var a:=i*.59
  helix.append(p+Vector3(.102*cos(a),.544+i*.0063,.102*sin(a)))
 metal.pipe(helix,.012,COPPER,6)
 metal.pipe([p+Vector3(.102,.544,0.),p+Y*.509,p+Y*.463],.018,BRASS,7)
 for y in [.535,.808]:
  metal.disk(p+Y*y,.138,.028,GOLD,segments)
  metal.disk(p+Y*(y+.017),.107,.018,JADE,segments)
 for i in 3:
  var a:=i*1.52-1.42
  pupils.span(p+Vector3(.131*sin(a),.575,.131*cos(a)),p+Vector3(.129*sin(a),.756,.129*cos(a)),.004,.005,Color("beebe3"))
 var dial:=p+Vector3(-.174,.797,.145)
 metal.disk(dial,.117,.053,BRASS,segments,Z)
 metal.disk(dial+Z*.031,.102,.018,GOLD,segments,Z)
 pupils.disk(dial+Z*.047,.087,.013,IVORY,segments,Z)
 for i in 13:
  var a:=(i-6)*.30
  metal.box(dial+Vector3(.073*sin(a),.073*cos(a),.055),Vector3(.006,.012+.008*float(i%3==0),.005),DARK if i<10 else SEAL,Basis(Z,-a))
 var hand:=Ink.new()
 hand.box(Y*.025,Vector3(.009,.079,.009),SEAL)
 hand.disk(Vector3.ZERO,.014,.01,DARK,8,Z)
 motor.gauge=_finish(hand,"PressureNeedle",brass,dial+Z*.065)
 var joint:=p+Vector3(.171,.473,.123)
 metal.pipe([p+Y*.58,joint-Z*.062,joint],.022,BRASS,6)
 var wheel:=Ink.new()
 wheel.hoop(Vector3.ZERO,.078,.078,.012,SEAL,Basis.IDENTITY,12,6)
 for i in 3:
  var a:=i*TAU/3.
  wheel.span(Vector3.ZERO,Vector3(cos(a),sin(a),0)*.078,.014,.012,GOLD)
 wheel.disk(Z*.01,.019,.024,HONEY,8,Z)
 wheel.gem(Vector3(.077,0,.01),Vector3(.014,.02,.016),HONEY)
 motor.valve=_finish(wheel,"CoolingValve",brass,joint)
 var drip:=Ink.new()
 drip.bead(Vector3.ZERO,.019,Color.WHITE,8,1.87)
 motor.drops=_finish(drip,"Condensate",motor.brew,p+Y*.42)
 _finish(vessel,"Receiver",motor.brew)
 metal.pipe([p+Vector3(.091,.118,-.048),p+Vector3(.187,.119,-.204),Vector3(1.34,.957,-.102),Vector3(1.34,.936,.086)],.014,BRASS,6)

func _armillary()->void:
 var p:=Vector3(1.34,.842,.091)
 metal.lathe(p,[.171,0.,.212,.019,.203,.053,.166,.064,.108,.103,.071,.111,0.,.111],JADE,segments)
 metal.disk(p+Y*.057,.193,.018,BRASS,segments)
 metal.hoop(p+Y*.102,.109,.109,.009,GOLD,flat,segments,4)
 var center:=p+Y*.357
 for side:float in [-1.,1.]:
  metal.pipe([p+X*side*.126+Y*.052,p+X*side*.231+Y*.123,p+X*side*.257+Y*.209,center+X*side*.257],.019,BRASS,7)
  metal.disk(center+X*side*.25,.042,.062,GOLD,8,X)
  metal.gem(center+X*side*.25+Z*.044,Vector3(.017,.027,.02),AQUA)
 var gimbal:=Ink.new()
 gimbal.hoop(Vector3.ZERO,.233,.233,.012,GOLD,Basis.IDENTITY,segments+6,6)
 for i in 8:
  var a:=i*PI/4.
  gimbal.gem(Vector3(sin(a),cos(a),0)*.232,Vector3(.018,.029,.024),HONEY if i%2 else AQUA,Basis(Z,-a))
 motor.axis=_finish(gimbal,"FieldAxis",brass,center)
 var cage:=Ink.new()
 cage.hoop(Vector3.ZERO,.185,.185,.011,GOLD,flat,segments+4,5)
 cage.hoop(Vector3.ZERO,.166,.166,.008,JADE_LIGHT,Basis(Y,.82),segments+4,5)
 for j in 3:
  var a:=j*TAU/3.
  cage.bead(Vector3(sin(a)*.184,0,cos(a)*.184),.024,HONEY,6)
 motor.orbit=_finish(cage,"FieldOrbit",brass,center)
 var crystal:=Ink.new()
 crystal.gem(Vector3.ZERO,Vector3(.071,.136,.062),Color.WHITE,Basis(Y,.32)*Basis(Z,.18))
 crystal.gem(Vector3(.054,-.032,.036),Vector3(.037,.068,.035),Color("98dbea"),Basis(Z,-.35))
 motor.stone=_finish(crystal,"LivingQuartz",motor.core,center)

func _decanter()->void:
 var p:=Vector3(2.,.842,.117)
 metal.disk(p+Y*.018,.217,.036,TEAL,segments)
 metal.disk(p+Y*.043,.191,.021,GOLD,segments)
 metal.disk(p+Y*.057,.161,.014,JADE,segments)
 metal.pipe([Vector3(1.459,.944,-.053),Vector3(1.513,.957,-.162),Vector3(2.167,.957,-.162),Vector3(2.218,.985,-.133),Vector3(2.218,1.361,-.132),Vector3(2.184,1.403,-.094),Vector3(2.,1.403,.106),Vector3(2.,1.37,.117)],.019,COPPER,8)
 metal.disk(Vector3(2.,1.363,.117),.036,.051,GOLD,8)
 for y in [1.035,1.318]:metal.disk(Vector3(2.218,y,-.132),.036,.069,BRASS,8)
 for i in 3:
  var vessel_wall:=Ink.new()
  var fluid:=Ink.new()
  var r:float=[.128,.085,.057][i]
  var neck:float=[.047,.036,.027][i]
  var form:Array=[
   [.078,0.,.119,.022,.132,.119,.097,.192,.047,.234,.047,.317,.055,.335,.054,.352,.038,.352,.037,.332],
   [.075,0.,.087,.018,.087,.231,.042,.27,.036,.287,.036,.322,.046,.342,.043,.352,.031,.352],
   [.029,0.,.052,.035,.057,.21,.03,.256,.024,.293,.027,.351,.019,.351]
  ][i]
  vessel_wall.lathe(Vector3.ZERO,form,GLASS,segments)
  # A turned foil collar and painted reflection on the same reusable shell.
  vessel_wall.lathe(Vector3.ZERO,[neck*1.08,.295,neck*1.08,.324],HONEY,segments)
  fluid.lathe(Vector3.ZERO,[r*.57,.008,r*.79,.025,r*.91,.091,r*.91,.143,r*(.62 if i==0 else .86),.196,0.,.196],Color.WHITE,segments)
  motor.bottles.append(vessel_wall.mesh())
  motor.fills.append(fluid.mesh())
  if i==0:
   motor.vial=_finish(vessel_wall,"BottleGlass",clear,p+Y*.064)
   motor.level=_finish(fluid,"PourLevel",motor.brew,p+Y*.064)
 var cork:=Ink.new()
 cork.disk(Vector3.ZERO,.047,.044,Color("a7764e"),10)
 cork.disk(-Y*.017,.055,.018,SEAL,10)
 cork.gem(Z*.055-Y*.03,Vector3(.017,.033,.011),GOLD)
 motor.cap=_finish(cork,"Stopper",brass,p+Y*.43)
 var spout:=Ink.new()
 spout.disk(Vector3.ZERO,.009,.256,Color.WHITE,7)
 motor.jet=_finish(spout,"Pouring",motor.brew,p+Y*.38)

func _awning()->void:
 # Curved canopy formed of overlapping beaten verdigris plates, with a
 # scalloped lip, jointed ridge and hanging honey-colored seed lanterns.
 var count:=16
 var w:=5.12/count
 var band:=[]
 for i in count:
  var x:=(i-count*.5)*w
  var tint:Color=[JADE,JADE_LIGHT,Color("286959"),Color("237564")][i%4]
  var front:=[]
  for j in 7:
   var p:=_roof(x,float(j)/6.)
   var q:=_roof(x+w,float(j)/6.)
   front.append(p)
   if j<6:
    var p1:=_roof(x,float(j+1)/6.)
    var q1:=_roof(x+w,float(j+1)/6.)
    metal.panel(p,p1,q1,q,tint,.91)
  metal.pipe(front,.016,BRASS if i%2 else GOLD,4)
  var a:=_roof(x,1.)
  var b:=_roof(x+w,1.)
  var c:Vector3=(a+b)*.5-Y*.104
  metal.panel(a,c-Y*.013,b,b+Y*.039,tint)
  metal.pipe([a,c,b],.011,GOLD,4)
  band.append(a)
  if i%2:pupils.gem(c,Vector3(.02,.047,.015),HONEY)
  if i==count-1:
   band.append(b)
   for j in front.size():front[j]=_roof(x+w,float(j)/6.)
   metal.pipe(front,.018,BRASS,5)
 metal.pipe(band,.028,GOLD,5)
 for x:float in [-2.32,2.32]:
  var p:=Vector3(x,2.042,.427)
  metal.pipe([p+Y*.204,_roof(x,.86)],.011,BRASS,5)
  metal.lathe(p,[.041,.149,.061,.204,.155,.235,.133,.269,0.,.292],TEAL,10)
  metal.disk(p+Y*.224,.148,.018,GOLD,12)
  metal.disk(p-Y*.113,.077,.037,GOLD,10)
  pupils.lathe(p,[.03,-.125,.09,-.03,.095,.102,.058,.172],Color("ffcc68"),9)
  for j in 6:
   var a:=j*TAU/6.
   var d:=X*cos(a)+Z*sin(a)
   metal.pipe([p-Y*.105+d*.049,p+d*.101,p+Y*.143+d*.099,p+Y*.174+d*.061],.007,BRASS,4)
  pupils.gem(p-Y*.178,Vector3(.027,.059,.03),HOT)
  for j in 9:
   var v:=Vector3(x+signf(x)*.088,2.33-.081*j,-.083+.103*sin(2.3*j))
   _leaf(v,Vector3(signf(x)*(.11+.12*sin(j*3.59)),-.066,.15*cos(.92*j)),.062,LEAF if j%2 else Color("85aa48"))
   if j%3==0:leaves.bead(v,.049,Color("c56972"),6,1.13)
 var o:=Vector3(0,2.251,.474)
 for side:float in [-1.,1.]:
  metal.pipe([o+X*side*.628+Y*.121,_roof(side*.628,.89)],.012,GOLD,5)
  metal.disk(o+X*side*.796,.179,.079,BRASS,12,Z)
  metal.disk(o+X*side*.796+Z*.035,.156,.033,TEAL,12,Z)
  pupils.gem(o+X*side*.8+Z*.061,Vector3(.036,.073,.02),AQUA)
 wood.box(o,Vector3(1.581,.364,.105),TEAL)
 for side:float in [-1.,1.]:
  metal.box(o+Y*.171*side+Z*.054,Vector3(1.57,.021,.027),GOLD)
  metal.pipe([o+Vector3(side*.78,.171,.055),o+Vector3(side*.91,0.,.055),o+Vector3(side*.78,-.171,.055)],.013,GOLD,5)
 var crest:=Vector3(0,2.779,.486)
 metal.hoop(crest,.263,.275,.021,GOLD,Basis.IDENTITY,20,5)
 metal.disk(crest-Z*.043,.259,.044,TEAL,22,Z)
 var seal:=[]
 for point in [[-.072,.149],[.07,.149],[.041,.143],[.041,.059],[.138,-.103],[.117,-.14],[-.117,-.14],[-.138,-.103],[-.041,.059],[-.041,.143],[-.072,.149]]:
  seal.append(crest+Vector3(point[0],point[1],0))
 metal.pipe(seal,.012,HONEY,5)
 pupils.panel(crest+Vector3(-.109,-.118,0),crest+Vector3(.109,-.118,0),crest+Vector3(.06,-.035,0),crest+Vector3(-.06,-.019,0),AQUA)
 for i in 3:pupils.gem(crest+Vector3(.013*sin(i*3.),.04*i,0.),Vector3(.012,.012,.009),HONEY)

func _roof(x:float,u:float)->Vector3:
 var end:=absf(x/2.56)
 return Vector3(x,2.505+.282*(1.-end*end)+.17*sin(PI*u)-u*.135,-.716+u*1.452)
