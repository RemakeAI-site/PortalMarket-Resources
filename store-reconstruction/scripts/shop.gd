extends RefCounted

const Facility = preload("res://scripts/facility_layout.gd")

const PORTAL_RIG = preload("res://scripts/portal_rig.gd")
const PORTAL_LAB = preload("res://scripts/portal_lab.gd")
const OPERATIONS = preload("res://scripts/portal_operations.gd")
const RACK_DISPLAY = preload("res://scripts/rack_display.gd")
const STATION_LAB = preload("res://scripts/facility_lab.gd")
const STATION_CRAFT = preload("res://scripts/facility_craft.gd")
const STATION_GARDEN = preload("res://scripts/facility_garden.gd")
const STATION_MUSEUM = preload("res://scripts/facility_museum.gd")

const TILES = preload("res://portal_surfaces/floor_tiles.tres")
const PLASTER = preload("res://portal_surfaces/wall_plaster.tres")
const WOOD_GRAIN = preload("res://portal_surfaces/shelf_wood.tres")
const CONCRETE = preload("res://portal_surfaces/utility_concrete.tres")
const MATTE_METAL = preload("res://portal_surfaces/lab_smooth_metal.tres")
const LAB_PANELS = preload("res://portal_surfaces/lab_metal_panels.tres")

var g
var s
var a
var root
var fixtures = {}
var station_nodes = {}
var boxes
var slider
var door
var shutter
var entrance = []
var rings = []
var ad
var machines = []
var display

var till = []
var floor_spot
var stabilizer
var lab_lamps: Array[Node] = []
var open_sign
var signal_light

var expedition_terminal: Node3D
var gate_view
var shelves_group
var actor_nodes = {}


var warehouse
const ST = "33495b"
const TEAL = "157a78"
const IVORY = "f7f5ea"
const OAK = "d39862"
const WALL = "e8eee8"

const WALL_FINISH = preload("res://scripts/shop_wall_finish.gd")

func _init(state, art, parent):
	g = state
	s = g.s
	a = art
	root = parent
	build()
	layout()
	stock()
	portals()
	if s.stage >= 5: mount_expedition_terminal()
	machine_state()
	advert()


func _depot_ceiling(parent: Node3D, right_edge: float) -> void :
	var ceiling: Node3D = a.group(parent)
	ceiling.name = "DepotCeilingFinish"
	var xl: = 1.324
	var xr: = right_edge - 0.065
	var zf: = -3.015
	var zb: = -5.69
	var span: = xr - xl
	var cx: = (xl + xr) * 0.5
	var cz: = (zf + zb) * 0.5
	var depth: = zf - zb
	var steel: = "344846"
	var trim: = "9a7749"
	var edge: = "222e2b"
	var panel: = "677571"
	var warm: = "+ffe2ab"
	var bays: = 1 if span < 2.0 else 3
	var module: = span / bays
	_depot_box(ceiling, Vector3(cx, 3.211, cz), Vector3(span, 0.038, depth), edge)
	for x in [xl + 0.042, xr - 0.042]:
		_depot_box(ceiling, Vector3(x, 3.14, cz), Vector3(0.084, 0.106, depth), steel)
		_depot_box(ceiling, Vector3(x, 3.083, cz), Vector3(0.036, 0.012, depth - 0.06), trim)
	for z in [zf - 0.05, zb + 0.05]:
		_depot_box(ceiling, Vector3(cx, 3.14, z), Vector3(span, 0.106, 0.1), steel)
		_depot_box(ceiling, Vector3(cx, 3.082, z), Vector3(span - 0.1, 0.012, 0.038), trim)
	for i in bays:
		var x: = xl + (i + 0.5) * module
		if i > 0:
			var rx: = xl + i * module
			_depot_box(ceiling, Vector3(rx, 3.135, cz), Vector3(0.091, 0.112, depth - 0.12), steel)
			_depot_box(ceiling, Vector3(rx, 3.075, cz), Vector3(0.027, 0.012, depth - 0.19), trim)
		for j in 2:
			var z: = cz + (-0.65 if j == 0 else 0.65)
			_depot_box(ceiling, Vector3(x, 3.18, z), Vector3(module - 0.155, 0.052, 1.12), steel)
			_depot_box(ceiling, Vector3(x, 3.15, z), Vector3(module - 0.224, 0.017, 1.05), panel)
			for k in range(-2, 3):
				_depot_box(ceiling, Vector3(x + k * (module - 0.28) / 5.0, 3.137, z), Vector3(0.023, 0.019, 1.003), steel)
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_depot_box(ceiling, Vector3(x + sx * (module * 0.5 - 0.145), 3.136, z + sz * 0.478), Vector3(0.036, 0.018, 0.033), trim)

		_depot_box(ceiling, Vector3(x, 3.13, cz + 0.12), Vector3(module - 0.21, 0.115, 0.25), edge)
		_depot_box(ceiling, Vector3(x, 3.073, cz + 0.12), Vector3(module - 0.27, 0.018, 0.192), trim)
		_depot_box(ceiling, Vector3(x, 3.059, cz + 0.12), Vector3(module - 0.372, 0.016, 0.128), warm)
		for dx in [-1, 1]:
			_depot_box(ceiling, Vector3(x + dx * (module * 0.5 - 0.197), 3.054, cz + 0.12), Vector3(0.034, 0.024, 0.198), steel)
		var vent_z: = zb + 0.36
		_depot_box(ceiling, Vector3(x, 3.116, vent_z), Vector3(0.48, 0.07, 0.22), edge)
		for n in range(-3, 4):
			_depot_box(ceiling, Vector3(x + n * 0.057, 3.073, vent_z), Vector3(0.022, 0.03, 0.161), trim)
	a.batch(ceiling)

	var fill: = OmniLight3D.new()
	fill.name = "IntakeWarmLight"
	fill.position = Vector3(cx, 2.88, cz + 0.12)
	fill.light_color = Color("ffe6bf")
	fill.light_energy = 0.48 if bays == 1 else 0.62
	fill.omni_range = 2.7 if bays == 1 else 3.35
	fill.omni_attenuation = 1.6
	fill.shadow_enabled = false
	ceiling.add_child(fill)

