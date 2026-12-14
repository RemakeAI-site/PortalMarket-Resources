extends RefCounted

const SALON = preload("res://scripts/global_shop.gd")

const ORIGINAL_PLASTER = preload("res://portal_surfaces/wall_plaster.tres")
const LIME_COLOR = preload("res://portal_surfaces/textures/shop_wall/limewash_color.jpg")
const LIME_NORMAL = preload("res://portal_surfaces/textures/shop_wall/limewash_normal.png")
const PETROL_GRAIN = preload("res://portal_surfaces/textures/shop_wall/painted_petrol_eggshell.jpg")
const OAK_GRAIN = preload("res://portal_surfaces/shelf_wood.tres")
const PANEL_RIM: = "2b3c38"
const PANEL_SHADE: = "1a2926"
const PANEL_BEVEL: = "344843"
const JAMB: = "2c3d38"
const JAMB_FACE: = "354843"
const BASE: = "263731"
const OAK_DARK: = "60402b"
const OAK_EDGE: = "a77445"
static var _plaster: StandardMaterial3D
static var _paint: StandardMaterial3D
static var _oak: StandardMaterial3D
static var _brass: StandardMaterial3D
static var _ceiling: StandardMaterial3D

static func _materials() -> void :
	if _paint != null:
		return
	_plaster = ORIGINAL_PLASTER.duplicate() as StandardMaterial3D
	_plaster.albedo_color = Color(1.075, 1.065, 1.055)
	_plaster.albedo_texture = LIME_COLOR
	_plaster.normal_enabled = true
	_plaster.normal_texture = LIME_NORMAL
	_plaster.normal_scale = 0.65
	_plaster.uv1_scale = Vector3(0.86, 0.86, 0.86)
	_ceiling = _plaster.duplicate() as StandardMaterial3D
	_ceiling.normal_scale = 0.19
	_ceiling.albedo_color = Color(1.14, 1.17, 1.22)
	_oak = OAK_GRAIN.duplicate() as StandardMaterial3D
	_oak.albedo_color = Color(0.87, 0.64, 0.4)
	_oak.uv1_scale = Vector3(0.48, 2.1, 0.48)
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = PETROL_GRAIN
	_paint.albedo_color = Color(0.69, 0.93, 1.04)
	_paint.roughness = 0.53
	_paint.uv1_triplanar = true
	_paint.uv1_world_triplanar = true
	_paint.uv1_scale = Vector3(1.22, 0.82, 1.22)
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_brass = StandardMaterial3D.new()
	_brass.albedo_color = Color("ca9956")
	_brass.metallic = 0.58
	_brass.roughness = 0.39


static func _rect(a, p: Node3D, x: float, y: float, z: float, w: float, h: float, d: float, mat) -> void :
	var box: MeshInstance3D = a.box(p, Vector3(x, y, z), Vector3(w, h, d), mat)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _stud(a, p: Node3D, x: float, y: float, z: float) -> void :
	var head: MeshInstance3D = a.part(p, "gem", Vector3(x, y, z), Vector3(0.023, 0.023, 0.014), _brass)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _frame(a, p: Node3D, x: float, y: float, z: float, w: float, h: float, studs: bool) -> void :

	_rect(a, p, x, y, z, w, h, 0.018, PANEL_SHADE)
	_rect(a, p, x, y, z + 0.01, w - 0.031, h - 0.033, 0.017, _paint)
	for side in [-1, 1]:
		_rect(a, p, x + side * (w * 0.5 - 0.011), y, z + 0.02, 0.022, h, 0.023, PANEL_RIM)
		_rect(a, p, x, y + side * (h * 0.5 - 0.011), z + 0.02, w - 0.036, 0.022, 0.023, PANEL_RIM)
		_rect(a, p, x + side * (w * 0.5 - 0.025), y, z + 0.017, 0.008, h - 0.044, 0.013, PANEL_BEVEL)
		_rect(a, p, x, y + side * (h * 0.5 - 0.025), z + 0.017, w - 0.053, 0.008, 0.013, PANEL_BEVEL)
		if studs:
			for vert in [-1, 1]:
				_stud(a, p, x + side * (w * 0.5 - 0.052), y + vert * (h * 0.5 - 0.051), z + 0.023)

