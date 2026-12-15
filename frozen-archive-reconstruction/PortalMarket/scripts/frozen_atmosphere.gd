extends Node3D
## Archive 05 • noctilucent tides.
##
## Installed once BELOW the disposable level. There are no global timers,
## cached textures, background loaders, overlays or changes to game state.
## Public, read-only weather cues for the sound and animation controllers:
##     storm, snow and shelter in [0,1], wind_speed in metres/s (east, south).
## shelter_at(p) works at remote sound sources too. The weather deck, the
## observatory stair and the open valley are outside. Station, wind lock,
## archive, great glacier and enclosed instrument cabin exclude precipitation
## by *flake position*, not just by camera position. Through an open door
## exterior flakes remain visible. seek(seconds) reproduces a weather phase.
const LOOKUP := "res://scripts/frozen_atmosphere_air.bin"
const SKY_PROGRAM := preload("res://scripts/frozen_atmosphere_nacre.gdshader")
const SNOW_PROGRAM := preload("res://scripts/frozen_atmosphere_dendrite.gdshader")
const DRIFT_PROGRAM := preload("res://scripts/frozen_atmosphere_drift.gdshader")
const KEY := &"FrozenAtmosphere"
const PERIOD := 288.0
const LIGHT := [&"basis",&"light_color",&"light_energy",&"light_specular",
	&"directional_shadow_mode",&"directional_shadow_max_distance",&"directional_shadow_split_1",
	&"directional_shadow_fade_start",&"shadow_bias",&"shadow_normal_bias",&"shadow_blur",&"shadow_opacity"]
const AIR := [&"sky",&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure",
	&"fog_enabled",&"fog_light_color",&"fog_density",&"fog_sky_affect",&"fog_sun_scatter"]
# x, z, half width, half depth; conservative eaves on the shelter thresholds.
const ROOFS := [
	Vector4(-15.,-1.40,6.01,4.52), Vector4(-15.,3.35,2.1,.78),
	Vector4(0.,-22.,6.38,6.62), Vector4(16.70,-7.50,6.03,8.71),
	Vector4(-12.40,-25.13,2.33,2.09)
]
const HEIGHTS := [4.5,3.8,8.4,14.0,6.0]
const COUNTS := [232,616,1080]
# Low drifting powder: seeded windward lips, not wall-to-wall camera fog.
# Start x/z, length, height. All trails finish outside the research shells.
const TAILS := [
	Vector4(-8.2,6.3,4.4,.46),Vector4(-1.28,5.05,3.10,.28),
	Vector4(3.92,7.36,5.8,.34),Vector4(-12.75,7.10,3.9,.45),
	Vector4(-6.48,-1.88,5.73,.46),Vector4(4.27,-1.95,4.35,.61),
	Vector4(-16.75,-10.71,6.53,.61),Vector4(-7.3,-10.1,3.91,.37),
	Vector4(-4.18,-15.08,4.32,.37),Vector4(2.17,-12.09,4.93,.62),
	Vector4(9.4,-20.56,6.41,.63),Vector4(-9.62,-24.29,2.85,.57),
	Vector4(-19.1,4.97,4.95,.44),Vector4(11.69,2.61,4.56,.68)
]

var storm := 0.0
var snow := 0.0
var shelter := 0.0
var wind_speed := Vector2.ZERO
var daylight := 0.0
var aurora := 1.0
var phase := 0.0
var _time := 0.0
var _since_update := 0.0
var _tier := 2
var _quiet := false
var _sun: DirectionalLight3D
var _cam: Camera3D
var _env: Environment
var _prior_sun := {}
var _prior_air := {}
var _sky: Sky
var _nacre: ShaderMaterial
var _meteo: Image
var _stream: ImageTexture
var _snow_material: ShaderMaterial
var _drift_material: ShaderMaterial
var _flakes: MultiMeshInstance3D
var _scud: MeshInstance3D

static func apply(app, q:int) -> void:
	if not is_instance_valid(app.level) or not is_instance_valid(app.sun) or not app.env: return
	if not app.level.has_node(NodePath(String(KEY))):
		var rig = new()
		rig.name = KEY
		if not rig._install(app):
			rig.free()
			return
		app.level.add_child(rig)
	app.level.get_node(NodePath(String(KEY))).set_quality(q)