func _depot_box(parent: Node3D, at: Vector3, size: Vector3, color: String) -> void :
	a.box(parent, at, size, color).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build():
	var h = a.group(root)
	var right = g.right()
	var mid = (right - 3) * 0.5
	var w = right + 3
	a.wall(h, Vector3(mid, - 0.11, 0), Vector3(w + 0.2, 0.21, 6.1), TILES)

	for i in range(-4, int(right / 0.75)):
		a.lib.put(h, "shop/floor-wood", Vector3((i + 0.5) * 0.75, - 0.001, -2.625), Vector3(0.75, 1e-05, 0.75))
	for j in range(-3, 4):
		a.lib.put(h, "shop/floor-wood", Vector3(-2.625, - 0.001, (j + 0.5) * 0.75), Vector3(0.75, 1e-05, 0.75))
	for x in [-2.982, right - 0.018]:
		for z in [-2, 0, 2]:
			a.lib.put(h, "shop/wall", Vector3(x, 0, z), Vector3(2, 3.2, 0.09), PI / 2, "", {"colormap": PLASTER})
	a.wall(h, Vector3(-3.1, 1.64, 0), Vector3(0.2, 3.3, 6.25), WALL)
	a.wall(h, Vector3(right + 0.1, 1.64, 0), Vector3(0.2, 3.3, 6.25), WALL)
	a.box(h, Vector3(mid, 3.32, 0), Vector3(w + 0.2, 0.14, 6.1), IVORY).cast_shadow = 0
	WALL_FINISH.ceiling(a, h, mid, w + 0.2)
	for j in s.stage:
		var x = j * 3.0
		a.box(h, Vector3(x, 0.007, -2.87), Vector3(5.9, 0.015, 0.25), "5e6a761d")
	for x in [-2.98, right - 0.02]:
		a.box(h, Vector3(x, 0.083, 0), Vector3(0.046, 0.16, 6), ST)
		a.box(h, Vector3(x, 2.77, 0), Vector3(0.08, 0.14, 6), OAK)
	for seg in [[-3, - 0.67], [0.67, 1.47], [2.7, right]]:
		var x = (seg[1] + seg[0]) * 0.5
		var b = seg[1] - seg[0]
		a.wall(h, Vector3(x, 1.62, -3.07), Vector3(b, 3.27, 0.14), PLASTER)
		a.box(h, Vector3(x, 0.07, -2.97), Vector3(b, 0.13, 0.06), ST)
	a.wall(h, Vector3(mid, 2.83, -3.081), Vector3(w, 0.89, 0.16), PLASTER)
	for x in [ - 0.67, 0.67, 1.47, 2.7]:
		a.box(h, Vector3(x, 1.2, -2.983), Vector3(0.064, 2.4, 0.09), ST)
	door = a.group(root, Vector3(0, 0, -3.04))
	a.wall(door, Vector3(0, 1.185, 0), Vector3(1.31, 2.37, 0.092), PLASTER, "secret")
	a.box(door, Vector3(0.44, 1.13, - 0.075), Vector3(0.047, 0.44, 0.066), ST)
	for side in [-1, 1]:
		a.solid(h, Vector3(0.736, 1.51, -3.05 + side * 0.105), Vector3(0.18, 0.32, 0.15), "secret", true)
		a.box(h, Vector3(0.736, 1.51, -3.05 + side * 0.11), Vector3(0.17, 0.28, 0.14), "2d3e37")
	door.position.x = -1.38 if s.door else 0

	var left = -3 - max(0, s.stage - 2) * 2.65
	var width = 1.27 - left
	var cx = left + width / 2
	PORTAL_LAB.mount(a, h, left, width, cx)
	var operations = OPERATIONS.install(a, h, left, width, cx)
	lab_lamps = operations.find_children("*", "OmniLight3D", true, false)
	a.lib.put(h, "home/computerScreen", Vector3( - 0.14, 0.91, -4.15), Vector3(0.78, 0.59, 0.131))
	a.lib.put(h, "space/cables", Vector3( - 0.2, 0.18, -4.16), Vector3(1.18, 0.71, 0.12))
	a.wall(h, Vector3(cx, - 0.09, -5.7), Vector3(width, 0.18, 5.51), "435360")
	a.wall(h, Vector3(cx, 1.63, -8.5), Vector3(width, 3.35, 0.2), "1d3142")
	a.wall(h, Vector3(left - 0.05, 1.6, -5.72), Vector3(0.12, 3.3, 5.64), ST)
	a.wall(h, Vector3(1.29, 1.6, -5.72), Vector3(0.14, 3.3, 5.64), ST)
	a.wall(h, Vector3(cx, 3.27, -5.76), Vector3(width, 0.1, 5.63), ST)
	a.wall(h, Vector3(0.06, 1.55, -4.36), Vector3(2.44, 3.15, 0.22), MATTE_METAL)

	a.wall(h, Vector3(-2.87, 1.55, -3.85), Vector3(0.18, 3.15, 1.59), ST)
	a.wall(h, Vector3(-1.19, 1.55, -4.85), Vector3(0.18, 3.15, 1.04), ST)
	shutter = a.group(root, Vector3(-2.01, 0, -4.32))
	a.wall(shutter, Vector3(0, 1.58, 0), Vector3(1.71, 3.2, 0.106), ST)
	for y in range(1, 8):
		a.box(shutter, Vector3(0, y * 0.38, 0.061), Vector3(1.69, 0.035, 0.038), "54687a")
	a.box(shutter, Vector3(0, 0.15, 0.058), Vector3(1.66, 0.086, 0.055), "+72fddc")
	if s.pos.z < -3.16 and s.pos.x < 1.24: shutter.position.y = 3.38
	a.label(h, Vector3( - 0.25, 1.64, -4.49), "ВЫХОД  →", 0.004, "76ffe9", PI)
	a.box(h, Vector3(-2.7, 1.8, -3.6), Vector3(0.08, 1.8, 0.056), "+72fddc")
	if left < -3: a.wall(h, Vector3((left - 3) / 2, 1.6, -3.08), Vector3(-3 - left, 3.27, 0.16), ST)
	for z in [-3.23, -4.52, -8.3]:
		a.box(h, Vector3(cx if z < -5 else - 0.3, 0.11, z), Vector3(width if z < -5 else 2.26, 0.056, 0.046), "+63ddea")
	a.label(h, Vector3( - 0.02, 1.77, -4.23), "←   УЗЕЛ   01", 0.0046, "76ffe9")
	if not g.flag("fuse"):
		var fuse = a.group(root, Vector3(-2.39, 0.56, -4.8))
		fuse.name = "Fuse"
		stabilizer = preload("res://scripts/stabilizer.gd").new()
		stabilizer.name = "StabilizerDisplay"
		fuse.add_child(stabilizer)
		stabilizer.build(a)
		a.solid(fuse, Vector3(0, 0.15, 0), Vector3(0.61, 0.86, 0.61), "fuse")
		a.label(fuse, Vector3(0, 0.62, 0), "СТАБИЛИЗАТОР", 0.0027, "9dffea")
	a.wall(h, Vector3(1.29 + 0.79, - 0.08, -4.39), Vector3(1.61, 0.16, 2.88), CONCRETE)
	var end = 2.95 if s.stage < 3 else 5.79
	if s.stage >= 3: a.wall(h, Vector3(4.32, - 0.08, -4.39), Vector3(3, 0.16, 2.88), CONCRETE)
	a.wall(h, Vector3(end, 1.6, -4.35), Vector3(0.13, 3.3, 2.8), WALL)
	a.wall(h, Vector3((end + 1.3) / 2, 1.6, -5.77), Vector3(end - 1.26, 3.3, 0.16), WALL)
	a.box(h, Vector3((end + 1.3) / 2, 3.27, -4.35), Vector3(end - 1.29, 0.1, 2.78), WALL)
	_depot_ceiling(h, end)
	for x in range(2, int(end) + 1):
		for y in [0.2, 1.04, 1.88]:
			a.wall(h, Vector3(x, y, -5.37), Vector3(0.98, 0.082, 0.6), WOOD_GRAIN, "depot")
		a.solid(h, Vector3(x, 1, -5.4), Vector3(0.98, 2, 0.56), "depot")
		for dx in [ - 0.45, 0.45]: a.box(h, Vector3(x + dx, 1.09, -5.62), Vector3(0.051, 2.17, 0.063), ST)
	a.label(h, Vector3(2.05, 2.29, -5.58), "ПРИЁМКА", 0.0041, "255956")
	warehouse = a.group(root, Vector3(1.18, 0, -2.49))
	a.wall(warehouse, Vector3(0, 0.37, 0), Vector3(0.68, 0.74, 0.64), WOOD_GRAIN, "depot")
	a.box(warehouse, Vector3(0, 0.75, 0), Vector3(0.72, 0.055, 0.68), ST)
	a.solid(warehouse, Vector3(0, 1.03, 0), Vector3(0.66, 0.62, 0.56), "depot", true)
	a.box(warehouse, Vector3(0, 0.41, 0.329), Vector3(0.627, 0.24, 0.02), TEAL)
	a.label(warehouse, Vector3(0, 0.41, 0.348), "ГРУЗ", 0.0035)
	for sign in [-1, 1]:
		var x = sign * 1.98
		if x < 0:
			a.box(h, Vector3(x, 1.36, -2.974), Vector3(1.06, 1.31, 0.048), ST)
			a.box(h, Vector3(x, 1.36, -2.939), Vector3(0.972, 1.228, 0.035), "f5d399")
			a.ball(h, Vector3(x, 1.53, -2.89), Vector3(0.63, 0.63, 0.03), "ea8151")
			a.ball(h, Vector3(x, 1.46, -2.86), Vector3(0.38, 0.244, 0.034), IVORY)
			a.box(h, Vector3(x, 1.517, -2.857), Vector3(0.375, 0.114, 0.041), IVORY)
			a.ring(h, Vector3(x + 0.18, 1.48, -2.848), 0.17, IVORY)
			for i in [-1, 0, 1]:
				a.box(h, Vector3(x + 0.081 * i, 1.671, -2.866), Vector3(0.027, 0.11, 0.015), IVORY, Vector3(0, 0, 0.25))
			a.label(h, Vector3(x, 1.03, -2.88), "СВЕЖИЙ   КОФЕ", 0.0025, ST)
	for x in [-2.44, -1.52, - 0.58, 0.44, 1.55, 2.52]:
		a.box(h, Vector3(x, 2.5, -2.956), Vector3(0.052, 0.031, 0.05), GOLD)
	WALL_FINISH.mount(a, h, door, right, end)
	for j in range(s.stage):
		var x = -1.52 + j * 3
		for z in [-1.52, 1.52]:
			WALL_FINISH.ceiling_lamp(a, h, Vector3(x, 3.126, z))
		if j > 0:
			var desk_name: String = ["", "01   БУТИК", "02   СИНТЕЗ", "03   САД", "04   АРХИВ"][j]
			a.box(h, Vector3(x, 2.93, 0.35), Vector3(1.28, 0.19, 0.044), "354843").cast_shadow = 0
			for face in [-1, 1]:
				for y in [2.85, 3.01]:
					a.box(h, Vector3(x, y, 0.35 + 0.025 * face), Vector3(1.21, 0.008, 0.008), "b08a5a").cast_shadow = 0
				a.label(h, Vector3(x, 2.93, 0.35 + 0.033 * face), desk_name, 0.0024, "e1cf9f", 0.0 if face > 0 else PI)
	WALL_FINISH.ceiling_lamp(a, h, Vector3(right - 1.59, 3.13, 0))
	for seg in [[-3, - 0.92], [0.92, right]]:
		var x = (seg[1] + seg[0]) * 0.5
		var w2 = seg[1] - seg[0]
		a.lib.put(h, "shop/wall-window", Vector3(x, 0, 3.112), Vector3(w2, 2.87, 0.17))
		a.wall(h, Vector3(x, 1.54, 3.048), Vector3(w2, 2.82, 0.065), "9dddef29")
		for y in [0.135, 2.74]: a.box(h, Vector3(x, y, 3), Vector3(w2, 0.156, 0.13), ST)
		for j in range(ceili(w2 / 2.3)):
			a.box(h, Vector3(seg[0] + j * 2.3, 1.52, 3), Vector3(0.066, 3, 0.13), ST)
	a.box(h, Vector3(mid, 3.01, 3), Vector3(w, 0.48, 0.13), "2b3c38")
	a.solid(h, Vector3(0, 1.3, 3.38), Vector3(1.94, 2.6, 0.11))
	for sg in [-1, 1]:
		var d = a.group(root, Vector3(0.46 * sg, 0, 3))
		entrance.append(d)
		a.box(d, Vector3(0, 1.361, 0), Vector3(0.91, 2.66, 0.036), "a8e8f64b")
		for dx in [ - 0.43, 0.43]: a.box(d, Vector3(dx, 1.36, 0), Vector3(0.065, 2.72, 0.07), ST)
		a.box(d, Vector3(0, 1.08, - 0.03), Vector3(0.89, 0.065, 0.09), TEAL)
		a.solid(d, Vector3(0, 1.31, 0), Vector3(0.91, 2.64, 0.072), "open", true)
	a.box(h, Vector3(1.217, 1.58, 2.889), Vector3(0.63, 0.26, 0.081), ST)
	a.solid(h, Vector3(1.22, 1.58, 2.865), Vector3(0.73, 0.38, 0.14), "open", true)
	open_sign = a.label(h, Vector3(1.216, 1.58, 2.84), "", 0.00265, "ffffff", PI)
	a.lib.put(h, "home/rugDoormat", Vector3(0, 0, 2.579), Vector3(1.87, 0.012, 0.825))
	a.lib.put(h, "shop/wall-door-rotate", Vector3(0, 0, 3.09), Vector3(2.12, 3, 0.18))
	a.label(h, Vector3(0, 3, 2.86), "PORTAL   MARKET", 0.0031, "d6b486", PI)
	floor_spot = a.ball(root, Vector3(0.03, 0.008, 0.78), Vector3(1, 0.01, 0.55), "84664e95")
	a.solid(root, Vector3(0.03, 0.038, 0.78), Vector3(0.83, 0.045, 0.45), "clean", true)
	# Exterior city replaced by store_city, drawn outside the existing bounds.
	for idx in (2 if s.stage >= 4 else 1): counter(h, idx)
	for i in range(1, s.stage):
		var x = 1.17 + 3 * i
		station(h, i)
		if i >= 2: a.plant(h, Vector3(x - 1.14, 0, 2.49), 1.25)
	a.batch(h)