static func _pilaster(a, p: Node3D, x: float, z: float, h: float, rail: float, span: float = 0.172) -> void :
	_rect(a, p, x, h * 0.5, z, span, h, 0.115, PANEL_SHADE)
	_rect(a, p, x, h * 0.5, z + 0.063, span - 0.033, h - 0.099, 0.024, JAMB)
	for s in [-1, 1]:
		_rect(a, p, x + s * (span * 0.5 - 0.022), h * 0.5, z + 0.073, 0.011, h - 0.17, 0.02, PANEL_BEVEL)
	_rect(a, p, x, 0.064, z + 0.018, span + 0.044, 0.128, 0.145, BASE)
	_rect(a, p, x, 0.132, z + 0.021, span + 0.026, 0.02, 0.143, PANEL_BEVEL)
	_rect(a, p, x, h - 0.056, z + 0.013, span + 0.047, 0.054, 0.143, PANEL_RIM)
	_rect(a, p, x, h - 0.024, z + 0.021, span + 0.073, 0.028, 0.164, PANEL_BEVEL)
	if h > rail + 0.36:
		_rect(a, p, x, rail - 0.025, z + 0.033, span + 0.026, 0.041, 0.148, JAMB)
		for s in [-1, 1]:
			_stud(a, p, x + s * (span * 0.5 - 0.036), rail - 0.083, z + 0.076)

static func _band(a, p: Node3D, span: float, rail: float, up_to: float, cap_ends: bool = true) -> void :
	_rect(a, p, 0.0, rail * 0.49, 0.02, span, rail - 0.009, 0.044, PANEL_RIM)
	_rect(a, p, 0.0, 0.044, 0.056, span, 0.088, 0.05, BASE)
	_rect(a, p, 0.0, 0.087, 0.062, span, 0.018, 0.041, PANEL_BEVEL)
	_rect(a, p, 0.0, rail - 0.039, 0.056, span, 0.031, 0.053, PANEL_SHADE)
	_rect(a, p, 0.0, rail - 0.002, 0.064, span, 0.05, 0.073, _oak)
	_rect(a, p, 0.0, rail + 0.022, 0.061, span, 0.012, 0.062, OAK_EDGE)
	_rect(a, p, 0.0, rail - 0.019, 0.095, span, 0.009, 0.012, OAK_DARK)
	if up_to > rail + 0.06:
		_rect(a, p, 0.0, (up_to + rail) * 0.5, 0.008, span, up_to - rail, 0.02, _plaster)
	var count: int = maxi(1, roundi(span / 1.26))
	var step_x: float = span / float(count)
	for i in count:
		var x: float = - span * 0.5 + step_x * (float(i) + 0.5)
		var pw: float = step_x - (0.19 if cap_ends else 0.118)
		if pw > 0.11:
			_frame(a, p, x, rail * 0.5 + 0.025, 0.053, pw, rail - 0.226, true)
	if cap_ends:
		for s in [-1, 1]:
			_pilaster(a, p, s * (span * 0.5 - 0.066), 0.025, up_to if up_to > rail else rail + 0.017, rail, 0.142)

static func _finish(a, parent: Node3D, span: float, p: Vector3, yaw: float, rail: float, top: float, cap_ends: bool = true) -> void :
	if span < 0.18:
		return
	var piece: Node3D = a.group(parent, p)
	piece.rotation.y = yaw
	_band(a, piece, span, rail, top, cap_ends)
	if top > 1.3 and span > 2.8:
		var divisions: int = maxi(2, roundi(span / 1.97))
		for i in range(1, divisions):
			_pilaster(a, piece, - span * 0.5 + span * float(i) / float(divisions), 0.026, top, rail, 0.163)
	if top > 2.7:
		_rect(a, piece, 0.0, top - 0.019, 0.036, span, 0.038, 0.058, OAK_DARK)

static func _opening(a, p: Node3D, x: float, w: float, h: float, rail: float) -> void :
	for s in [-1, 1]:
		_pilaster(a, p, x + s * (w * 0.5 + 0.018), 0.025, h + 0.118, rail, 0.144)
	_rect(a, p, x, h + 0.047, 0.054, w + 0.025, 0.177, 0.138, JAMB)
	_rect(a, p, x, h + 0.103, 0.078, w + 0.151, 0.026, 0.072, PANEL_BEVEL)

static func ceiling(a, parent: Node3D, center: float, width: float) -> void :
	_materials()
	_rect(a, parent, center, 3.254, 0.0, width, 0.012, 6.1, _ceiling)

