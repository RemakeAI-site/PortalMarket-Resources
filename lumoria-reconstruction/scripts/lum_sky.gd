extends RefCounted

## The cold shade under a beech crown and the honey-coloured light beyond it.
## One existing light, no overlays, transparent planes or animated sky probes.
const VAULT = preload("res://scripts/lum_sky_vault.gdshader")
const VELLUM := "res://scripts/lum_sky_vellum.bin"
const CANOPY := "res://scripts/lum_sky_canopy.bin"
# Also used by leaf transmission and the directional bake, in world space.
const SOURCE := Vector3(-.524,.439,-.730)
const MOUNT := &"lumoria_afternoon"
const SUN_FIELDS := [&"basis",&"light_color",&"light_energy",&"light_specular",
	&"directional_shadow_mode",&"directional_shadow_max_distance",&"directional_shadow_split_1",
	&"directional_shadow_fade_start",&"shadow_bias",&"shadow_normal_bias",&"shadow_blur",&"shadow_opacity"]
const SKY_FIELDS := [&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure",
	&"fog_enabled",&"fog_light_color",&"fog_density",&"fog_sky_affect",&"fog_sun_scatter"]

static func _capture(obj:Object, fields:Array) -> Dictionary:
	var data := {}
	for key in fields: data[key] = obj.get(key)
	return data

static func _restore(sun:DirectionalLight3D, env:Environment, sky:Sky, prior:Material, key:Dictionary, air:Dictionary) -> void:
	if is_instance_valid(sun):
		for prop in key: sun.set(prop,key[prop])
	if is_instance_valid(env):
		for prop in air: env.set(prop,air[prop])
	if is_instance_valid(sky): sky.sky_material = prior

# Two mip chains created once per level; no generation on WebAssembly,
# material polling, global textures or lingering resources in the shop.
# Vellum is a seamless, seed-71308 five-octave fBm weather field.
static func _sheet(path:String, width:int, height:int) -> ImageTexture:
	if not FileAccess.file_exists(path): return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() != width*height: return null
	var sheet := Image.create_from_data(width,height,false,Image.FORMAT_R8,bytes)
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

static func _canopy(level:Node3D) -> void:
	# Orthographic sunlight bake of Windwood's curved branch and leaf meshes.
	# Every texel was projected from its actual watershed triangle, including
	# slope, penumbra and openings in the leaf tissue. The same 12 samples/m
	# cover the whole clearing, even with live shadows off in fast mode.
	var soil := level.get_node_or_null("LumoriaWatershed") as MeshInstance3D
	if not soil: return
	var earth := soil.material_override as ShaderMaterial
	if not earth or not earth.shader or not earth.shader.code.contains("sampler2D canopy"): return
	var mask := _sheet(CANOPY,576,552)
	if mask: earth.set_shader_parameter(&"canopy",mask)

static func attach(app, root:Node3D, q:int) -> void:
	if not is_instance_valid(root) or not is_instance_valid(app.sun) or not app.env or not app.env.sky: return
	if not root.has_meta(MOUNT):
		var sun:DirectionalLight3D = app.sun
		var env:Environment = app.env
		# Both resources are shared with the shop and all other worlds.
		root.tree_exiting.connect(_restore.bind(sun,env,env.sky,env.sky.sky_material,
			_capture(sun,SUN_FIELDS),_capture(env,SKY_FIELDS)),CONNECT_ONE_SHOT)
		var m := ShaderMaterial.new()
		m.resource_name = "Lumoria / Late sunlight over the saddle"
		m.shader = VAULT
		m.set_shader_parameter(&"orb",SOURCE.normalized())
		m.set_shader_parameter(&"vellum",_sheet(VELLUM,128,128))
		root.set_meta(MOUNT,m)
		_canopy(app.level)
	quality(app,root,q)

static func quality(app, root:Node3D, q:int) -> void:
	if not is_instance_valid(root) or not root.has_meta(MOUNT): return
	if not is_instance_valid(app.sun) or not app.env or not app.env.sky: return
	var sun:DirectionalLight3D = app.sun
	var env:Environment = app.env
	var m := root.get_meta(MOUNT) as ShaderMaterial
	m.set_shader_parameter(&"tier",clampi(q,0,2))
	if env.sky.sky_material != m: env.sky.sky_material = m
	var shadows := q>0 and sun.shadow_enabled
	sun.basis = Basis.looking_at(-SOURCE.normalized(),Vector3.UP)
	sun.light_color = Color("ffdb9a")
	sun.light_energy = .960 if shadows else .976
	sun.light_specular = .228
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q>1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0 if q>1 else 17.0
	sun.directional_shadow_split_1 = .316
	sun.directional_shadow_fade_start = .755
	sun.shadow_bias = .067
	sun.shadow_normal_bias = 1.21
	sun.shadow_blur = 3.04
	sun.shadow_opacity = .68
	env.ambient_light_color = Color("a2cacf")
	env.ambient_light_energy = .540 if shadows else .579
	env.tonemap_exposure = .938
	env.fog_enabled = true
	env.fog_light_color = Color("6a908a")
	env.fog_density = .0139
	env.fog_sky_affect = .065
	env.fog_sun_scatter = .164