func street(h):

	a.box(h, Vector3(1, - 0.12, 8), Vector3(68, 0.2, 11), CONCRETE)
	a.box(h, Vector3(1, - 0.085, 8.5), Vector3(68, 0.16, 4.6), "616a67")
	var facing: Node3D = a.group(h)
	var sidewalk: StandardMaterial3D = WALL_FINISH.street_stone()
	for z in [4.67, 11.44]:
		a.box(facing, Vector3(1, - 0.058, z), Vector3(68, 0.1, 2.5), sidewalk)
		a.box(facing, Vector3(1, - 0.022, z + (1.25 if z < 8 else -1.25)), Vector3(68, 0.14, 0.15), "c1afa0")
		for x in range(-23, 27):
			a.box(facing, Vector3(x * 1.35, - 0.004, z), Vector3(0.014, 0.007, 2.42), "827c71")
	for j in range(-5, 7):
		var x = j * 5.7
		var height = 7 + (j + 6) % 3 * 2.4
		var building = ["a", "c", "e", "h"][posmod(j, 4)]
		a.lib.put(h, "city/building-" + building, Vector3(x, 0, 15), Vector3(5.52, height, 4.2), PI)

		var plaster: StandardMaterial3D = WALL_FINISH.street_plaster(posmod(j, 3))
		a.box(facing, Vector3(x, 1.24, 12.69), Vector3(5.43, 2.43, 0.17), plaster)
		a.box(facing, Vector3(x, 2.83, 12.65), Vector3(5.57, 0.14, 0.23), "d4b69c")
		for dx in [-1.66, 0.0, 1.66]:
			a.box(facing, Vector3(x + dx, 1.2, 12.58), Vector3(1.12, 1.85, 0.13), "c8b49f")
			a.box(facing, Vector3(x + dx, 1.21, 12.5), Vector3(0.93, 1.62, 0.08), "263b3b")
			a.box(facing, Vector3(x + dx, 1.35, 12.449), Vector3(0.028, 1.37, 0.02), "a38f70")
			a.box(facing, Vector3(x + dx, 1.62, 12.449), Vector3(0.93, 0.031, 0.02), "a38f70")
			a.box(facing, Vector3(x + dx, 0.38, 12.48), Vector3(1.19, 0.075, 0.22), "ddd5bd")
		if posmod(j, 3) != 1:
			var canvas: String = ["645a49", "6f5451", "536357"][posmod(j, 3)]
			var canvas_edge: String = ["867b60", "937a64", "778474"][posmod(j, 3)]
			a.box(facing, Vector3(x, 2.59, 12.25), Vector3(4.91, 0.068, 0.92), canvas, Vector3(0.32, 0, 0))
			a.box(facing, Vector3(x, 2.42, 11.81), Vector3(4.91, 0.11, 0.053), canvas)
			a.box(facing, Vector3(x, 2.375, 11.785), Vector3(4.87, 0.022, 0.021), canvas_edge)
			for dx in [-2.32, 2.32]:
				a.beam(facing, Vector3(x + dx, 2.37, 12.6), Vector3(x + dx, 2.6, 12.17), 0.025, "504740")
		if posmod(j, 2) == 0:
			a.lib.put(h, "forest/CommonTree_1", Vector3(x + 1.79, 0, 10.96), 3.7)
		a.box(facing, Vector3(x - 0.4, 0.012, 8.5), Vector3(1.55, 0.018, 0.076), "d4cbbb")
	for x in [-2.4, 2.4, 7.8, 13.4]:
		WALL_FINISH.street_lantern(a, facing, Vector3(x, 0, 5.63))
	a.batch(facing)

