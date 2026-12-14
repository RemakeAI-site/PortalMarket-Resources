extends RefCounted
## Portal frame, quarry lock, wayfinding and active quarry seam. Original
## action names, positions, loot indices and gate rules stay authoritative.
const IRON := "333842"
const ZINC := "6c7682"
const BRASS := "c38c54"
const GOLD := "e7ae65"
const BLACK := "201f2a"
const COPPER := "98694b"
const PAINT := "403349"
const STONE := "625970"

static func _text(a,h:Node3D,p:Vector3,t:String,size:=.0035) -> Label3D:
 var l:Label3D = a.label(h,p,t,size,"ffe3b5")
 l.font_size=38
 l.outline_size=3
 l.visibility_range_end=24.
 return l

static func portal(a,h:Node3D,q:int) -> void:
 var rim:Node3D=a.group(h)
 rim.name="CubariumGateworks"
 # Two cast shoes, stone cores and curved thimble-like brass brackets.
 for side in [-1,1]:
  var x: float = 1.45*side
  a.part(rim,"cap",Vector3(x,.13,.01),Vector3(.80,.29,.88),STONE,Vector3(0,.097*side,0))
  a.part(rim,"cap",Vector3(x,.38,.01),Vector3(.52,.38,.58),IRON)
  a.box(rim,Vector3(x,1.02,-.04),Vector3(.31,1.31,.43),IRON,Vector3(0,0,-.076*side))
  a.box(rim,Vector3(x*1.022,1.12,-.296),Vector3(.22,.91,.086),ZINC)
  for y in [.45,.92,1.39,1.83]:
   a.part(rim,"cap",Vector3(x,y,-.235),Vector3(.37,.08,.51),BRASS)
   a.tube(rim,Vector3(x+side*.12,y,-.51),Vector3(.042,.031,.042),BLACK).rotation.x=PI*.5
  a.beam(rim,Vector3(x,.24,.25),Vector3(1.0*side,2.52,.23),.084,COPPER)
  a.part(rim,"gem",Vector3(x,.28,-.38),Vector3(.34,.39,.39),"8074ae",Vector3(.20,-side*.41,.28))
  a.part(rim,"gem",Vector3(x+side*.18,.21,-.37),Vector3(.23,.27,.25),"5b6d84",Vector3(.26,side*.4,-.17))
  a.solid(rim,Vector3(x*1.08,.87,.02),Vector3(.50,1.65,.50))
 for i in 12:
  var left := PI*float(i)/12.
  var right := PI*float(i+1)/12.
  var p := Vector3(1.46*cos(left),1.25+1.23*sin(left),-.18)
  var r := Vector3(1.46*cos(right),1.25+1.23*sin(right),-.18)
  a.beam(rim,p,r,.246,"4b4d57")
  a.beam(rim,p+Vector3(0,.04,-.146),r+Vector3(0,.04,-.146),.061,BRASS)
  if i%2==0:
   a.part(rim,"cap",(p+r)*.5+Vector3(0,.04,-.19),Vector3(.10,.09,.04),"+e5ad67")
 a.part(rim,"cap",Vector3(0,2.82,-.09),Vector3(1.96,.28,.245),"666070")
 a.box(rim,Vector3(0,2.82,-.233),Vector3(1.74,.206,.025),BLACK)
 a.box(rim,Vector3(0,2.82,.047),Vector3(1.74,.206,.026),BLACK)
 var reverse := _text(a,rim,Vector3(0,2.82,.069),"В МАГАЗИН",.0040)
 reverse.name="ReturnReverse"
 for x in [-.81,.81]:
  a.box(rim,Vector3(x,2.81,-.254),Vector3(.068,.070,.032),"+e3bd7d")
  a.box(rim,Vector3(x,2.81,.069),Vector3(.068,.070,.032),"+e3bd7d")
 a.batch(rim)