static func _capture(obj:Object, fields:Array) -> Dictionary:
	var snapshot := {}
	for f in fields: snapshot[f] = obj.get(f)
	return snapshot

func _exit_tree() -> void:
	if is_instance_valid(_env) and _env.sky == _sky:
		for f in _prior_air: _env.set(f,_prior_air[f])
		if is_instance_valid(_sun):
			for f in _prior_sun: _sun.set(f,_prior_sun[f])

static func _texture(data:PackedByteArray, w:int, h:int, format:Image.Format, mips:bool) -> ImageTexture:
	var im := Image.create_from_data(w,h,false,format,data)
	if mips: im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _install(app) -> bool:
	var raw := FileAccess.get_file_as_bytes(LOOKUP)
	if raw.size() != 115712:
		push_error("Missing or incomplete ice weather tables")
		return false
	_sun = app.sun
	_cam = app.cam
	_env = app.env
	_quiet = app._held_quiet
	_prior_air = _capture(_env,AIR)
	_prior_sun = _capture(_sun,LIGHT)
	var air := _texture(raw.slice(0,73728),192,192,Image.FORMAT_RG8,true)
	var arc := _texture(raw.slice(73728,106496),2048,4,Image.FORMAT_RGBA8,false)
	var crystal := _texture(raw.slice(106496),96,96,Image.FORMAT_R8,true)
	_nacre = ShaderMaterial.new()
	_nacre.resource_name = "Nacre • the Janus magnetic oval"
	_nacre.shader = SKY_PROGRAM
	_nacre.set_shader_parameter(&"pressure",air)
	_nacre.set_shader_parameter(&"oval",arc)
	# Uniform changes invalidate Godot's convolved sky. Stream two RGBA
	# samples instead: no mipmaps, no per-frame allocation, 32 bytes/update.
	_meteo = Image.create(2,1,false,Image.FORMAT_RGBAF)
	_stream = ImageTexture.create_from_image(_meteo)
	_nacre.set_shader_parameter(&"forecast",_stream)
	_sky = Sky.new()
	_sky.radiance_size = Sky.RADIANCE_SIZE_32
	_sky.process_mode = Sky.PROCESS_MODE_QUALITY
	_sky.sky_material = _nacre
	_env.sky = _sky
	_make_flakes(crystal)
	_make_scud(app.world,air)
	return true

func set_quality(q:int) -> void:
	_tier = clampi(q,0,2)
	_env.sky = _sky
	_nacre.set_shader_parameter(&"tier",_tier)
	_flakes.multimesh.visible_instance_count = int(COUNTS[_tier]) if not _quiet else 96
	_scud.visible = _tier > 0 and not _quiet
	# The web governor owns shadow_enabled. Never turn its shadow map back on.
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if _tier>1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 25.0 if _tier>1 else 16.0
	_sun.directional_shadow_split_1 = .332
	_sun.directional_shadow_fade_start = .755
	_sun.shadow_opacity = .714
	_sun.shadow_bias = .067
	_sun.shadow_normal_bias = 1.16
	_sun.shadow_blur = 2.25
	_sun.light_specular = .279
	_env.fog_enabled = true
	_env.fog_sky_affect = .012
	_env.fog_sun_scatter = .022
	_env.tonemap_exposure = .937
	seek(_time)

static func shelter_at(p:Vector3) -> float:
	var sheltered := 0.0
	for i in ROOFS.size():
		var rect:Vector4 = ROOFS[i]
		var edge := maxf(absf(p.x-rect.x)-rect.z,absf(p.z-rect.y)-rect.w)
		if edge > .57 or p.y > HEIGHTS[i]+.27: continue
		var distance := maxf(edge,p.y-float(HEIGHTS[i]))
		sheltered = maxf(sheltered,1.-smoothstep(-.42,.51,distance))
	return sheltered

static func _pulse(t:float,a:float,b:float,c:float,d:float) -> float:
	return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))