func facility_node(parent, key: String) -> Node3D:
	var b: Node3D = a.group(parent)
	station_nodes[key] = b
	b.name = "Fixture_" + key
	reposition_facility(key)
	return b

func reposition_facility(key: String) -> void :
	var model: Node3D = station_nodes[key]
	var layout: = Facility.layout(s, key)
	model.position = Vector3(layout.p.x, 0, layout.p.y)
	model.rotation.y = layout.dir * PI * 0.5

func preview_facility(parent, key: String) -> void :
	var size: = Facility.dimensions(key)
	var tall: = 0.73 if key.begins_with("till") else 0.98
	a.box(parent, Vector3(0, tall * 0.5, 0), Vector3(size.x, tall, size.y), "ffffff")
	a.box(parent, Vector3(0, 0.028, 0.76), Vector3(0.32, 0.048, 0.3), "ffffff")
	if key.begins_with("till"):
		a.box(parent, Vector3(0.36, tall + 0.24, 0), Vector3(0.42, 0.28, 0.11), "ffffff")
		a.box(parent, Vector3( - 0.25, 0.04, - 0.76), Vector3(0.34, 0.048, 0.27), "ffffff")
	else:
		a.box(parent, Vector3(0, tall + 0.16, 0), Vector3(size.x * 0.46, 0.26, size.y * 0.63), "ffffff")