static func shape_return(a,h:Node3D,q:int) -> void:
 for child in h.get_children():
  if child is Label3D and child.text == "В МАГАЗИН":
   child.position = Vector3(0,2.82,-.263)
   child.pixel_size=.0040
   child.font_size=38
   child.outline_size=3
   child.visibility_range_end=23.
   child.modulate=Color("ffe1ad")
  if child is CPUParticles3D:
   child.amount=[5,8,12][q]
   child.scale_amount_max=.029
   child.emission_sphere_radius=.78

static func shutter(a,land:Node3D,root:Node3D,at:Callable) -> Dictionary:
 var arch:Node3D=a.group(land,Vector3(0,0,-7.12))
 arch.name="QuarryControlGate"
 for side in [-1,1]:
  var x: float = 2.49*side
  a.part(arch,"cap",Vector3(x,.16,.03),Vector3(.93,.36,.91),STONE)
  a.box(arch,Vector3(x,1.3,0),Vector3(.61,2.42,.61),IRON)
  a.box(arch,Vector3(x*1.067,1.18,.377),Vector3(.10,2.01,.09),COPPER)
  a.beam(arch,Vector3(x+.26*side,.11,.44),Vector3(x+.12*side,2.61,.39),.104,BRASS)
  a.part(arch,"cap",Vector3(x,2.56,.02),Vector3(.86,.34,.8),ZINC)
  a.box(arch,Vector3(x,2.16,.382),Vector3(.25,.55,.084),BLACK)
  for y in [2.00,2.15,2.30]:
   a.box(arch,Vector3(x,y,.435),Vector3(.12,.06,.025),"+dfa875")
  a.solid(arch,Vector3(x,1.17,0),Vector3(.82,2.36,.71))
 a.box(arch,Vector3(0,2.77,.01),Vector3(5.93,.36,.62),IRON)
 a.box(arch,Vector3(0,2.78,.349),Vector3(3.0,.233,.038),BLACK)
 _text(a,arch,Vector3(0,2.78,.378),"ШЛЮЗ · СЕВЕРНЫЙ КАРЬЕР",.0033)
 for i in 18:
  var x := -2.35+float(i)*.27
  if i%2==0: a.box(arch,Vector3(x,2.59,.334),Vector3(.13,.103,.015),BRASS,Vector3(0,0,-.32))
 var d:Vector3=at.call(1.35,-5.22)
 var p:Vector3=at.call(-1.41,-5.24)
 var panel:Node3D=a.group(land,d)
 panel.name="NorthernGateConsole"
 a.part(panel,"cap",Vector3(0,.095,0),Vector3(.74,.19,.61),STONE)
 a.part(panel,"cap",Vector3(0,.47,0),Vector3(.46,.79,.53),IRON)
 a.box(panel,Vector3(0,.95,.012),Vector3(.62,.27,.52),ZINC,Vector3(.21,0,0))
 a.box(panel,Vector3(0,1.081,.083),Vector3(.45,.025,.31),BLACK,Vector3(.21,0,0))
 for j in 3: a.box(panel,Vector3(-.14+j*.13,1.101,.125),Vector3(.058,.025,.085),"+ebae6a")
 a.solid(panel,Vector3(0,.58,0),Vector3(.69,1.23,.66),"puzzle")
 var readout := _text(a,panel,Vector3(0,1.39,.31),"ПРИВОД",.0030)
 readout.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 var journal:Node3D=a.group(land,p)
 journal.name="QuarryRecord"
 a.part(journal,"cap",Vector3(0,.11,0),Vector3(.72,.22,.71),IRON)
 a.box(journal,Vector3(0,.50,0),Vector3(.53,.87,.56),"5e544a")
 a.box(journal,Vector3(0,.98,0),Vector3(.73,.11,.60),COPPER,Vector3(.20,0,0))
 a.box(journal,Vector3(0,1.057,.04),Vector3(.49,.047,.35),"d0be93",Vector3(.20,0,0))
 for j in 4:
  a.box(journal,Vector3(0,1.071-j*.014,-.06+j*.055),Vector3(.308,.009,.014),"77694e")
 a.solid(journal,Vector3(0,.60,0),Vector3(.78,1.28,.72),"note")
 var book := _text(a,journal,Vector3(0,1.37,.31),"ЖУРНАЛ",.0030)
 book.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 var door:Node3D=a.group(root,Vector3(0,0,-7.12))
 door.name="OreCheckBarrier"
 # Opens via the unchanged cliff state. Decorative bars tell the player
 # what blocks the route even away from the central opening.
 a.solid(door,Vector3(0,1.25,0),Vector3(34.85,5.25,.25),"puzzle")
 for side in [-1,1]:
  var start:=0. if side==1 else -17.3
  var end:=17.3 if side==1 else 0.
  var col := IRON
  for x0 in range(floori(start),ceili(end)):
   var x:=float(x0)+.5
   var y:float=at.call(x,-7.1).y
   if absf(x)<2.65:
    a.box(door,Vector3(x,1.12,.025),Vector3(.94,2.53,.129),PAINT)
    a.box(door,Vector3(x,2.04,.105),Vector3(.68,.214,.032),BRASS,Vector3(0,0,.24))
   else:
    a.box(door,Vector3(x,y+.44,.022),Vector3(.975,.78,.28),col)
    if x0%2==0:
     a.box(door,Vector3(x,y+.73,.026),Vector3(.13,1.43,.28),ZINC)
     a.box(door,Vector3(x,y+1.274,.18),Vector3(.212,.146,.16),BRASS)
 var notice:=_text(a,door,Vector3(0,1.27,.14),"СЕКТОР ЗАКРЫТ",.004)
 notice.visibility_range_end=12.
 for h in [arch,panel,journal,door]: a.batch(h)
 return {"cliff":door,"puzzle":readout}