static func cash_wrap(a, parent: Node3D) -> void :
	_materials()
	var p: Node3D = a.group(parent)
	_rect(a, p, 0.0, 0.383, 0.0, 1.61, 0.766, 0.697, _paint)
	_rect(a, p, 0.0, 0.062, 0.0, 1.646, 0.124, 0.735, BASE)
	_rect(a, p, 0.0, 0.755, 0.0, 1.7, 0.093, 0.779, _oak)
	_rect(a, p, 0.0, 0.79, 0.0, 1.698, 0.018, 0.757, OAK_EDGE)
	_frame(a, p, 0.0, 0.42, 0.355, 1.46, 0.532, true)
	var end: Node3D = a.group(p, Vector3(0.798, 0.0, 0.0))
	end.rotation.y = PI * 0.5
	_frame(a, end, 0.0, 0.423, 0.022, 0.585, 0.526, true)
	var other: Node3D = a.group(p, Vector3( - 0.798, 0.0, 0.0))
	other.rotation.y = - PI * 0.5
	_frame(a, other, 0.0, 0.423, 0.022, 0.585, 0.526, true)
	_rect(a, p, - 0.38, 0.828, 0.188, 0.397, 0.069, 0.203, PANEL_SHADE)
	_rect(a, p, 0.36, 0.822, - 0.022, 0.244, 0.056, 0.235, PANEL_SHADE)
	a.batch(p)

static func mount(a, parent: Node3D, door: Node3D, right: float, depot_end: float) -> void :
	_materials()
	var skin: Node3D = a.group(parent)
	skin.name = "ShopWallFinish"
	var paints: Node3D = a.group(skin)
	paints.name = "SalesWalls"
	_finish(a, paints, 5.92, Vector3(-2.919, 0.0, 0.0), PI * 0.5, 0.92, 3.239)
	_finish(a, paints, 5.92, Vector3(right - 0.081, 0.0, 0.0), - PI * 0.5, 0.92, 3.239)
	for pair in [[-2.94, - 0.704], [0.704, 1.436], [2.733, right - 0.077]]:
		var span: float = pair[1] - pair[0]
		_finish(a, paints, span, Vector3((pair[1] + pair[0]) * 0.5, 0.0, -2.978), 0.0, 0.92, 2.407, false)
	var back: Node3D = a.group(paints, Vector3(0.0, 0.0, -2.962))
	var w: float = right + 2.94
	_rect(a, back, (right - 2.94) * 0.5, 2.808, 0.012, w, 0.873, 0.025, _plaster)
	_rect(a, back, (right - 2.94) * 0.5, 3.226, 0.034, w, 0.035, 0.06, OAK_DARK)
	_pilaster(a, back, 1.427, 0.03, 3.237, 0.92, 0.16)
	_opening(a, back, 0.0, 1.3, 2.39, 0.92)
	_opening(a, back, 2.085, 1.15, 2.39, 0.92)
	var sign: Node3D = a.group(back, Vector3(2.085, 2.65, 0.042))
	_rect(a, sign, 0.0, 0.0, 0.009, 0.61, 0.157, 0.025, PANEL_SHADE)
	a.label(sign, Vector3(0.0, 0.0, 0.024), "СКЛАД", 0.0022, "d6b486")
	SALON.combine(paints)

	var frontage: Node3D = a.group(skin, Vector3(0.0, 0.0, 2.984))
	frontage.name = "WindowAprons"
	var lintel: Node3D = a.group(frontage, Vector3(0.0, 0.0, - 0.048))
	lintel.rotation.y = PI
	_rect(a, lintel, - (right - 3.0) * 0.5, 3.079, 0.023, right + 3.0, 0.311, 0.038, _plaster)
	_rect(a, lintel, - (right - 3.0) * 0.5, 3.227, 0.042, right + 3.0, 0.037, 0.064, OAK_DARK)
	for pair in [[-2.927, -1.03], [1.03, right - 0.091]]:
		var span: float = pair[1] - pair[0]
		_finish(a, frontage, span, Vector3((pair[1] + pair[0]) * 0.5, 0.0, - 0.04), PI, 0.74, 0.72, false)
		var window: Node3D = a.group(frontage, Vector3((pair[1] + pair[0]) * 0.5, 0.0, 0.009))
		window.rotation.y = PI
		var panes: int = maxi(1, roundi(span / 1.18))
		for i in range(panes + 1):
			var x: float = - span * 0.5 + float(i) * span / float(panes)
			_pilaster(a, window, x, 0.021, 2.96, 0.74, 0.126)
		_rect(a, window, 0.0, 2.4, 0.035, span, 0.054, 0.073, JAMB)
		_rect(a, window, 0.0, 2.434, 0.048, span, 0.014, 0.072, PANEL_BEVEL)
		_rect(a, window, 0.0, 2.853, 0.026, span, 0.106, 0.091, JAMB)
		_rect(a, window, 0.0, 0.735, 0.044, span, 0.052, 0.109, _oak)
	SALON.combine(frontage)

	var door_skin: Node3D = a.group(door, Vector3(0.0, 0.0, 0.05))
	door_skin.name = "SlidingDoorFinish"
	_rect(a, door_skin, 0.0, 1.175, 0.017, 1.31, 2.34, 0.039, JAMB)
	_rect(a, door_skin, 0.0, 1.175, 0.043, 1.243, 2.281, 0.018, _paint)
	_frame(a, door_skin, 0.0, 1.619, 0.057, 1.047, 1.162, false)
	_frame(a, door_skin, 0.0, 0.48, 0.057, 1.047, 0.762, false)
	_rect(a, door_skin, 0.475, 1.137, 0.087, 0.063, 0.162, 0.024, _brass)
	_rect(a, door_skin, 0.415, 1.152, 0.125, 0.158, 0.024, 0.044, _brass)
	for y in [0.257, 1.849]:
		_rect(a, door_skin, - 0.6, y, 0.081, 0.03, 0.114, 0.021, _brass)
	a.batch(door_skin)
	var depot: Node3D = a.group(skin)
	depot.name = "ReceivingWalls"
	var width: float = depot_end - 1.42
	_finish(a, depot, width, Vector3((depot_end + 1.39) * 0.5, 0.0, -5.675), 0.0, 0.92, 3.21)
	_finish(a, depot, 2.72, Vector3(depot_end - 0.092, 0.0, -4.36), - PI * 0.5, 0.92, 3.21)
	SALON.combine(depot)
	SALON.install(a, parent, skin, right, _oak, _brass)