func counter(h, i):
	var b = facility_node(h, "till" + str(i))
	WALL_FINISH.cash_wrap(a, b)
	a.solid(b, Vector3(0, 0.48, 0), Vector3(1.59, 0.94, 0.642), "till:" + str(i))
	a.lib.put(b, "shop/column", Vector3(0.36, 0.79, 0), Vector3(0.11, 0.38, 0.11))
	a.lib.put(b, "home/computerScreen", Vector3(0.36, 1.08, 0), Vector3(0.59, 0.43, 0.16))
	a.box(b, Vector3(0.36, 1.33, 0.092), Vector3(0.51, 0.28, 0.015), "+16383e")
	a.label(b, Vector3( - 0.26, 0.55, 0.399), "КАССА    0" + str(i + 1), 0.0032, "d6b486")
	a.solid(b, Vector3(0, 1.22, 0), Vector3(1.67, 0.57, 0.707), "till:" + str(i), true)
	till.append(a.label(b, Vector3(0.36, 1.33, 0.107), "", 0.00266, "62ffdf"))
	checkout_sign(b, i)

func checkout_sign(counter_root: Node3D, index: int) -> void :
	var sign: Node3D = a.group(counter_root, Vector3(0, 2.52, 0))
	sign.name = "CheckoutSign"

	for x in [ - 0.54, 0.54]:
		a.tube(sign, Vector3(x, 0.442, 0), Vector3(0.022, 0.6, 0.022), "785e40")
		a.tube(sign, Vector3(x, 0.733, 0), Vector3(0.092, 0.025, 0.092), "a78655")
	var deep_wood: = "644735"
	var warm_brass: = "b59764"
	a.box(sign, Vector3.ZERO, Vector3(1.63, 0.365, 0.122), deep_wood)
	for side in [-1, 1]:
		var face: Node3D = a.group(sign, Vector3(0, 0, float(side) * 0.059))
		face.rotation.y = 0.0 if side == 1 else PI
		a.box(face, Vector3(0, 0, 0.006), Vector3(1.584, 0.329, 0.024), warm_brass)
		a.box(face, Vector3(0, 0, 0.02), Vector3(1.534, 0.284, 0.017), "183e37")
		a.box(face, Vector3(0.48, 0, 0.031), Vector3(0.009, 0.18, 0.006), warm_brass)
		for y in [ - 0.116, 0.116]:
			a.box(face, Vector3(0, y, 0.031), Vector3(1.448, 0.006, 0.007), "8b7954")
		var title: Label3D = a.label(face, Vector3( - 0.129, 0.003, 0.036), "КАССА", 0.0049, "fff1cf")
		title.font_size = 47
		title.outline_size = 3
		var number: Label3D = a.label(face, Vector3(0.617, 0, 0.036), "%02d" % (index + 1), 0.0034, "e4c487")
		number.font_size = 36
		number.outline_size = 2

