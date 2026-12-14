extends RefCounted

const STONE := "625b57"
const LIGHT := "a89a83"
const DARK := "35414a"
const METAL := "665141"
const BRASS := "b18e5e"
const OXIDE := "3f686a"

static func _dash(a, root:Node3D, p:Vector3, length:float, typ:String="t") -> void:
 var n:Node3D=a.group(root,p)
 a.box(n,Vector3(0,.82,0),Vector3(.128,1.64,.18),METAL)
 a.box(n,Vector3(0,.08,0),Vector3(.34,.18,.27),STONE)
 a.box(n,Vector3(0,1.38,0),Vector3(length,.39,.143),DARK)
 a.box(n,Vector3(0,1.58,.02),Vector3(length,.038,.16),BRASS)
 a.box(n,Vector3(0,1.185,.02),Vector3(length,.026,.13),BRASS)
 for x in [-length*.45,length*.45]:
  a.part(n,"gem",Vector3(x,1.38,.079),Vector3(.046,.070,.027),OXIDE)

static func signpost(a, root:Node3D, pos:Vector3, phrase:String, width:float) -> void:
 _dash(a,root,pos,width)
 var n:Node3D=root.get_child(root.get_child_count()-1)
 var l:Label3D=a.label(n,Vector3(0,1.376,.093),phrase,.0041,"f6ddad")
 l.font_size=42
 l.outline_size=3
 l.visibility_range_end=23.

static func _v(origin:Vector3,r:float,h:float,lower:float,tip:float,z:float) -> Vector3:
 return origin+Vector3(cos(h)*r,sin(h)*r*tip+lower,z)

static func _quad(st:SurfaceTool,v:Array,col:Color) -> void:
 var n:Vector3=(v[2]-v[0]).cross(v[1]-v[0]).normalized()
 for k in [0,1,2,0,2,3]:
  st.set_normal(n)
  st.set_color(col)
  st.add_vertex(v[k])

static func _voussoirs(_a,parent:Node3D,origin:Vector3, radius:float, fill:float, sides:int, depth:float, lower:float, tip:float, start:float, end:float) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var inner:=radius-fill*.52
 var outer:=radius+fill*.52
 for i in sides:
  var h:=lerpf(start,end,float(i)/float(sides))
  var j:=lerpf(start,end,float(i+1)/float(sides))
  var ca:=Color([LIGHT,"978a77","b5a58b","a49681"][i%4])
  for k in 3:
   var u:=lerpf(h,j,float(k)/3.)
   var v:=lerpf(h,j,float(k+1)/3.)
   var af:=_v(origin,inner,u,lower,tip,depth*.5)
   var bf:=_v(origin,inner,v,lower,tip,depth*.5)
   var cf:=_v(origin,outer,v,lower,tip,depth*.5)
   var df:=_v(origin,outer,u,lower,tip,depth*.5)
   var dz:=Vector3.FORWARD*depth
   _quad(st,[af,bf,cf,df],ca)
   _quad(st,[df+dz,cf+dz,bf+dz,af+dz],ca.darkened(.13))
   _quad(st,[af+dz,bf+dz,bf,af],ca.darkened(.30))
   _quad(st,[df,cf,cf+dz,df+dz],ca.darkened(.06))
  # Recessed mortar grooves stop at real edge chamfer, not in midair.
  if i>0:
   var f:=.0042
   for zz in [-depth*.5-.003,depth*.5+.003]:
    _quad(st,[_v(origin,inner+.025,h-f,lower,tip,zz),_v(origin,inner+.025,h+f,lower,tip,zz),_v(origin,outer-.023,h+f,lower,tip,zz),_v(origin,outer-.023,h-f,lower,tip,zz)],Color("675d53"))
 var shape:=MeshInstance3D.new()
 shape.name="MortaredArch"
 shape.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.86
 shape.material_override=mat
 parent.add_child(shape)

