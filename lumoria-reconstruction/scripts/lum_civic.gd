extends RefCounted
## Cut stone and living routes between the six districts. Visible geometry and
## contour collision share the same survey polygon. The old story lock remains.
const Outline = preload("res://scripts/world_perimeter.gd")
const SLATE := Color("63766c")
const SOIL := Color("4c4a3c")
const WOOD := "524034"
const HONEY := "f3b970"

static func boundary(root: Node3D, at: Callable, q: int) -> void:
 var ring := Outline.outline(1)
 var group := Node3D.new()
 group.name = "WorldPerimeter"
 root.add_child(group)
 var collider := StaticBody3D.new()
 collider.name = "LivingEscarpmentCollision"
 group.add_child(collider)
 var s := SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 var samples := PackedVector2Array()
 var nrms := PackedVector2Array()
 for i in ring.size():
  var from := ring[i]
  var to := ring[(i+1)%ring.size()]
  var line := to - from
  var center := (from+to)*.5
  var n := Vector2(-line.y,line.x).normalized()
  var h: Vector3 = at.call(center.x,center.y)
  var shape := BoxShape3D.new()
  shape.size = Vector3(line.length()+.46,6.6,.65)
  var block := CollisionShape3D.new()
  block.shape = shape
  collider.add_child(block)
  block.position = h+Vector3(n.x*.45,1.52,n.y*.45)
  block.rotation.y = -atan2(line.y,line.x)
  var steps := maxi(2,ceili(line.length()/(1.65 if q==0 else .92)))
  var before := (from-ring[posmod(i-1,ring.size())]).normalized()
  var after := (ring[(i+2)%ring.size()]-to).normalized()
  var a := (n+Vector2(-before.y,before.x)).normalized()
  var b := (n+Vector2(-after.y,after.x)).normalized()
  for j in steps:
   var u := float(j)/steps
   samples.append(from.lerp(to,u))
   nrms.append(a.lerp(b,u).normalized())
 var cols := []
 var masses := []
 for i in samples.size():
  var p := samples[i]
  var n := nrms[i]
  var depth := sin(p.x*.31+p.y*.23)*.56 + cos(p.x*.74-p.y*.29)*.34
  var skirt := []
  var swatch := []
  for k in 6:
   var dx: float = [0.12,0.56,1.21,2.38,4.0,7.8][k]+depth*float(k)*.19
   var pt := p+n*dx
   var floor_position: Vector3 = at.call(pt.x,pt.y)
   var foresty := .54+.43*sin(p.x*.23-p.y*.36)
   var rise: float = [ -.25,.21,1.08,2.78,3.98,3.15 ][k]
   var gr := Vector3(pt.x,floor_position.y + rise + maxf(0.,float(k)-1.)*.39*depth,pt.y)
   skirt.append(gr)
   var tint := SOIL.lerp(SLATE,foresty).lerp(Color("445f4b"),float(k)/7.)
   if k==1 or k==4: tint = tint.lerp(Color("77845e"),.42)
   swatch.append(tint.darkened(.04*(i%3)))
  masses.append(skirt)
  cols.append(swatch)
 for i in samples.size():
  var n := (i+1)%samples.size()
  for k in 5:
   for v in [Vector2i(i,k),Vector2i(n,k+1),Vector2i(i,k+1),Vector2i(i,k),Vector2i(n,k),Vector2i(n,k+1)]:
    var p: Vector3 = masses[v.x][v.y]
    s.set_color(cols[v.x][v.y])
    s.set_uv(Vector2(p.x+p.z,p.y)*.45)
    s.add_vertex(p)
 s.generate_normals()
 var item := MeshInstance3D.new()
 item.name = "EarthAndMossEscarpment"
 item.mesh = s.commit()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo = true
 mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 mat.roughness = .96
 mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
 item.material_override = mat
 var mats := load("res://scripts/lum_surface.gd") if ResourceLoader.exists("res://scripts/lum_surface.gd") else null
 if mats and mats.has_method("stone"):
  item.material_override = mats.stone()
 item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 group.add_child(item)