static func wayfinding(a,h:Node3D,at:Callable) -> void:
 var fleet:Node3D=a.group(h)
 fleet.name="CubariumWayfinding"
 for row in [
  [Vector2(-2.4,5.6),"‹ ГЕОДА    ·    ВЕСОВАЯ ›",.27],
  [Vector2(-11.1,2.65),"ГЕОДА · ЗАПАД",.45],
  [Vector2(12.25,5.46),"ВЕСОВАЯ · 22 КГ",-.52],
  [Vector2(-2.5,-15.52),"‹ ШТОЛЬНЯ     ВИАДУК ›",.20],
  [Vector2(7.85,-19.67),"РУДНЫЙ ВИАДУК",-.23],
 ]:
  var p:Vector2=row[0]
  var post:Node3D=a.group(fleet,at.call(p.x,p.y))
  post.rotation.y=row[2]
  a.part(post,"cap",Vector3(0,.11,0),Vector3(.41,.21,.37),STONE)
  a.box(post,Vector3(0,.72,0),Vector3(.098,1.31,.131),IRON)
  a.box(post,Vector3(0,1.31,0),Vector3(2.42,.34,.15),PAINT)
  a.box(post,Vector3(0,1.31,.085),Vector3(2.34,.265,.022),BLACK)
  for dy in [-.155,.155]:
   a.box(post,Vector3(0,1.31+dy,.077),Vector3(2.38,.014,.026),BRASS)
  for x in [-1.12,1.12]:
   a.part(post,"gem",Vector3(x,1.31,.112),Vector3(.035,.035,.022),"+edb577")
  _text(a,post,Vector3(0,1.31,.105),row[1],.0032)
  a.batch(post)

static func seam_material() -> Material:
 var path:="res://scripts/cub_finish.gd"
 if ResourceLoader.exists(path):
  var library:=load(path) as GDScript
  if library and library.has_method("stone"):
   var s:Material=library.stone()
   if s: return s
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.roughness=.81
 return m
