extends RefCounted

## Кубариум · fracture, mineral and quarry finishes. The only new sample
## field is local to the expedition pack. References to the live materials
## and their RG8 sheet are weak; returning to the shop releases the surfaces.
const FIELD := "res://portal_surfaces/textures/field_finish/"
const RELIEF := "res://scripts/cub_finish_breccia.bin"
const PROGRAM := "res://scripts/cub_finish_shale.gdshader"
const SWATCH := {
	"terrain":Color("596b79"), "stone":Color("5b6475"), "steel":Color("606e7f"),
	"copper":Color("ad744b"), "wood":Color("855538")
}
static var _tier := 2
static var _pool := {}
static var _relief: WeakRef

static func terrain() -> Material: return _make("terrain")
static func stone() -> Material: return _make("stone")
static func steel() -> Material: return _make("steel",SWATCH["steel"])
static func copper() -> Material: return _make("copper",SWATCH["copper"])
static func wood() -> Material: return _make("wood",SWATCH["wood"])
static func tinted(kind: String, tone: Color) -> Material:
	return _make(kind if SWATCH.has(kind) else "stone",tone)

static func set_quality(q: int) -> void:
	_tier = clampi(q,0,2)
	for key: String in _pool.keys():
		var m: Material = _pool[key].get_ref()
		if not m: _pool.erase(key)
		elif m is ShaderMaterial: m.set_shader_parameter(&"grade",_tier)
		elif m is StandardMaterial3D: m.normal_enabled = _tier > 0 and m.normal_texture != null

# Periodic, offline fracture field. R: eroded plates and recessed faults;
# G: the sunward faces and dark lips of the individual angular rock chips.
# Both are scalar fields around .5, not colour channels or tangent normals.
static func aggregate() -> Texture2D:
	if _relief:
		var old := _relief.get_ref() as Texture2D
		if old: return old
	if not FileAccess.file_exists(RELIEF): return null
	var bytes := FileAccess.get_file_as_bytes(RELIEF)
	if bytes.size()!=256*256*2: return null
	var img := Image.create_from_data(256,256,false,Image.FORMAT_RG8,bytes)
	if img.generate_mipmaps()!=OK: return null
	var field := ImageTexture.create_from_image(img)
	field.resource_name = "Cubarium / Bedding and breccia"
	_relief = weakref(field)
	return field

static func _make(kind: String, tone: Color = Color.TRANSPARENT) -> Material:
	var key := kind+"/"+tone.to_html()
	if _pool.has(key):
		var prior := _pool[key].get_ref() as Material
		if prior: return prior
	var vertex := tone.a == 0.
	var dye: Color = SWATCH[kind] if vertex else tone
	var primary := kind=="terrain" or kind=="stone"
	if primary and ResourceLoader.exists(PROGRAM) and ResourceLoader.exists(FIELD+"stone_tone.png"):
		var sheet := aggregate()
		if sheet:
			var m := ShaderMaterial.new()
			m.shader = load(PROGRAM)
			m.resource_name = "Cubarium / "+key
			m.set_shader_parameter(&"grade",_tier)
			m.set_shader_parameter(&"survey",kind=="terrain")
			m.set_shader_parameter(&"drill",kind=="stone" and vertex)
			m.set_shader_parameter(&"painted",vertex)
			m.set_shader_parameter(&"base",Vector3(dye.r,dye.g,dye.b))
			m.set_shader_parameter(&"faults",sheet)
			m.set_shader_parameter(&"grain",load(FIELD+"stone_tone.png"))
			_pool[key] = weakref(m)
			return m
	# Optional fittings reuse the shipped texture library. Also covers physics
	# harnesses that deliberately run without the expedition's graphics pack.
	var s := StandardMaterial3D.new()
	s.resource_name = "Cubarium / "+key
	s.vertex_color_use_as_albedo = vertex
	s.vertex_color_is_srgb = true
	s.albedo_color = Color.WHITE if vertex else dye
	var metal := kind in ["steel","copper"]
	var family := "metal" if metal else ("stone" if primary else "wood")
	s.metallic = (.55 if kind=="steel" else .48) if metal else 0.
	s.metallic_specular = .45 if metal else .22
	s.roughness = .49 if metal else (.88 if primary else .78)
	var source := FIELD+family
	if ResourceLoader.exists(source+"_tone.png"):
		s.albedo_texture = load(source+"_tone.png")
		s.uv1_scale = Vector3(1.13,.77,1.13) if kind=="wood" else Vector3.ONE*.92
		s.uv1_triplanar = true
		s.uv1_triplanar_sharpness = 5.
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if ResourceLoader.exists(source+"_normal.png"):
			s.normal_texture = load(source+"_normal.png")
			s.normal_scale = .29 if metal else .41
			s.normal_enabled = _tier>0
	if not primary: _pool[key] = weakref(s)
	return s
