extends RefCounted
## Янтарный Сад · Два пути корня. Units: metres. Ground is the lower sheet.
## The high trail is a real overpass, not a phase change or a teleporter.
const CHART := "res://scripts/amg_terrain_chart.bin"
const KIT := "res://scripts/amg_terrain_relief.res"
const FINISH := "res://scripts/amg_terrain.gdshader"
const WEAVE := "res://scripts/amg_terrain_weave.bin"
const LAND := &"AmberRootCanyon"
const WIDTH := 129
const DEPTH := 117
const ORIGIN := Vector2(-25.6,-32.4)
const STRIDE := .4
const OUTSIDE := -24.0
const SPAN_X := 1.60
const SPAN_Z := -19.40
static var _chart := PackedFloat32Array()

static func _column(i:int)->float:
	match i:
		87:return 9.30
		88:return 9.80
		89:return 10.20
	return ORIGIN.x+float(i)*STRIDE

static func height(x:float,z:float)->float:
	if not is_finite(x) or not is_finite(z) or x<ORIGIN.x or x>25.6 or z<ORIGIN.y or z>14.0:return OUTSIDE
	if _chart.size()!=WIDTH*DEPTH:
		_chart=FileAccess.get_file_as_bytes(CHART).to_float32_array()
		if _chart.size()!=WIDTH*DEPTH:
			push_error("Missing or corrupt Amber Garden terrain survey: "+CHART)
			return OUTSIDE
	var i:=clampi(floori((x-ORIGIN.x)/STRIDE),0,WIDTH-2)
	if i>0 and x<_column(i):i-=1
	elif i<WIDTH-2 and x>_column(i+1):i+=1
	var u:=(x-_column(i))/(_column(i+1)-_column(i))
	var row:=(z-ORIGIN.y)/STRIDE
	var j:=clampi(floori(row),0,DEPTH-2)
	var v:=row-j
	var k:=i+j*WIDTH
	# Match the SW / NE diagonals in the actual static collision surface.
	if u+v<=1.:return _chart[k]*(1.-u-v)+_chart[k+1]*u+_chart[k+WIDTH]*v
	return _chart[k+WIDTH+1]*(u+v-1.)+_chart[k+WIDTH]*(1.-u)+_chart[k+1]*(1.-v)

static func _span_vertex(i:int,j:int)->float:
	var x:=.4+float(i)*.4
	var t:=float(j)/19.
	return lerpf(.58,.14+1.14*smoothstep(-9.6,10.35,x),t)+.28*sin(t*PI)

static func deck(x:float,z:float)->float:
	if not is_finite(x) or not is_finite(z) or x<.40 or x>2.8 or z< -23.2 or z> -15.6:return NAN
	var a:=(x-.4)/.4
	var b:=(-z-15.6)/.4
	var i:=clampi(floori(a),0,5)
	var j:=clampi(floori(b),0,18)
	var u:=a-i
	var v:=b-j
	if u+v<=1.:return _span_vertex(i,j)*(1.-u-v)+_span_vertex(i+1,j)*u+_span_vertex(i,j+1)*v
	return _span_vertex(i+1,j+1)*(u+v-1.)+_span_vertex(i,j+1)*(1.-u)+_span_vertex(i+1,j)*(1.-v)

static func restore_height(foot:Vector3)->float:
	var ground:=height(foot.x,foot.z)
	var over:=deck(foot.x,foot.z)
	if is_finite(over) and (over-ground<2.1 or absf(foot.y-over)<absf(foot.y-ground)):return over
	return ground

static func safe_spawn(foot:Vector3)->bool:
	if not foot.is_finite() or foot.y< -3.70 or foot.y>12.0:return false
	if not Geometry2D.is_point_in_polygon(Vector2(foot.x,foot.z),_outline()):return false
	var y:=restore_height(foot)
	if y< -3.4 or absf(foot.y-y)>1.38:return false
	if Vector2(absf(foot.x)-3.35,foot.z-4.35).length()<.97:return false
	var over:=deck(foot.x,foot.z)
	if is_finite(over) and absf(over-y)<.01:return absf(foot.x-SPAN_X)<.92
	# Reject a wall or the side of an undercut; allow the wet pond margins.
	for offset:Vector2 in [Vector2(.17,0),Vector2(-.17,0),Vector2(0,.17),Vector2(0,-.17)]:
		if absf(height(foot.x+offset.x,foot.z+offset.y)-y)>.16:return false
	return true

static func _outline()->PackedVector2Array:
	var ring:=PackedVector2Array()
	for i in RING.size():
		var a:Vector2=RING[i]
		var b:Vector2=RING[(i+1)%RING.size()]
		ring.append(a.lerp(b,.21))
		ring.append(a.lerp(b,.79))
	return ring

