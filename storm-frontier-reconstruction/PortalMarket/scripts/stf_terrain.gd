extends RefCounted
## Грозовой Предел / Ступени Ветра. Only in the ID8 expedition pack.
## Chart spacing is 50 cm except where precise levelling protects a gauge
## or a landing. The triangles and the four metre marks are baked together.
const CHART := "res://scripts/stf_terrain_chart.bin"
const RELIEF := "res://scripts/stf_terrain_cuesta.res"
const SURFACE := "res://scripts/stf_terrain.gdshader"
const STONE := "res://scripts/stf_terrain_stone.bin"
const LEFT := -25.0
const TOP := -32.75
const NX := 101
const NZ := 94
const LAND := &"StormCuesta"
const CAVE := Vector2(17.7,-22.3)
static var _h := PackedFloat32Array()

static func _read() -> void:
	_h = FileAccess.get_file_as_bytes(CHART).to_float32_array()
	if _h.size() != NX * NZ:
		push_error("Missing or corrupt Storm Frontier survey: " + CHART)
		_h.resize(NX*NZ)
		_h.fill(0.)

static func _column(i: int) -> float:
	match i:
		24: return -13.1
		35: return -7.7
		68: return 9.2
		71: return 10.45
	return LEFT + float(i) * .5

static func height(x: float,z: float) -> float:
	if not is_finite(x) or not is_finite(z): return -24.
	if x < LEFT or x > 25. or z < TOP or z > 13.75: return -24.
	# The unsupported portions of this incision are not places for decals,
	# survey pickups or restored player feet. Paths owns the central deck.
	if absf(x)<4.5 and absf(z)<3.25: return 0. if absf(x)<=1.5 else -24.
	if _h.size() != NX*NZ: _read()
	var i := mini(floori((x-LEFT)*2.),NX-2)
	if x<_column(i): i-=1
	elif x>_column(i+1) and i<NX-2: i+=1
	var u := (x-_column(i))/(_column(i+1)-_column(i))
	var v := (z-TOP)*2.
	var j := mini(floori(v),NZ-2)
	var k := j*NX+i
	v-=j
	# Match the SW-NE split in both the rasterized mesh and collision soup.
	if u+v<=1.:
		return _h[k]*(1.-u-v)+_h[k+1]*u+_h[k+NX]*v
	return _h[k+NX+1]*(u+v-1.)+_h[k+NX]*(1.-u)+_h[k+1]*(1.-v)

static func safe_spawn(foot: Vector3) -> bool:
	# CharacterBody3D has a 0.246 m radius. The root also checks the
	# fixed outline and migrates pre-reconstruction saves on first entry.
	if not foot.is_finite() or foot.y < -3.55 or foot.y > 14.5: return false
	var x := absf(foot.x)
	if x > 1.24 and x < 4.77 and absf(foot.z) < 3.52: return false
	return height(foot.x,foot.z)>-4.

static func _pbr() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "STF | rain-scoured tholeiite, iron oxide and celadon"
	mat.shader = load(SURFACE)
	var bytes := FileAccess.get_file_as_bytes(STONE)
	if bytes.size()==256*256*4:
		var texture := Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,bytes)
		texture.generate_mipmaps()
		mat.set_shader_parameter(&"striations",ImageTexture.create_from_image(texture))
	else:
		push_error("Invalid Storm Frontier stone map")
	return mat

static func build(_a,root: Node3D,q: int) -> void:
	if not is_instance_valid(root) or root.has_node(NodePath(LAND)): return
	if _h.size()!=NX*NZ: _read()
	var kit := load(RELIEF) as Resource
	if not kit or not kit.has_meta(&"faces"):
		push_error("Storm Frontier relief not available")
		return
	var group := Node3D.new()
	group.name=LAND
	root.add_child(group)
	var surface := _pbr()
	root.set_meta(&"stf_terrain_material",surface)
	for rock: ArrayMesh in kit.get_meta(&"faces"):
		var tile := MeshInstance3D.new()
		tile.mesh=rock
		tile.material_override=surface
		tile.name=rock.resource_name
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(tile)
	# Exact static walking tris. The vault shell is separate: the floor
	# continues unbroken below its two arches. No collider on bridge air.
	var shapes: Dictionary = kit.get_meta(&"shapes")
	for name: String in shapes:
		var body := StaticBody3D.new()
		body.name=name
		body.collision_layer=1
		body.collision_mask=0
		group.add_child(body)
		var hull := CollisionShape3D.new()
		hull.shape=shapes[name]
		body.add_child(hull)
	# Cable parapets sit at each of the *six* exposed runs, never across
	# the two boarding edges. No seams wide enough to fall through.
	var edge := StaticBody3D.new()
	edge.name="StormRiftFender"
	edge.collision_layer=1
	edge.collision_mask=0
	group.add_child(edge)
	for s: float in [-1.,1.]:
		_guard(edge,Vector3(4.5*s,.71,0.),Vector3(.126,1.52,6.56))
		for t: float in [-1.,1.]:
			_guard(edge,Vector3(3.*s,.71,3.25*t),Vector3(3.045,1.52,.126))
	var marker := Marker3D.new()
	marker.name="StormMineralCave"
	marker.position=Vector3(CAVE.x,height(CAVE.x,CAVE.y),CAVE.y)
	group.add_child(marker)
	quality(null,root,q)

static func _guard(parent: Node3D,center: Vector3,span: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size=span
	var post := CollisionShape3D.new()
	post.shape=shape
	post.position=center
	parent.add_child(post)

static func quality(_a,root: Node3D,q: int) -> void:
	if not is_instance_valid(root): return
	var land := root.get_node_or_null(NodePath(LAND))
	if not land: return
	var mat := root.get_meta(&"stf_terrain_material",null) as ShaderMaterial
	if mat: mat.set_shader_parameter(&"fine",q>0)
	var level := clampi(q,0,2)
	for node in land.get_children():
		if node is MeshInstance3D:
			var id := String(node.name)
			node.lod_bias=[.31,.64,1.08][level]
			if id.begins_with("Scree"):
				node.visibility_range_end=[8.,14.,21.][level]
				node.visibility_range_end_margin=1.3
			elif id.begins_with("Dike"):
				node.visibility_range_end=[13.,23.,33.][level]
				node.visibility_range_end_margin=1.5
			elif id=="CaveChalcedony":
				node.visibility_range_end=[8.5,13.5,18.][level]
				node.visibility_range_end_margin=1.5
			elif id.begins_with("Rift"):
				node.visibility_range_end=[13.,19.,25.][level]
				node.visibility_range_end_margin=1.5
