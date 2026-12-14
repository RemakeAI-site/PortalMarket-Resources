extends RefCounted

## Кубариум · Silica Range at the change of shift. Only the existing
## directional source casts shadows. No volumetrics, filters or _process.
const LENS = preload("res://scripts/cub_light_lens.gdshader")
const WEATHER := "res://scripts/cub_light_clouds.bin"
const SOURCE := Vector3(-.354,.406,-.841)
const KEY := &"cubarium_steel_dawn"
const SUN_FIELDS := [&"basis",&"light_color",&"light_energy",&"light_specular",
	&"directional_shadow_mode",&"directional_shadow_max_distance",&"directional_shadow_split_1",
	&"directional_shadow_fade_start",&"shadow_bias",&"shadow_normal_bias",&"shadow_blur",&"shadow_opacity"]
const ENV_FIELDS := [&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure",
	&"fog_enabled",&"fog_light_color",&"fog_density",&"fog_sky_affect",&"fog_sun_scatter"]

static func _capture(obj:Object, fields:Array) -> Dictionary:
	var snapshot := {}
	for key in fields: snapshot[key] = obj.get(key)
	return snapshot

static func _restore(sun:DirectionalLight3D, env:Environment, sky:Sky, prior:Material, light:Dictionary, air:Dictionary) -> void:
	if is_instance_valid(sun):
		for prop in light: sun.set(prop,light[prop])
	if is_instance_valid(env):
		for prop in air: env.set(prop,air[prop])
	if is_instance_valid(sky): sky.sky_material = prior

static func _clouds() -> ImageTexture:
	var data := FileAccess.get_file_as_bytes(WEATHER)
	if data.size() != 128*128: return null
	var air := Image.create_from_data(128,128,false,Image.FORMAT_R8,data)
	air.generate_mipmaps()
	return ImageTexture.create_from_image(air)

static func _lamp(holder:Node3D, label:String, p:Vector3, shade:Color, power:float, reach:float) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = label
	lamp.position = p
	lamp.light_color = shade
	lamp.light_energy = power
	lamp.light_specular = .193
	lamp.omni_attenuation = 1.16
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 9.
	lamp.distance_fade_length = 4.
	holder.add_child(lamp)

static func attach(app, root:Node3D, q:int) -> void:
	if not is_instance_valid(root) or not is_instance_valid(app.sun) or not app.env or not app.env.sky: return
	if not root.has_meta(KEY):
		var sun:DirectionalLight3D = app.sun
		var env:Environment = app.env
		# Save the material itself, not its colour settings: any other portal
		# or the title can have installed a procedural or custom sky.
		root.tree_exiting.connect(_restore.bind(sun,env,env.sky,env.sky.sky_material,
			_capture(sun,SUN_FIELDS),_capture(env,ENV_FIELDS)),CONNECT_ONE_SHOT)
		var sky := ShaderMaterial.new()
		sky.resource_name = "Cubarium / Silica Range"
		sky.shader = LENS
		sky.set_shader_parameter(&"source",SOURCE.normalized())
		sky.set_shader_parameter(&"clouds",_clouds())
		root.set_meta(KEY,sky)
		var group := Node3D.new()
		group.name = "HighPass"
		root.add_child(group)
		var frame = new()
		frame._ropeway(group)
		# Warm pools just below the caged lamps on Shaft 02 and its crane.
		_lamp(group,"Shaft",Vector3(-7.55,.58,-24.02),Color("ffb365"),2.01,4.24)
		_lamp(group,"Gantry",Vector3(18.47,3.76,.81),Color("ffae62"),2.34,5.6)
	quality(app,root,q)

static func quality(app, root:Node3D, q:int) -> void:
	if not is_instance_valid(root) or not root.has_meta(KEY): return
	if not is_instance_valid(app.sun) or not app.env or not app.env.sky: return
	var sun:DirectionalLight3D = app.sun
	var env:Environment = app.env
	var sky := root.get_meta(KEY) as ShaderMaterial
	sky.set_shader_parameter(&"tier",clampi(q,0,2))
	if env.sky.sky_material != sky: env.sky.sky_material = sky
	var shade := q>0 and sun.shadow_enabled
	sun.basis = Basis.looking_at(-SOURCE.normalized(),Vector3.UP)
	sun.light_color = Color("ffe6bb")
	sun.light_energy = .914 if shade else .873
	sun.light_specular = .249
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q>1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 24. if q>1 else 16.
	sun.directional_shadow_split_1 = .338
	sun.directional_shadow_fade_start = .746
	sun.shadow_bias = .069
	sun.shadow_normal_bias = 1.13
	sun.shadow_blur = 2.74
	sun.shadow_opacity = .72
	env.ambient_light_color = Color("bdd4ed")
	env.ambient_light_energy = .62 if shade else .60
	env.tonemap_exposure = .95
	env.fog_enabled = true
	env.fog_light_color = Color("728ca9")
	env.fog_density = .01358
	env.fog_sky_affect = .042
	env.fog_sun_scatter = .067
	root.get_node("HighPass/Shaft").visible = q>0
	root.get_node("HighPass/Gantry").visible = q>1