static func debug_route(name:String="entry_ritual")->PackedVector3Array:
	var pts:=PackedVector3Array()
	for xz:Array in ROUTES.get(name,[]):
		var x:float=xz[0]
		var z:float=xz[1]
		var y:=deck(x,z) if name=="span" else NAN
		if not is_finite(y):y=height(x,z)
		pts.append(Vector3(x,y,z))
	return pts


static func _material()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.resource_name="Amber Garden | Marl, cambium and lily water"
	mat.shader=load(FINISH)
	var data:=FileAccess.get_file_as_bytes(WEAVE)
	if data.size()==128*128*4:
		var texture:=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,data)
		texture.generate_mipmaps()
		mat.set_shader_parameter(&"field_map",ImageTexture.create_from_image(texture))
	else:push_error("Invalid Amber Garden sediment tile")
	return mat

static func _body(parent:Node3D,title:String,shape:Shape3D)->void:
	var body:=StaticBody3D.new()
	body.name=title
	body.collision_layer=1
	body.collision_mask=0
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	body.add_child(collider)
	parent.add_child(body)

static func build(_a,parent:Node3D,q:int)->Node3D:
	if not is_instance_valid(parent):return null
	var existing:=parent.get_node_or_null(NodePath(LAND)) as Node3D
	if existing:return existing
	var kit:=load(KIT) as Resource
	if not kit or not kit.has_meta(&"contours"):
		push_error("Missing or corrupt Amber Garden terrain kit")
		return null
	var root:=Node3D.new()
	root.name=LAND
	parent.add_child(root)
	var mat:=_material()
	root.set_meta(&"amg_terrain_material",mat)
	for item:Array in kit.get_meta(&"contours"):
		var tile:=MeshInstance3D.new()
		tile.mesh=item[0]
		tile.name=tile.mesh.resource_name
		tile.material_override=mat
		tile.set_meta(&"amg_minimum",item[1])
		tile.set_meta(&"amg_shadows",item[3])
		tile.set_meta(&"amg_visibility",item[2])
		root.add_child(tile)
		# Use the shipped geometry itself for the walkable skin. No duplicate
		# soup in the web pack; no room for heightmap / triangle divergence.
		if tile.mesh.resource_name.begins_with("AmberTerrace"):
			_body(root,tile.mesh.resource_name+"Floor",tile.mesh.create_trimesh_shape())
	var shapes:Dictionary=kit.get_meta(&"hulls")
	for label:String in shapes:_body(root,label,shapes[label])
	var marker:=Marker3D.new()
	marker.name="AmberRootSpan"
	marker.position=Vector3(SPAN_X,deck(SPAN_X,SPAN_Z),SPAN_Z)
	root.add_child(marker)
	for p:Array in [["AmberUnderpassWest",-6.4,-20.4],["AmberUnderpassEast",8.4,-20.4],["AmberUnderRoot",1.6,-19.4],["AmberRainPool",9.6,6.55],["AmberHighLookout",-19.8,-15.3]]:
		var mark:=Marker3D.new()
		mark.name=p[0]
		mark.position=Vector3(p[1],height(p[1],p[2]),p[2])
		root.add_child(mark)
	quality(null,root,q)
	return root