static func ruins(a, landscape: Node3D, root: Node3D, at: Callable) -> void:
 var walls: Node3D = a.group(landscape)
 walls.name = "Mossweir"
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var pivot: Vector3 = at.call(0.,-7.)
 for i in 17:
  var left := PI*float(i)/17.0+.012
  var right := PI*float(i+1)/17.0-.012
  var k := .05*sin(float(i)*2.5)
  var front := Vector3(0,0,.46 + k)
  var rear := Vector3(0,0,-.44 + k)
  var z := pivot + Vector3(0,2.15,0)
  var x1 := Vector3(2.03*cos(left),1.68*sin(left),0)
  var x2 := Vector3(2.05*cos(right),1.68*sin(right),0)
  var y1 := Vector3((2.61+k)*cos(left),(2.21+k)*sin(left),0)
  var y2 := Vector3((2.63+k)*cos(right),(2.21+k)*sin(right),0)
  var corners := [x1+z+front,x2+z+front,y2+z+front,y1+z+front,x1+z+rear,x2+z+rear,y2+z+rear,y1+z+rear]
  for face in [[0,1,2,3],[7,6,5,4],[4,5,1,0],[3,2,6,7],[0,3,7,4],[1,5,6,2]]:
   for v in [0,1,2,0,2,3]:
    var point: Vector3 = corners[face[v]]
    st.set_uv(Vector2(point.x,point.y)*.65)
    st.set_color(Color("6d7965").lerp(Color("3e574b"),.45+.32*cos(i*2.7+v*.09)))
    st.add_vertex(point)
 st.generate_normals()
 var stones := MeshInstance3D.new()
 stones.mesh = st.commit()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo = true
 mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 mat.roughness = .88
 stones.material_override = mat
 var surface = load("res://scripts/lum_surface.gd") if ResourceLoader.exists("res://scripts/lum_surface.gd") else null
 if surface and surface.has_method("stone"): stones.material_override = surface.stone()
 walls.add_child(stones)
 for side in [-1,1]:
  var p: Vector3 = at.call(side*2.4,-7.)
  for i in 5:
   var shade: String = ["53685b","657364","536453","75816d","667461"][i]
   var u := float(i)
   a.part(walls,"cap", p+Vector3(.026*side*sin(u*3.),.205+.425*u,.026*cos(u*3.)), Vector3(1.02+.18*exp(-u),.434,.94),shade,Vector3(0,.039*sin(u*1.9),.012*cos(u*2.3)))
  a.solid(root,p+Vector3.UP,Vector3(1,3,1))
  a.part(walls,"cap",p+Vector3(0,.23,.54),Vector3(1.22,.31,.16),"4d594a")
  a.box(walls,p+Vector3(0,1.37,.533),Vector3(.36,.64,.041),"7e694c")
  a.box(walls,p+Vector3(0,1.36,.562),Vector3(.242,.53,.035),"383c33")
  for i in 4:
   a.box(walls,p+Vector3(0,1.16+.13*i,.586),Vector3(.18 if i%2==0 else .103,.021,.015),"e0bd79")
 a.batch(walls)

static func guide(a, root: Node3D, at: Callable) -> void:
 var signs: Node3D = a.group(root)
 signs.name = "LumoriaWayfinding"
 var nodes := [
  [Vector2(-2.70,5.25), "ГРОТ     ·     САД",.33],
  [Vector2(2.95,-15.65),"ОРАНЖЕРЕЯ  ‹    ·    ›  ТЕРРАСА",0.0],
  [Vector2(-16.23,1.7),"КАСКАДНЫЙ ГРОТ",.12],
  [Vector2(17.06,2.35),"САД ФОНАРЕЙ",-.3],
  [Vector2(-5.85,-20.06),"СТЕКЛЯННЫЙ САД",.15],
  [Vector2(7.5,-19.2),"СМОТРОВАЯ ТЕРРАСА",.12]
 ]
 for row in nodes:
  var spot: Vector2 = row[0]
  var holder: Node3D = a.group(signs,at.call(spot.x,spot.y))
  holder.rotation.y = row[2]
  var caption: String = row[1]
  var length: float = 2.05 if spot.y == 5.25 else minf(2.85,caption.length()*.073+0.40)
  a.part(holder,"cap",Vector3(0,.11,0),Vector3(.54,.24,.53),"5c7061")
  a.box(holder,Vector3(0,.66,0),Vector3(.132,1.30,.123),WOOD)
  a.box(holder,Vector3(0,1.29,.04),Vector3(length,.30,.115),"3e4031")
  for side in [-1,1]:
   a.box(holder,Vector3(0,1.29+.136*side,.106),Vector3(length*.96,.015,.017),"a98962")
   if spot.y == 5.25:
    var tip := Vector3(side*.89,1.29,.104)
    for k in [-1,1]:
     a.beam(holder,tip,tip+Vector3(-side*.108,.063*k,0),.018,HONEY)
   else: a.part(holder,"gem",Vector3(side*(length*.5-.088),1.29,.125),Vector3(.045,.044,.023),HONEY)
  var title: Label3D = a.label(holder, Vector3(0,1.29,.113),caption,.0030,"fff0c8")
  title.font_size = 34
  title.outline_size = 2
  title.visibility_range_end = 17.5
  title.visibility_range_end_margin = 2.0
  a.batch(holder)
 for row in [[-2.0,5.25],[2.51,2.95],[5.3,1.78],[-3.04,1.85],[-6.85,2.64],[-10.6,2.0],[-13.55,1.26],[1.84,-11.2],[1.98,-17.1],[-3.6,-19.8],[5.5,-19.9]]:
  var p: Vector3 = at.call(row[0],row[1])
  var b: Node3D = a.group(signs,p)
  a.part(b,"cap",Vector3(0,.14,0),Vector3(.29,.32,.28),"516052")
  a.tube(b,Vector3(0,.51,0),Vector3(.078,.65,.082),WOOD)
  a.part(b,"cap",Vector3(0,.9,0),Vector3(.30,.107,.29),"665d46")
  a.part(b,"cap",Vector3(0,.64,0),Vector3(.22,.098,.23),"665d46")
  a.part(b,"gem",Vector3(0,.77,0),Vector3(.15,.19,.15), "+"+HONEY)
  a.batch(b)