func station(h, i):
	var id: String = ["", "lab", "craft", "garden", "museum"][i]
	var b: Node3D = facility_node(h, id)
	a.solid(b, Vector3(0, 0.49, 0), Vector3(2, 0.98, 0.85), id)
	a.solid(b, Vector3(0, 1.5, 0), Vector3(2, 1.1, 0.83), id, true)
	var warm: String = ["", "9bd7d7", "f2bf88", "c6e7a5", "efd49b"][i]
	var nameplate: Node3D = a.group(b)
	nameplate.name = "StationNameplate"
	a.box(nameplate, Vector3(0, 0.64, 0.469), Vector3(0.93, 0.166, 0.036), "544c3e")
	a.box(nameplate, Vector3(0, 0.64, 0.492), Vector3(0.884, 0.122, 0.019), "18302d")
	for x in [-0.415, 0.415]:
		a.box(nameplate, Vector3(x, 0.64, 0.505), Vector3(0.014, 0.014, 0.01), warm)
	var brand: Label3D = a.label(nameplate, Vector3(0, 0.639, 0.508), ["", "ЛАБОРАТОРИЯ", "МАСТЕРСКАЯ", "ОРАНЖЕРЕЯ", "КОЛЛЕКЦИЯ"][i], 0.0021, warm)
	brand.font_size = 42
	brand.outline_size = 2
	if i == 4:
		STATION_MUSEUM.build(a, b)
		display = a.group(b, Vector3(0, 1.04, 0))
		return
	var part: Node3D = a.group(b, Vector3(0, 1.03, 0))
	match i:
		1: STATION_LAB.build(a, b, part)
		2: STATION_CRAFT.build(a, b, part)
		3: STATION_GARDEN.build(a, b, part)
	var status: Label3D = a.label(b, Vector3(0, 2.273, 0.445), "", 0.0024, warm)
	status.name = "StationStatus"
	status.font_size = 35
	status.outline_size = 5
	machines.append({"spin": part, "label": status, "out": a.group(b, Vector3(0, 1.17, 0))})

const GOLD = "ffbd67"

func rack_model(b, kind):
	RACK_DISPLAY.build(a, b, kind)

func layout():
	if shelves_group: shelves_group.free()
	shelves_group = a.group(root)
	fixtures.clear()
	for r in s.shelves:
		var b = a.group(shelves_group, Vector3(r.p.x, 0, r.p.y))
		b.rotation.y = r.dir * PI * 0.5
		rack_model(b, r.kind)
		a.solid(b, Vector3(0, 1.02, 0), Vector3(1.69, 2.04, 0.576), "rack:" + str(r.id))
		if r.id == 3:
			slider = b
			if g.flag("moved"): b.position.x = -1.56
			signal_light = a.box(b, Vector3(0, 2.07, - 0.19), Vector3(1.6, 0.077, 0.055), "+70ffe6")
		var fixture: = RACK_DISPLAY.new_tag(a, b)
		fixture.merge({"node": b, "goods": a.group(b), "mix_tags": a.group(b), "mix_labels": {}})
		fixtures[r.id] = fixture
	goods()

func mixed_slots(contents: Dictionary) -> Array:
	var small: Array = []
	var large: Array = []
	for k in contents:
		var list = small if g.items[k].size == 1 else large
		for i in contents[k]: list.append(k)
	var slots: Array = []
	for row in 4:
		var line: Array = []
		var size_to_use = 2 if large.size() > 4 - row else (1 if large.size() else 0)
		for _i in size_to_use: line.append(large.pop_front())
		var free = 3 if size_to_use == 0 else (1 if size_to_use == 1 else 0)
		for _i in mini(free, small.size()): line.append(small.pop_front())
		for i in line.size():
			var separation = 0.63 if size_to_use > 0 else 0.451
			var x = (i - (line.size() - 1) * 0.5) * separation
			slots.append([line[i], Vector3(x, 1.639 - 0.485 * row, 0.066)])
	return slots