# Three headframes and an ore ropeway beyond the upper quarry lip. The
# supports continue down into the actual ridge; no yaw-facing billboards,
# collision, shadows, or individual nodes for girders. One unlit surface.
const U := Vector3.UP
const STEEL := Color("172337")
const IRON := Color("2a3444")
const OXIDE := Color("88523f")
const LIGHT := Color("ffac56")
var _pts := PackedVector3Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ink:Color) -> void:
	var j := _pts.size()
	_pts.append(a)
	_pts.append(b)
	_pts.append(c)
	_pts.append(d)
	for i in 4: _cols.append(ink)
	for k:int in [0,1,2,2,3,0]: _idx.append(j+k)

func _truss(a:Vector3,b:Vector3,r:float,h:float,ink:Color,caps:=false) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(U if absf(axis.y)<.98 else Vector3.FORWARD).normalized()
	var y := x.cross(axis)*h*.5
	x *= r*.5
	_face(a+x-y,a+x+y,b+x+y,b+x-y,ink)
	_face(a-x-y,a-x+y,b-x+y,b-x-y,ink)
	_face(a+x-y,a-x-y,b-x-y,b+x-y,ink.darkened(.17))
	_face(a+x+y,a-x+y,b-x+y,b+x+y,ink.lightened(.045))
	if caps:
		_face(a+x-y,a+x+y,a-x+y,a-x-y,ink)
		_face(b+x-y,b+x+y,b-x+y,b-x-y,ink)

func _tower(p:Vector3,t:Vector3,j:int) -> void:
	var n := t.cross(U)
	var crown := p-U*.64
	for side:float in [-1.,1.]:
		var a := crown+t*side*1.04
		var b := crown+t*side*2.31-U*15.3
		_truss(a,b,.411,.421,STEEL)
		_truss(a+n*.38,b+n*1.93,.222,.25,IRON)
		_truss(a+n*.38,crown,.239,.29,STEEL)
		for k in 4:
			var c := a.lerp(b,k*.25)
			var d := a.lerp(b,k*.25+.25)
			var across := d-t*side*(2.08+(k+1)*.635)
			_truss(c,across,.168,.17,IRON)
			if side>0.: _truss(d,across,.28,.284,STEEL)
	_truss(crown-t*2.31,crown+t*2.31,1.56,.425,IRON,true)
	_truss(p-t*1.97,p+t*1.97,1.14,.287,OXIDE,true)
	for k:float in [-1.,0.,1.]:
		var top := p+t*k*1.59
		_truss(top-U*.477,top+U*.35,.43,.48,STEEL,true)
	if j==1:
		_truss(p+U*.91-t*1.87,p+U*.91+t*1.87,1.66,1.272,STEEL,true)
		_truss(p+U*1.63-t*2.06,p+U*1.63+t*2.06,1.84,.216,OXIDE,true)
		for i in 4:
			var w := p+t*(i-1.5)*.788+U*.998+n*.864
			_truss(w-t*.274,w+t*.274,.08,.54,LIGHT if i!=1 else IRON,true)
		var pin := p+U*1.72+t*1.42
		_truss(pin,pin+U*1.64,.217,.217,STEEL,true)
		_truss(pin+U*1.64,pin+U*1.91,.331,.331,LIGHT,true)

func _span(a:Vector3,b:Vector3,j:int) -> void:
	var t := (b-a).normalized()
	t.y = 0.
	t = t.normalized()
	var last := a
	for i in range(1,13):
		var k := i/12.
		var p := a.lerp(b,k)-U*(k-k*k)*8.71
		_truss(last,p,.177,.177,STEEL)
		last = p
		if i!=(7 if j==0 else 8): continue
		_truss(p-t*.389,p+t*.389,.49,.33,STEEL,true)
		var c := p-U*1.57
		for side:float in [-1.,1.]:
			_truss(p+side*t*.212,c+side*t*.65+U*.379,.187,.184,STEEL)
		_truss(c-t*.77,c+t*.77,1.01,.929,OXIDE,true)
		_truss(c+U*.386-t*.87,c+U*.386+t*.87,1.14,.23,IRON,true)
		_truss(c-U*.519-t*.609,c-U*.519+t*.609,.932,.24,STEEL,true)

func _ropeway(parent:Node3D) -> void:
	var pins := [Vector3(-14.6,22.4,-49.0),Vector3(14.1,23.1,-48.3),Vector3(40.9,21.5,-24.3)]
	for j in 3:
		var t:Vector3 = pins[mini(2,j+1)]-pins[maxi(0,j-1)]
		t.y = 0.
		_tower(pins[j],t.normalized(),j)
		if j>0: _span(pins[j-1],pins[j],j-1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pts
	arrays[Mesh.ARRAY_COLOR] = _cols
	arrays[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line := MeshInstance3D.new()
	line.name = "OreRopeway"
	line.mesh = mesh
	line.material_override = mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(line)