static var _street_stone: StandardMaterial3D
static var _street_plaster: Dictionary = {}
static var _lamp_brass: StandardMaterial3D

static func street_stone() -> StandardMaterial3D:
	if _street_stone == null:
		_street_stone = ORIGINAL_PLASTER.duplicate() as StandardMaterial3D
		_street_stone.albedo_color = Color("aba59a")
		_street_stone.uv1_scale = Vector3(2.6, 2.6, 2.6)
	return _street_stone

static func street_plaster(index: int) -> StandardMaterial3D:
	_materials()
	if not _street_plaster.has(index):
		var m: = _plaster.duplicate() as StandardMaterial3D
		var colors: Array[Color] = [Color("c49f83"), Color("c7b18b"), Color("a9ab8e")]
		m.albedo_color = colors[index]
		_street_plaster[index] = m
	return _street_plaster[index]

static func ceiling_lamp(a, h: Node3D, p: Vector3) -> void :
	_materials()
	if _lamp_brass == null:
		_lamp_brass = _brass.duplicate() as StandardMaterial3D
		_lamp_brass.albedo_color = Color("8d6b49")
	a.box(h, p + Vector3(0, 0.081, 0), Vector3(1.39, 0.086, 0.247), _paint)
	a.box(h, p + Vector3(0, 0.02, 0), Vector3(1.27, 0.064, 0.209), _lamp_brass)
	a.box(h, p - Vector3(0, 0.022, 0), Vector3(1.18, 0.065, 0.167), "fff1cf")
	a.box(h, p - Vector3(0, 0.052, 0), Vector3(1.134, 0.016, 0.143), "+f8dca8")
	for x in [ - 0.48, 0.48]:
		a.box(h, p + Vector3(x, - 0.025, 0), Vector3(0.037, 0.068, 0.181), _lamp_brass)

static func street_lantern(a, h: Node3D, p: Vector3) -> void :
	_materials()
	a.tube(h, p + Vector3(0, 0.09, 0), Vector3(0.22, 0.19, 0.22), _paint)
	a.tube(h, p + Vector3(0, 1.38, 0), Vector3(0.062, 2.77, 0.062), _paint)
	a.box(h, p + Vector3(0, 2.79, 0), Vector3(0.29, 0.326, 0.29), "f2d3a6")
	for y in [2.615, 2.965]:
		a.box(h, p + Vector3(0, y, 0), Vector3(0.33, 0.072, 0.33), _paint)
	for x in [ - 0.134, 0.134]:
		for z in [ - 0.134, 0.134]:
			a.box(h, p + Vector3(x, 2.79, z), Vector3(0.025, 0.295, 0.025), _paint)
