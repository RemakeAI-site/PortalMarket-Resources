extends RefCounted

# Lumoria's matte finishes. No preloads: the forest pack is mounted on demand.
# The shared cache holds weak references only, so leaving the level also drops
# these materials and any texture that isn't already in the game's own cache.
const MAP_ROOT := "res://portal_surfaces/textures/"
const ROCK := MAP_ROOT + "chronos_rock/Rock030_1K-JPG_Color.jpg"
const SOIL := MAP_ROOT + "lumoria_ground/Ground037_1K-JPG_Color.jpg"
const CLOUD := MAP_ROOT + "field_finish/stone_tone.png"
const CLEAVAGE := MAP_ROOT + "field_finish/ice_tone.png"
const FIBRE := MAP_ROOT + "field_finish/wood_tone.png"
const SATIN := MAP_ROOT + "field_finish/metal_tone.png"
const SWATCH := {
	"terrain": "46704c", "trail": "c89a5c", "stone": "708079",
	"wet_rock": "476160", "bark": "88543b", "bark_uv": "88543b",
	"wood": "a27345", "metal": "c49752", "leaf": "51914f",
}
static var _pool: Dictionary = {}
static var _quality := 2

# COLOR.rgb is the artist's sRGB base, not a second multiplicative tint.
# UV and UV2 are only needed for painted terrain or the curved-trunk variant.
static func terrain() -> Material: return _finish("terrain")
static func trail() -> Material: return _finish("trail")
static func stone() -> Material: return _finish("stone")
static func wet_rock() -> Material: return _finish("wet_rock")
static func bark() -> Material: return _finish("bark")
static func bark_uv() -> Material: return _finish("bark_uv")
static func wood() -> Material: return _finish("wood")
static func metal() -> Material: return _finish("metal")
static func leaf() -> Material: return _finish("leaf")

static func tinted(kind: String, tint: Color) -> Material:
	return _finish(kind, tint)

static func set_quality(q: int) -> void:
	_quality = clampi(q, 0, 2)
	for key: String in _pool.keys():
		var m := _pool[key].get_ref() as ShaderMaterial
		if m:
			m.set_shader_parameter(&"grade", _quality)
		else:
			_pool.erase(key)

static func _finish(kind: String, tint: Color = Color.TRANSPARENT) -> Material:
	if not SWATCH.has(kind):
		push_warning("Unknown Lumoria finish: " + kind)
		kind = "stone"
	var key := kind + "/" + tint.to_html()
	if _pool.has(key):
		var prior := _pool[key].get_ref() as Material
		if prior: return prior
	var painted := tint.a == 0.0
	var dye := Color(SWATCH[kind]) if painted else tint
	var ground := kind in ["terrain", "trail"]
	var directory: String = new().get_script().resource_path.get_base_dir()
	var path := directory.path_join("lum_surface_ground.gdshader" if ground else "lum_surface.gdshader")
	var program := load(path) as Shader
	var main_map := SOIL
	var detail_map := ROCK
	var mode := 0
	match kind:
		"stone", "wet_rock":
			main_map = ROCK
			detail_map = CLEAVAGE
		"bark", "bark_uv":
			main_map = directory.path_join("lum_surface_bark.gd")
			detail_map = FIBRE
			mode = 1 if kind == "bark" else 2
		"wood":
			main_map = FIBRE
			detail_map = CLOUD
			mode = 3
		"metal":
			main_map = SATIN
			detail_map = CLOUD
			mode = 4
		"leaf":
			main_map = CLOUD
			detail_map = CLEAVAGE
			mode = 5
	# A stripped-down developer scene may not mount any expedition archives.
	# In that case do not retain a missing-texture placeholder in the cache.
	if not program or not ResourceLoader.exists(main_map) or not ResourceLoader.exists(detail_map) or not ResourceLoader.exists(CLOUD):
		var flat := StandardMaterial3D.new()
		flat.albedo_color = Color.WHITE if painted else dye
		flat.vertex_color_use_as_albedo = painted
		flat.cull_mode = BaseMaterial3D.CULL_DISABLED
		flat.roughness = 0.84
		return flat
	var m := ShaderMaterial.new()
	m.resource_name = "Lumoria / " + key
	m.shader = program
	m.set_shader_parameter(&"base", Vector3(dye.r, dye.g, dye.b))
	m.set_shader_parameter(&"painted", painted)
	m.set_shader_parameter(&"grade", _quality)
	if mode in [1, 2]:
		m.set_shader_parameter(&"grain", load(main_map).texture())
	else:
		m.set_shader_parameter(&"grain", load(main_map))
	m.set_shader_parameter(&"detail", load(detail_map))
	m.set_shader_parameter(&"cloud", load(CLOUD))
	if ground:
		m.set_shader_parameter(&"trail_only", kind == "trail")
	else:
		m.set_shader_parameter(&"kind", mode)
		m.set_shader_parameter(&"saturated", kind == "wet_rock")
	_pool[key] = weakref(m)
	return m