func goods():
	for r in s.shelves:
		if not fixtures.has(r.id): continue
		var b = fixtures[r.id]
		var contents: Dictionary = {}
		for k in g.rack_items(r):
			if g.rack_count(r, k) > 0: contents[k] = g.rack_count(r, k)
		var primary = contents.keys()[0] if contents.size() == 1 else ""
		if primary != "":
			RACK_DISPLAY.update_tag(b, g.items[primary].name, g.price(primary))
		else: RACK_DISPLAY.update_tag(b, "", 0)
		if b.goods.get_meta("assortment", {}) != contents:
			b.goods.free()
			b.goods = a.group(b.node)
			b.goods.set_meta("assortment", contents)
			if not contents.is_empty():
				var slots: Array = []
				if primary != "":
					var per = 3 if g.items[primary].size == 1 else 2
					for i in contents[primary]:
						slots.append([primary, Vector3((i % per - (per - 1) * 0.5) * 0.451, 1.639 - 0.485 * int(i / per), 0.066)])
				else: slots = mixed_slots(contents)
				b.goods.set_meta("slots", slots)
				for slot in slots:
					var m = a.product(b.goods, slot[1], slot[0], 1.22)
					for child in m.get_children():
						if child is MeshInstance3D: child.reparent(b.goods)
					m.free()
				a.batch(b.goods)
			b.mix_tags.free()
			b.mix_tags = a.group(b.node)
			b.mix_labels = {}
			if contents.size() > 1:
				for slot in b.goods.get_meta("slots", []):
					var k = slot[0]
					if b.mix_labels.has(k): continue
					var p: Vector3 = slot[1]
					var l: Label3D = a.label(b.mix_tags, Vector3(p.x, p.y - 0.024, 0.363), "", 0.00155, "fff0cf")
					l.font_size = 30
					l.font = b.product_name.font
					l.outline_size = 6
					b.mix_labels[k] = l
		for k in b.mix_labels:
			RACK_DISPLAY.fit_label(b.mix_labels[k], "%s · %d р." % [g.items[k].name, g.price(k)], 0.425, 0.00165)

func stock():
	if boxes: boxes.free()
	boxes = a.group(root)
	var j = 0
	for k in s.stock:
		if j == 0: a.carton(boxes, Vector3(1.18, 0.781, -2.49), k)
		if j < (3 if s.stage < 3 else 12):
			a.carton(boxes, Vector3(2 + int(j / 3), 0.25 + 0.84 * (j % 3), -5.3), k)
		j += 1

func gate(parent, p, i, active):
	var b = a.group(parent, p)
	var c = g.worlds[i + 1].accent.trim_prefix("#")
	var spin = PORTAL_RIG.make(a, b, 1.39, c, active, i + 1, true)
	OPERATIONS.bay_status(a, b, c, i, active)
	if active: a.sparks(b, Vector3.UP * 1.39, c, 18, 0.89, 0.73)
	a.label(b, Vector3(0, 2.908, 0), g.worlds[i + 1].name.to_upper() if s.world == 0 else "ПОРТОВАЯ, 7", 0.006, c)
	a.solid(b, Vector3(0, 1.29, 0), Vector3(2.35, 2.63, 0.43), "gate:" + str(i))
	rings.append(spin)
	if active:
		spin.scale = Vector3.ONE * 0.1
		spin.create_tween().tween_property(spin, "scale", Vector3.ONE, 0.75).set_trans(Tween.TRANS_BACK)

func portal_position(i: int) -> Vector2:
	return Vector2(-1.19 - 2.65 * i, -7.91)

func portals():
	if gate_view: gate_view.free()
	rings = []
	gate_view = a.group(root)
	for i in min(3, max(1, s.stage - 1)):
		var p: = portal_position(i)
		gate(gate_view, Vector3(p.x, 0, p.y), i, s.gates[i] > 0)

func mount_expedition_terminal() -> void :
	expedition_terminal = a.group(root, Vector3(-8.95, 0, -6.69))
	var panel: Node3D = expedition_terminal
	a.box(panel, Vector3.ZERO + Vector3.UP * 0.13, Vector3(1.13, 0.24, 0.89), "1f3a43")
	a.box(panel, Vector3.UP * 0.68, Vector3(0.34, 1.08, 0.38), "4c6571")
	a.box(panel, Vector3(0, 1.38, 0), Vector3(1.14, 0.58, 0.22), "293f4c")
	a.box(panel, Vector3(0, 1.39, 0.123), Vector3(1.04, 0.45, 0.035), "18364a")
	for i in 7: a.box(panel, Vector3( - 0.413 + i * 0.137, 1.244, 0.158), Vector3(0.073, 0.046, 0.023), "+" + ["83e5dc", "d6b7ef"][i % 2])
	a.label(panel, Vector3(0, 1.426, 0.155), "КАРТА ЭКСПЕДИЦИЙ", 0.00425, "efffff")
	a.solid(panel, Vector3(0, 0.84, 0), Vector3(1.13, 1.68, 0.54), "exp_terminal", true)