func seek(seconds:float) -> void:
	_time = seconds
	phase = fposmod(_time,PERIOD)
	var t := phase
	# Clear view on arrival, veils, quiet snow, a short white squall, pale
	# sunrise and a low day, then a slow return to blue hour. No survival timer.
	storm = _pulse(t,103.,114.,119.,135.)
	daylight = _pulse(t,134.,169.,198.,236.)
	var blush := _pulse(t,118.,144.,152.,175.) + _pulse(t,188.,215.,222.,249.)
	aurora = 1.-_pulse(t,47.,108.,227.,274.)
	snow = clampf(.224 + .42*_pulse(t,48.,78.,128.,149.) + storm*.50
		- .217*_pulse(t,139.,165.,209.,241.) + .047*sin(t*.097),0.,1.)
	var gust := .32*sin(_time*.71)+.13*sin(_time*1.03)
	wind_speed = Vector2(.51+.74*gust+storm*3.92,.19+.23*gust+.98*storm)
	shelter = shelter_at(_cam.global_position) if is_instance_valid(_cam) and _cam.is_inside_tree() else 0.
	var y := .565-.18*daylight-.108*blush
	var ray := Vector3(.485,y,-1.).normalized()
	_meteo.set_pixel(0,0,Color(daylight,blush,aurora,storm))
	_meteo.set_pixel(1,0,Color(_time*(.17 if _quiet else 1.),snow,y,1.))
	_stream.update(_meteo)
	# Moon and low sun occupy the same vertical meridian. A single key and
	# the baked local lamps can blend without adding more shadow casters.
	_sun.basis = Basis.looking_at(-ray,Vector3.UP)
	_sun.light_color = Color("e7eafa").lerp(Color("ffebd4"),daylight).lerp(Color("ffbf92"),blush)
	_sun.light_energy = (.418+daylight*.106-storm*.205)*(1.-shelter*.49)
	_env.ambient_light_color = Color("c3cbda").lerp(Color("d5dce7"),daylight).lerp(Color("f1dfc4"),shelter*.86)
	_env.ambient_light_energy = .513+.036*daylight+.060*storm+.087*shelter
	_env.fog_light_color = Color("7e87a9").lerp(Color("94adc7"),daylight).lerp(Color("ad91a4"),blush*.63).lerp(Color("b7c8db"),storm*.84)
	_env.fog_density = (.0079+snow*.0014+storm*.0167)*(1.-.835*shelter)
	var state := Vector4(_time,snow,storm,daylight)
	_snow_material.set_shader_parameter(&"weather",state)
	if _scud.visible: _drift_material.set_shader_parameter(&"weather",state)

func _process(delta:float) -> void:
	if not is_instance_valid(_cam) or not _env or _env.sky != _sky: return
	_since_update += delta
	if _since_update < (.031 if _tier==0 or _quiet else .015): return
	seek(_time+_since_update)
	_since_update = 0.

func _make_flakes(crystal:ImageTexture) -> void:
	_snow_material = ShaderMaterial.new()
	_snow_material.shader = SNOW_PROGRAM
	_snow_material.resource_name = "Dendrites • advected in world space"
	_snow_material.set_shader_parameter(&"motion",.25 if _quiet else 1.)
	_snow_material.set_shader_parameter(&"flake",crystal)
	for i in ROOFS.size():
		_snow_material.set_shader_parameter("roof%d"%i,ROOFS[i])
	_flakes = MultiMeshInstance3D.new()
	_flakes.name = "Dendrites"
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = COUNTS[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 129056
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	mm.custom_aabb = AABB(Vector3(-37,-6,-43),Vector3(74,26,74))
	_flakes.multimesh = mm
	_flakes.material_override = _snow_material
	add_child(_flakes)

func _make_scud(world,air:ImageTexture) -> void:
	_drift_material = ShaderMaterial.new()
	_drift_material.shader = DRIFT_PROGRAM
	_drift_material.resource_name = "Lee-spill • local surface mist"
	_drift_material.set_shader_parameter(&"pressure",air)
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in TAILS.size():
		var row:Vector4 = TAILS[i]
		for k in 9:
			var u := float(k)*.125
			var x := row.x+row.z*u
			var z := row.y+row.z*u*.325
			var y:float = world.frozen_height(x,z)
			for side in 2:
				strip.set_uv(Vector2(u,float(side)))
				strip.set_uv2(Vector2(float(i)*.367,row.w))
				strip.add_vertex(Vector3(x,y-.04+row.w*float(side),z))
			if k == 0: continue
			var a := i*18+(k-1)*2
			for n in [a,a+1,a+3,a,a+3,a+2]: strip.add_index(n)
	_scud = MeshInstance3D.new()
	_scud.name = "WindwardPowder"
	_scud.mesh = strip.commit()
	_scud.material_override = _drift_material
	_scud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scud.extra_cull_margin = .5
	add_child(_scud)