static func quality(_app,parent:Node3D,q:int)->void:
	if not is_instance_valid(parent):return
	var root:=parent if parent.name==LAND else parent.get_node_or_null(NodePath(LAND)) as Node3D
	if not root:return
	var mat:=root.get_meta(&"amg_terrain_material") as ShaderMaterial
	if mat:mat.set_shader_parameter(&"fine_grain",q>0)
	for tile in root.get_children():
		if not tile is MeshInstance3D:continue
		tile.visible=q>=int(tile.get_meta(&"amg_minimum",0))
		tile.visibility_range_end=float(tile.get_meta(&"amg_visibility",0.))*(.86 if q==0 else 1.)
		tile.lod_bias=.36 if q==0 else (.75 if q==1 else 1.24)
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q==2 and bool(tile.get_meta(&"amg_shadows",false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func set_weather(parent:Node3D,wetness:float)->void:
	if not is_instance_valid(parent):return
	var root:=parent if parent.name==LAND else parent.get_node_or_null(NodePath(LAND)) as Node3D
	if not root:return
	var mat:=root.get_meta(&"amg_terrain_material",null) as ShaderMaterial
	if mat:mat.set_shader_parameter(&"damp",clampf(wetness,0.,1.))

## Generated field notes · tools/update_routes.py
const RING := [Vector2(-7,13), Vector2(6,13), Vector2(14,11), Vector2(23,7), Vector2(24,1), Vector2(21,-4), Vector2(20,-7), Vector2(18.5,-11), Vector2(20,-15), Vector2(23,-22), Vector2(20,-29), Vector2(14,-31), Vector2(6,-29), Vector2(1,-25), Vector2(-6,-26), Vector2(-14,-28), Vector2(-22,-24), Vector2(-24,-17), Vector2(-21,-11), Vector2(-21.5,-7), Vector2(-22.5,-4), Vector2(-23,-2), Vector2(-24,5), Vector2(-19,10)]
const ROUTES := {
	"entry_ritual":[[0,11.55],[0,9.34],[0,6.4],[0.1,4.4],[0.28,1.55],[-0.26,-3.2],[0,-8],[0,-9.6],[0,-11],[0,-13.6],[1.6,-15.6]],
	"west_south":[[0,6.4],[-2.2,6.1],[-4.8,5.6],[-8.75,5.22],[-13.65,5.15],[-15.6,4.9],[-15.6,3.8]],
	"west_east":[[0.1,1.3],[-2.45,1.3],[-4.7,1.12],[-7.6,1.2],[-10.2,1.3],[-11.45,1.3]],
	"west_elbow":[[-6,4],[-6,2.8],[-6.3,1.2],[-6.5,-2.5],[-8.4,-5.7],[-9.2,-7.4],[-13.5,-7.46],[-18.2,-7.7]],
	"west_join":[[-17.45,-5.48],[-17.45,-6.46],[-18.2,-7.7]],
	"central_crossing":[[0,1.3],[2.5,1.18],[5.16,1.38],[7.5,1.5],[10.8,1.5],[12.52,1.17],[14.2,1.04],[14.2,-1]],
	"upper_crossing":[[0,-3.28],[2.5,-3.3],[5.95,-3.18],[8.2,-3.2],[10.8,-3.2]],
	"orchard":[[0,8.1],[2.52,8.23],[4.92,8.76],[8.69,8.7],[12.85,8.29],[14.74,7.88],[15.18,7.32]],
	"east_link":[[5.95,-3.18],[6,0],[6.35,1.52],[6.14,4.67],[5.93,6.93],[5.7,8.65]],
	"pollen_spur":[[-6,4],[-6,5.54],[-5.4,7],[-5.4,9.25],[-8.78,9.28],[-12.6,9.1],[-13.1,6.29],[-13.65,5.15]],
	"terrace_approach":[[0,-8],[4.25,-8.55],[8.4,-8.78],[12.68,-8.77],[14.4,-8.72]],
	"royal_ridge":[[0,-8],[-3.4,-8.2],[-6.4,-8.3],[-9.2,-7.4]],
	"cascade_access":[[-9.2,-7.4],[-10.34,-10.2],[-11.45,-12.7],[-10.67,-15.18],[-10.1,-17.7],[-10.34,-19.67]],
	"cascade_ring":[[-10.34,-19.67],[-11.1,-18.48],[-13.69,-18.31],[-16.1,-18.48],[-17.47,-20.12],[-17.41,-21.6]],
	"resin_foothill":[[-10.34,-19.67],[-9.73,-21.72],[-9.55,-23.65],[-7.92,-24],[-5.25,-24.04],[-1.88,-23.78],[1.6,-23.7]],
	"grove_high":[[1.6,-23.7],[4.24,-24.3],[7.8,-24.57],[10.28,-24.03],[12.63,-23.65],[13.55,-23.8],[14.3,-22.8]],
	"grove_access":[[12.68,-8.77],[12.87,-10.55],[13.2,-12.16],[12.36,-14.5],[12.29,-17.27],[13.52,-19.5],[14.3,-22.8]],
	"underpass_w":[[-6.4,-8.3],[-6.4,-10.4],[-6.5,-13.55],[-6.32,-16.73],[-6.52,-19.47],[-6.4,-20.4]],
	"underpass_e":[[8.4,-8.78],[8.4,-10.4],[8.55,-13.36],[8.28,-16.63],[8.4,-19.43],[8.4,-20.4]],
	"underpass_floor":[[-6.4,-20.4],[-5.2,-20.17],[-3.4,-19.72],[-1.1,-19.58],[1.6,-19.4],[4.8,-19.75],[6.54,-20.25],[8.4,-20.4]],
	"span":[[1.6,-15.6],[1.6,-17.2],[1.6,-19.4],[1.6,-22],[1.6,-23.2],[1.6,-23.7]],
	"wet_banks":[[7.9,1.5],[7.8,3.4],[7.6,5.5],[7.84,7.51],[8.95,8.13],[10.85,7.93],[11.3,6.9],[11.5,5.66]],
	"western_view":[[-11.45,-12.7],[-13.43,-12.3],[-15.7,-12.8],[-18.05,-13.8],[-19.8,-15.3]],
}