func advert():
	if ad: ad.free()
	ad = a.group(root)
	if s.ad < 0: return
	var x = -1.96 if s.ad != 2 else 1.99
	var z = 3.19 if s.ad != 2 else 4.43
	a.box(ad, Vector3(x, 1.29, z), Vector3(1.55, 1.23, 0.112), TEAL)
	a.label(ad, Vector3(x, 1.48, z - 0.067), "PORTAL\nMARKET", 0.0054, "ffffff", PI)
	a.label(ad, Vector3(x, 0.96, z - 0.067), g.eco.ads[s.ad][0], 0.0038, "ffc977", PI)
	for dx in [ - 0.5, 0.5]: a.box(ad, Vector3(x + dx, 0.51, z), Vector3(0.08, 1.01, 0.08), OAK)

func machine_state():
	if display:
		for n in display.get_children(): n.free()
		var i = 0
		for k in s.display:
			a.product(display, Vector3((i % 4 - 1.5) * 0.41, 0.48 * int(i / 4), 0), k, 1.33)
			i += 1
	for i in machines.size():
		var m = machines[i]
		for child in m.out.get_children(): child.free()
		if i == 0 and s.research.size(): a.product(m.out, Vector3.ZERO, s.research.key, 1.59)
		if i == 1 and s.done.size(): a.product(m.out, Vector3.ZERO, s.done.keys()[0], 1.6)
		if i == 2 and s.plant.size(): a.product(m.out, Vector3.ZERO, s.plant.key, 2.33)

func update(t, dt, player, tasks):
	if is_instance_valid(stabilizer): stabilizer.update_motion(t)
	var moved = g.flag("moved")
	var inside = player.z < -3.2 and player.x < 1.24
	for lamp in lab_lamps:
		lamp.visible = inside and player.z < -4.46 and g.settings.quality > 0
	shutter.position.y = move_toward(shutter.position.y, 3.38 if inside else 0.0, dt * 6.8)
	slider.position.x = move_toward(slider.position.x, -1.56 if moved else 0.0, dt * 1.41)
	signal_light.visible = g.flag("signal") and not moved
	if signal_light.visible: slider.position.x = 0.016 * sin(t * 19)
	door.position.x = move_toward(door.position.x, -1.38 if s.door else 0.0, dt * 2.6)
	var near = false
	for n in s.npcs:
		if n.p.y > 2.12 and abs(n.p.x) < 1.17: near = true
	for i in 2:
		var d = entrance[i]
		d.position.x = move_toward(d.position.x, (1.39 if near else 0.46) * (-1 if i == 0 else 1), dt * 2.89)
	open_sign.text = "ОТКРЫТО" if s.open else "ЗАКРЫТО"
	floor_spot.visible = s.dirt > 10
	floor_spot.scale = Vector3(0.25 + s.dirt * 0.008, 0.013, 0.21 + s.dirt * 0.006)
	for i in till.size():
		var n = tasks.due(i)
		till[i].text = str(n.each * n.cargo.values()[0]) + " р." if n and n.cargo.size() else "•  •  •"
	if s.event == 6:
		for r in s.shelves:
			if g.rack_count(r, "l1") > 0 and g.rack_count(r, "l1") == g.rack_total(r): fixtures[r.id].goods.position.y = 0.045 * abs(sin(t * 4))
	for i in rings.size():
		if s.gates[i]: rings[i].rotation.z += dt * 0.47
	for i in machines.size():
		var m = machines[i]
		var status = "Ожидание"
		if i == 0 and s.research.size(): status = "%d с" % ceili(s.research.left)
		if i == 1:
			if s.queue.size(): status = "%d с" % ceili(s.queue[0].left)
			elif s.done.size(): status = "Готово"
			elif s.auto >= 0: status = "Нет сырья"
		if i == 2 and s.plant.size():
			m.out.scale = Vector3.ONE * (1.0 - s.plant.left / 43)
			status = "%d с" % ceili(s.plant.left) if s.plant.left else "Урожай"
		m.label.text = status
		if status.ends_with(" с"): m.spin.rotation.y += dt * 2
	for id in actor_nodes.keys():
		if not tasks.actor_by_id(id):
			actor_nodes[id].base.free()
			actor_nodes.erase(id)
	for n in s.npcs:
		var friend = n.staff >= 0
		if not actor_nodes.has(n.id):
			var model = a.actor(root, n.staff if friend else n.profile, friend)
			model.tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			if friend: a.solid(model.base, Vector3(0, 0.79, 0), Vector3(0.66, 1.58, 0.6), "staff:" + str(n.staff), true)
			actor_nodes[n.id] = model
			model.base.position = Vector3(n.p.x, 0, n.p.y)
		var m = actor_nodes[n.id]
		m.base.visible = n.job != "away"
		m.base.position = m.base.position.lerp(Vector3(n.p.x, 0, n.p.y), min(1.0, dt * 14))
		m.base.rotation.y = lerp_angle(m.base.rotation.y, atan2(n.look.x, n.look.y), min(1.0, dt * 9))
		m.tag.text = g.people[n.staff].name if friend else n.face

		if n.job == "pay" and not n.path.size(): m.tag.text = "Оплата"
		if n.job == "leave" and n.face == "OK": m.body.rotation.z = 0.038 * sin(t * 7)
		var held = "" if not n.cargo.size() else n.cargo.keys()[0]
		if held != m.held:
			m.held = held
			for c in m.cargo.get_children(): c.free()
			if held:
				if friend: a.carton(m.cargo, Vector3.ZERO, held)
				else: a.product(m.cargo, Vector3.ZERO, held, 1.11)
		var working = n.path.is_empty() and n.job in ["pickup", "stock", "cash", "clean", "lab", "make", "shop"]
		a.animate(m, t * 8 + n.id, n.path.size() > 0, held != "", working)