static func portal(a,gate:Node3D,q:int) -> void:
 var mount:Node3D=a.group(gate)
 mount.name="ReturnChronograph"
 a.box(mount,Vector3(0,.09,.04),Vector3(3.77,.18,.9),STONE)
 a.box(mount,Vector3(0,.18,.04),Vector3(3.49,.082,.78),LIGHT)
 for side in [-1,1]:
  var x:float=float(side)*1.61
  a.part(mount,"cap",Vector3(x,.26,0),Vector3(.72,.42,.80),LIGHT)
  a.box(mount,Vector3(x,1.02,0),Vector3(.41,1.48,.57),STONE)
  a.box(mount,Vector3(x,1.06,-.31),Vector3(.37,1.25,.12),DARK)
  a.box(mount,Vector3(x,1.10,-.395),Vector3(.10,1.15,.048),BRASS)
  a.box(mount,Vector3(x,1.86,0),Vector3(.58,.14,.67),LIGHT)
  a.part(mount,"gem",Vector3(x,1.65,-.405),Vector3(.18,.31,.14),"+79b9ba")
 for j in [0,1]:
  _voussoirs(a,mount,Vector3(0,0,.03+.14*j),1.69+.11*j,.24,13 if j==0 else 17,.31,1.79,.65,0.,PI)
 var clock:Node3D=a.group(mount,Vector3(0,2.88,-.27))
 a.tube(clock,Vector3.ZERO,Vector3(.42,.113,.42),BRASS).rotate_x(PI*.5)
 a.tube(clock,Vector3(0,0,-.065),Vector3(.33,.041,.33),DARK).rotate_x(PI*.5)
 a.box(clock,Vector3(0,.071,-.094),Vector3(.023,.16,.031),"+aad9d8",Vector3(0,0,-.62))
 a.box(clock,Vector3(-.052,0,-.096),Vector3(.14,.02,.031),"+e4c881",Vector3(0,0,.41))
 for i in (12 if q>0 else 6):
  var t:=float(i)*TAU/float(12 if q>0 else 6)
  a.box(clock,Vector3(sin(t)*.143,cos(t)*.143,-.09),Vector3(.012,.036,.023),BRASS,Vector3(0,0,-t))
 for x in [-.48,.48]:a.box(mount,Vector3(x,3.107,-.209),Vector3(.09,.273,.14),METAL)
 a.box(mount,Vector3(0,3.248,-.208),Vector3(1.72,.23,.135),DARK)
 a.box(mount,Vector3(0,3.367,-.253),Vector3(1.72,.027,.093),BRASS)
 a.batch(mount)

static func lock(a,parent:Node3D,root:Node3D,at:Callable) -> Dictionary:
 var arch:Node3D=a.group(parent,Vector3(0,0,-7.12))
 arch.name="EpochThreshold"
 for side in [-1,1]:
  var x:float=float(side)*3.02
  a.box(arch,Vector3(x,.15,0),Vector3(1.48,.30,1.4),LIGHT)
  a.box(arch,Vector3(x,.348,0),Vector3(1.34,.104,1.28),STONE)
  a.box(arch,Vector3(x,1.81,0),Vector3(1.05,2.88,1.06),DARK)
  for course in 7:
   var y:=.55+course*.398
   var w:=1.107 if course%2 else 1.16
   a.box(arch,Vector3(x,y,0),Vector3(w,.380,1.11),[STONE,LIGHT,"8b7b6b"][course%3])
   a.box(arch,Vector3(x,y,.56),Vector3(.68,.012,.029),STONE)
  a.box(arch,Vector3(x,3.27,0),Vector3(1.4,.15,1.25),LIGHT)
  a.box(arch,Vector3(x,3.17,0),Vector3(1.29,.058,1.19),BRASS)
  a.box(arch,Vector3(x,1.90,.57),Vector3(.27,2.28,.085),DARK)
  a.box(arch,Vector3(x-.123,1.91,.612),Vector3(.025,2.18,.025),BRASS)
  a.box(arch,Vector3(x+.123,1.91,.612),Vector3(.025,2.18,.025),BRASS)
  for y in [0.96,2.88]:
   a.box(arch,Vector3(x,y,.628),Vector3(.24,.041,.046),BRASS)
  a.part(arch,"gem",Vector3(x,1.91,.648),Vector3(.13,.21,.091),OXIDE)
  a.solid(root,Vector3(x,1.54,-7.12),Vector3(1.05,3.1,1.0))
 _voussoirs(a,arch,Vector3(0,0,0),2.95,.49,16,1.17,3.29,.53,0.,PI)
 a.box(arch,Vector3(0,4.88,.597),Vector3(2.19,.25,.16),DARK)
 a.label(arch,Vector3(0,4.875,.689),"РУБЕЖ ЭПОХ",.0049,"f8dfac")
 a.batch(arch)
 var moving:Node3D=a.group(root,Vector3(0,0,-7.12))
 moving.name="EpochShutter"
 a.solid(moving,Vector3(0,1.38,0),Vector3(24,5.25,.25),"puzzle")
 for side in [-1,1]:
  a.solid(moving,Vector3(side*18.05,1.38,0),Vector3(12.32,5.25,.26))
  for j in 9:
   var x:float=side*(4.41+2.25*j)
   var h:float=1.42+.45*absf(sin((j+1)*1.55))
   a.box(moving,Vector3(x,h*.5,.014),Vector3(2.24,h,.28),DARK)
   a.box(moving,Vector3(x,h,.01),Vector3(2.24,.104,.38),STONE)
   a.box(moving,Vector3(x,h*.70,.163),Vector3(1.69,.06,.045),OXIDE)
 for i in 25:
  var x:float=-2.41+i*.20
  var h:float=3.12+.55*cos(x*PI*.204)
  a.part(moving,"cap",Vector3(x,h*.48,.02),Vector3(.11,h,.133),BRASS if i%4==0 else METAL)
 a.box(moving,Vector3(0,1.34,.08),Vector3(4.93,.115,.20),OXIDE)
 a.box(moving,Vector3(0,2.54,.08),Vector3(4.93,.115,.20),BRASS)
 a.batch(moving)
 var journal:Vector3=at.call(-1.41,-5.24)
 var drive:Vector3=at.call(1.35,-5.22)
 a.wall(parent,journal+Vector3.UP*.48,Vector3(.72,.97,.72),STONE,"note")
 a.box(parent,journal+Vector3(0,1.00,.02),Vector3(.72,.085,.55),METAL,Vector3(-.22,0,0))
 a.box(parent,journal+Vector3(-.025,1.06,.02),Vector3(.64,.037,.46),"c7b084",Vector3(-.22,0,0))
 a.label(parent,journal+Vector3.UP*1.45,"ДНЕВНИК",.0035,"f9ddad")
 a.wall(parent,drive+Vector3.UP*.51,Vector3(.68,1.02,.64),DARK,"puzzle")
 a.box(parent,drive+Vector3(0,1.06,0),Vector3(.69,.103,.63),METAL)
 a.tube(parent,drive+Vector3(0,1.15,0),Vector3(.56,.14,.56),BRASS)
 a.part(parent,"gem",drive+Vector3(0,1.27,0),Vector3(.216,.19,.216),"+8ad6cb")
 var label:Label3D=a.label(parent,drive+Vector3.UP*1.53,"",.0034,"f0d7ad")
 return {"cliff":moving,"puzzle":label}

