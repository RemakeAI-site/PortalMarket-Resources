extends RefCounted

## Хронос / Накануне равноденствия.
## One shared directional source. The floor-height offsets below are the
## authored levels of the gallery (+.65), quarter (-.65) and archive (+1.35).
const KEY := &"chronos_equinox"
const SOURCE := Vector3(-.503,.393,-.836)
const DOME := preload("res://scripts/chr_light_dome.gdshader")
const WEATHER := "res://scripts/chr_light_cirrus.bin"
const SUN_FIELDS := [&"basis",&"light_color",&"light_energy",&"light_specular",
	&"directional_shadow_mode",&"directional_shadow_max_distance",&"directional_shadow_split_1",
	&"directional_shadow_fade_start",&"shadow_bias",&"shadow_normal_bias",&"shadow_blur",&"shadow_opacity"]
const ENV_FIELDS := [&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure",
	&"fog_enabled",&"fog_light_color",&"fog_density",&"fog_sky_affect",&"fog_sun_scatter"]

# name, centre, glass, energy, radius, lowest tier. No meshes, shadow maps
# or particles. The two eastern lights belong to separate workshop facades.
const FIXTURES := [
	[&"Heart",Vector3(.0,3.59,-11.8),"6de7ff",1.63,5.75,1],
	[&"West",Vector3(-6.5,1.81,-18.5),"62e5d7",1.14,3.31,1],
	[&"East",Vector3(6.5,1.81,-18.5),"ff9980",1.21,3.31,1],
	[&"Regulator",Vector3(-17.85,4.92,-.15),"ffbc72",3.15,6.51,1],
	[&"Bench",Vector3(20.885,1.73,1.485),"ffc276",1.49,3.82,1],
	[&"Sundial",Vector3(17.56,1.54,-1.69),"ffae64",1.52,3.56,2],
	[&"Orrery",Vector3(-8.1,3.53,-24.12),"7cdff9",1.13,4.51,2],
	[&"Vault",Vector3(9.14,3.92,-24.14),"ffbe74",1.34,4.73,2]
]

static func _capture(obj:Object,fields:Array) -> Dictionary:
	var snapshot := {}
	for key in fields: snapshot[key] = obj.get(key)
	return snapshot

static func _restore(sun:DirectionalLight3D,env:Environment,sky:Sky,prior:Material,light:Dictionary,air:Dictionary) -> void:
	if is_instance_valid(sun):
		for prop in light: sun.set(prop,light[prop])
	if is_instance_valid(env):
		for prop in air: env.set(prop,air[prop])
	if is_instance_valid(sky): sky.sky_material = prior

static func _cirrus() -> ImageTexture:
	var data := FileAccess.get_file_as_bytes(WEATHER)
	if data.size() != 128*128: return null
	var air := Image.create_from_data(128,128,false,Image.FORMAT_R8,data)
	air.generate_mipmaps()
	return ImageTexture.create_from_image(air)

static func attach(app,root:Node3D,q:int) -> void:
	if not is_instance_valid(root) or not is_instance_valid(app.sun) or not app.env or not app.env.sky: return
	if not root.has_meta(KEY):
		var sun:DirectionalLight3D = app.sun
		var env:Environment = app.env
		# Snapshot now, before installing the sky. The shared Environment
		# and the previous sky resource must survive a portal or title exit.
		root.tree_exiting.connect(_restore.bind(sun,env,env.sky,env.sky.sky_material,
			_capture(sun,SUN_FIELDS),_capture(env,ENV_FIELDS)),CONNECT_ONE_SHOT)
		var sky := ShaderMaterial.new()
		sky.resource_name = "Chronos / Equinox"
		sky.shader = DOME
		sky.set_shader_parameter(&"source",SOURCE.normalized())
		sky.set_shader_parameter(&"cirrus",_cirrus())
		root.set_meta(KEY,sky)
		var rig := Node3D.new()
		rig.name = &"Equinox"
		root.add_child(rig)
		for f in FIXTURES:
			var lamp := OmniLight3D.new()
			lamp.name = f[0]
			lamp.position = f[1]
			lamp.light_color = Color(f[2])
			lamp.light_energy = f[3]
			lamp.omni_range = f[4]
			lamp.light_specular = .19
			lamp.omni_attenuation = 1.18
			lamp.shadow_enabled = false
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 7.5
			lamp.distance_fade_length = 4.
			rig.add_child(lamp)
	quality(app,root,q)

# R09 supplies the same normalized local alignment as the jewel. Never touch
# TIME, game progress, the shared grade or the sky's cached radiance map.
static func resonance(root:Node3D,phase:float) -> void:
	if not is_instance_valid(root): return
	var rig := root.get_node_or_null("Equinox")
	if not rig or not rig.get_child(0).visible: return
	var t := smoothstep(0.,1.,phase)
	if absf(float(rig.get_meta(&"alignment",-1.))-t)<.003: return
	rig.set_meta(&"alignment",t)
	for i in 3:
		var lamp := rig.get_child(i) as OmniLight3D
		lamp.light_energy = float(FIXTURES[i][3])*(1.+.39*t)
		lamp.light_color = Color(FIXTURES[i][2]).lerp(Color("ffd992"),t*(1. if i==0 else .58))

static func quality(app,root:Node3D,q:int) -> void:
	if not is_instance_valid(root) or not root.has_meta(KEY): return
	if not is_instance_valid(app.sun) or not app.env or not app.env.sky: return
	var sun:DirectionalLight3D = app.sun
	var env:Environment = app.env
	var sky := root.get_meta(KEY) as ShaderMaterial
	q = clampi(q,0,2)
	if sky.get_shader_parameter(&"tier") != q: sky.set_shader_parameter(&"tier",q)
	if env.sky.sky_material != sky: env.sky.sky_material = sky
	var shade := q>0 and sun.shadow_enabled
	sun.basis = Basis.looking_at(-SOURCE.normalized(),Vector3.UP)
	sun.light_color = Color("ffdbab")
	sun.light_energy = .873 if shade else .758
	sun.light_specular = .226
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q>1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 23.5 if q>1 else 16.5
	sun.directional_shadow_split_1 = .344
	sun.directional_shadow_fade_start = .755
	sun.shadow_bias = .067
	sun.shadow_normal_bias = 1.14
	sun.shadow_blur = 2.46
	sun.shadow_opacity = .735
	env.ambient_light_color = Color("baccfd")
	env.ambient_light_energy = .67 if shade else .643
	env.tonemap_exposure = .965
	env.fog_enabled = true
	env.fog_light_color = Color("7579a6")
	env.fog_density = .0107
	env.fog_sky_affect = .041
	env.fog_sun_scatter = .055
	var rig := root.get_node("Equinox")
	for i in FIXTURES.size():
		var lamp := rig.get_child(i) as OmniLight3D
		lamp.visible = q>=int(FIXTURES[i][5])
		lamp.distance_fade_begin = 7.5 if q>1 else 5.2