static func zone(a, parent:Node3D, at:Callable, pos:Vector2, slow:bool, q:int) -> void:
 var p:Vector3=at.call(pos.x,pos.y)
 var cluster:Node3D=a.group(parent,p)
 cluster.name="SlowHour" if slow else "FastHour"
 var color:String="+81b6b8" if slow else "+d9a36c"
 var rim:float=1.85
 for i in 20:
  var t:=TAU*float(i)/20.
  var x:=cos(t)*rim
  var z:=sin(t)*rim
  var h:Vector3=at.call(p.x+x,p.z+z)
  var offset:=h-p
  a.box(cluster,offset+Vector3.UP*.028,Vector3(.43,.05,.083),BRASS if i%5==0 else OXIDE,Vector3(0,-t-PI*.5,0))
  if i%5==0: a.box(cluster,offset+Vector3.UP*.054,Vector3(.24,.012,.044),color,Vector3(0,-t-PI*.5,0))
 # Preserve traversable interior. Two curved, lateral construction ribs instead of a hoop crossing the camera.
 for side in [-1,1]:
  var x:float=side*1.57
  var s:Vector3=at.call(p.x+x,p.z)
  var o:=s-p
  a.part(cluster,"cap",o+Vector3.UP*.12,Vector3(.60,.24,.75),STONE)
  a.box(cluster,o+Vector3(0,1.20,-.026),Vector3(.09,1.99,.14),DARK)
  for j in range(5 if q==0 else 8):
   var u:float=float(j)/float(4 if q==0 else 7)
   var y:=.35+u*1.82
   a.part(cluster,"cap",o+Vector3(-side*.16*sin(PI*u),y,0),Vector3(.19,.48 if q==0 else .32,.27),METAL if j%2==0 else OXIDE,Vector3(0,0,side*(.14-.35*u)))
  a.part(cluster,"gem",o+Vector3.UP*2.15,Vector3(.18,.24,.18),color)
 signpost(a,parent,at.call(p.x-1.6,p.z+1.50),"I · МЕДЛЕННЫЙ ЧАС" if slow else "II · БЫСТРЫЙ ЧАС",2.05)
 a.batch(cluster)

static func deposit(a,parent:Node3D,key:String,rarity:int,quality:int) -> void:
 var metals:=["626c72","62574b","926f46","506c70","8f8577"]
 var index:=int(key.substr(1))%5
 a.part(parent,"cap",Vector3(0,.08,0),Vector3(.67,.16,.64),STONE,Vector3(0,index*.34,0))
 a.part(parent,"cap",Vector3(0,.184,0),Vector3(.56,.092,.52),DARK)
 for i in 4:
  var t:=float(i)*PI*.5+index*.17
  a.box(parent,Vector3(sin(t)*.215,.235,cos(t)*.22),Vector3(.06,.069,.086),metals[index],Vector3(0,t,0))
 a.product(parent,Vector3.UP*.225,key,2.08 if rarity>1 else 1.93)
