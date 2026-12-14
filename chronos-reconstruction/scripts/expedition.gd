extends RefCounted

const PERIMETER = preload("res://scripts/world_perimeter.gd")

const CHARACTERS = preload("res://scripts/character_wardrobe.gd")

const PORTAL_RIG = preload("res://scripts/portal_rig.gd")
const CHRONOS_FINISH = preload("res://scripts/chronos_finish.gd")
const LUMORIA_FINISH = preload("res://scripts/lumoria_finish.gd")
const LUMORIA_RELICS = preload("res://scripts/lumoria_relics.gd")
const LUMORIA_ATLAS = preload("res://scripts/lumoria_atlas.gd")
const CUBARIUM_ATLAS = preload("res://scripts/cubarium_atlas.gd")
const CUBARIUM_PEDESTAL = preload("res://scripts/cubarium_pedestal.gd")
const CHRONOS_ATLAS = preload("res://scripts/chronos_atlas.gd")


var g
var a
var root
var s
var w
var rng = RandomNumberGenerator.new()
var landscape
var new_lumoria := false
var new_cubarium := false
var new_chronos := false
var chr_terrain: GDScript
var chr_civic: GDScript
var chr_game: GDScript
var chr_lock_goal:=0.
var chr_lock_initialized:=false
var cub_terrain: GDScript
var cub_civic: GDScript
var cub_game: GDScript
var cub_lock_goal := 0.0
var cub_lock_initialized := false
var lum_terrain: GDScript
var lum_civic: GDScript
var lum_field: GDScript
var actors = {}
var deposits = {}
var rings = []
var atlas_motors: Array[Node3D] = []
var main_dial: Array[Node3D] = []
var motes = []
var rocks
var puzzle
var lumoria_drive: Dictionary = {}
const EXP = preload("res://scripts/expansion_progress.gd")
var gate
var return_portal: Node3D
var portal_rotor
var cliff
var zone
var next = 0
var colour
var last_stage = -1
const GOLD = "f7bd61"
const ST = "354167"
const POINTS = [[-2, 6], [2, 5], [-4, 3], [4, 2], [0, 1.3], [-6, -2], [6, -3], [-7, 6], [7, 7], [-5, -10], [5, -10], [0, -13], [4, 8], [-4, 8], [-2, -3], [3, -4]]
const PALS = [[3, 3], [-5, -4], [7, 4], [1, -10]]

func _init(state, art, parent):
	g = state
	s = g.s
	a = art
	root = parent
	w = s.world
	colour = g.worlds[w].accent.trim_prefix("#")
	rng.seed = int(g.worlds[w].seed) + s.seed
	landscape = a.group(root)
	new_lumoria = w == 1 and ResourceLoader.exists("res://scripts/lum_terrain.gd")
	new_cubarium = w == 2 and ResourceLoader.exists("res://scripts/cub_terrain.gd")
	new_chronos = w == 3 and ResourceLoader.exists("res://scripts/chr_terrain.gd")
	if new_lumoria:
		lum_terrain = load("res://scripts/lum_terrain.gd")
		lum_civic = load("res://scripts/lum_civic.gd")
		if ResourceLoader.exists("res://scripts/lum_field.gd"): lum_field = load("res://scripts/lum_field.gd")
		lum_terrain.build(root,Callable(self,"at"),int(g.settings.quality))
		lum_civic.boundary(root,Callable(self,"at"),int(g.settings.quality))
	elif new_cubarium:
		cub_terrain = load("res://scripts/cub_terrain.gd")
		cub_civic = load("res://scripts/cub_civic.gd")
		if ResourceLoader.exists("res://scripts/cub_game.gd"): cub_game=load("res://scripts/cub_game.gd")
		if ResourceLoader.exists("res://scripts/cub_finish.gd"):
			var cub_finish: GDScript=load("res://scripts/cub_finish.gd")
			if cub_finish.has_method("set_quality"):cub_finish.set_quality(int(g.settings.quality))
		cub_terrain.build(root,Callable(self,"at"),int(g.settings.quality))
	elif new_chronos:
		chr_terrain=load("res://scripts/chr_terrain.gd")
		chr_civic=load("res://scripts/chr_civic.gd")
		if ResourceLoader.exists("res://scripts/chr_game.gd"):chr_game=load("res://scripts/chr_game.gd")
		chr_terrain.build(root,Callable(self,"at"),int(g.settings.quality))
	else:
		ground()
		border()
		PERIMETER.mount(a, root, w)
	match w:
		1:
			if not new_lumoria: forest()
		2:
			if new_cubarium:
				rocks=a.group(root)
				rocks.name="DrillSeam"
			else: quarry()
		3:
			if not new_chronos: clock()
			else:
				chr_civic.zone(a,root,Callable(self,"at"),Vector2(-6,4),true,int(g.settings.quality))
				chr_civic.zone(a,root,Callable(self,"at"),Vector2(5,-3),false,int(g.settings.quality))
	ruins()
	portal()
	var pal_index = 0
	for i in g.people.size():
		if g.people[i].world != w: continue
		var point = PALS[pal_index]
		pal_index += 1
		if s.staff.has(i): continue
		var person = a.actor(root, i, true)
		person.base.position = at(point[0], point[1])
		person.tag.text = g.people[i].name + "   •   ?"
		person.tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		if new_lumoria or new_cubarium or new_chronos:
			person.tag.pixel_size = .0029
			person.tag.font_size = 30
			person.tag.outline_size = 5
			person.tag.visibility_range_begin = 1.65
			person.tag.visibility_range_end = 10.1
		a.solid(person.base, Vector3(0, 0.84, 0), Vector3(0.86, 1.65, 0.84), "meet:" + str(i), true)
		actors[i] = person
	for i in POINTS.size():
		var pair = POINTS[i]
		var key = ["", "l", "k", "h"][w] + str(i % 12)
		var id = str(w) + "_" + str(i)
		deposits[id] = {"k": key, "p": at(pair[0], pair[1]), "i": i, "live": false, "node": null}
	if w == 1:
		if not new_lumoria: LUMORIA_ATLAS.landmarks(a, root, Callable(self, "at"))
		var slots: Dictionary = {"l": "l3", "r": "l6", "n": "l9"}
		for key in LUMORIA_ATLAS.RESOURCE_POINTS:
			var point: Vector2 = LUMORIA_ATLAS.RESOURCE_POINTS[key]
			deposits["1_atlas_" + key] = {"k": slots[key], "p": at(point.x, point.y), "i": 10, "live": false, "node": null}
	elif w == 2:
		if not new_cubarium: CUBARIUM_ATLAS.build(a, root)
		var slots: Dictionary = {"l": "k3", "r": "k1", "n": "k10"}
		for key in CUBARIUM_ATLAS.RES:
			var point: Vector2 = CUBARIUM_ATLAS.RES[key]
			deposits["2_atlas_" + key] = {"k": slots[key], "p": at(point.x, point.y), "i": 10, "live": false, "node": null}
	elif w == 3:
		if not new_chronos: atlas_motors = CHRONOS_ATLAS.build(a, root, Callable(self, "at"))
		var slots: Dictionary = {"l": "h3", "r": "h6", "n": "h9"}
		for key in CHRONOS_ATLAS.RES:
			var point: Vector2 = CHRONOS_ATLAS.RES[key]
			deposits["3_atlas_" + key] = {"k": slots[key], "p": at(point.x, point.y), "i": 10, "live": false, "node": null}
	if not new_lumoria and not new_cubarium and not new_chronos:
		for i in 120:
			var x = rng.randf_range(-11, 11)
			var z = rng.randf_range(-14, 12)
			var p = at(x, z)
			if abs(x) < 1.85 or (z > 9 and abs(x) < 4): continue
			match w:
				1:
					var species = ["Grass_Common_Short", "Fern_1", "Flower_3_Group", "Bush_Common_Flowers"][i % 4]
					a.lib.put(landscape, "forest/" + species, p - Vector3.UP * 0.045, [0.28, 0.49, 0.42, 0.71][i % 4], i * 1.14)
				2:
					a.lib.put(landscape, "voxel/block " + str([3, 9, 19, 26][i % 4]), p - Vector3.UP * 0.04, Vector3(0.37, 0.23, 0.37))
				3: a.lib.put(landscape, "ruins/template-wall-detail-a", p - Vector3.UP * 0.12, Vector3(0.42, 0.27, 0.39), i)
		for i in 3:
			var fx = a.sparks(root, Vector3(-6 + 6 * i, 1, -1), colour, 42, 6, 0.86)
			fx.scale_amount_max = 0.073
	a.batch(landscape)
	refresh()

func height(x, z):
	if new_lumoria: return lum_terrain.height(x,z)
	if new_cubarium: return cub_terrain.height(x,z)
	if new_chronos: return chr_terrain.height(x,z)
	return 0.27 * sin(x * 0.53) * cos(z * 0.34) + 0.18 * sin(z * 0.56) + 0.1 * cos(x * 0.61 + z * 0.46) if w != 2 else 0.0

func at(x, z):
	return Vector3(x, height(x, z), z)

func ground():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var color = Color(g.worlds[w].ground)
	var min_x: int = -24
	var max_x: int = 24
	var min_z: int = -31
	for x in range(min_x, max_x):
		for z in range(min_z, 15):
			var base: float = rng.randf_range(0, 0.085) + 0.055 * cos(x * 0.58 - z * 0.29)
			var c: Color = color.lightened(base)
			if abs(x + sin(z * 0.58) * 1.48) < 1.34 and w != 2: c = c.lerp(Color("f0cf89"), 0.47)
			for v in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
				var p: Vector3 = at(x + v.x, z + v.y)
				st.set_color(lumoria_floor_color(p.x, p.z, color) if w == 1 else (CUBARIUM_ATLAS.ground_tint(p.x, p.z) if w == 2 else CHRONOS_ATLAS.ground_tint(p.x, p.z)))
				st.add_vertex(p)
	st.generate_normals()
	var terrain = MeshInstance3D.new()
	terrain.mesh = st.commit()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	match w:
		1: terrain.material_override = load("res://portal_surfaces/lumoria_ground.tres")
		2: terrain.material_override = CUBARIUM_ATLAS.stone("69566f", true)
		3: terrain.material_override = load("res://portal_surfaces/chronos_rock.tres")
		_: terrain.material_override = mat
	root.add_child(terrain)
	terrain.create_trimesh_collision()
	terrain.get_child(0).get_child(0).shape.backface_collision = true

func lumoria_floor_color(x: float, z: float, base: Color) -> Color:
	var broad: float = sin(x * 0.48 + z * 0.31) * sin(z * 0.49 - x * 0.21)
	var flecks: float = sin(x * 1.17 - z * 0.87) * sin(z * 1.62 + x * 0.83)
	var c: Color = base.lerp(Color("818c62") if broad > 0 else Color("4d6654"), 0.34 + absf(broad) * 0.39)
	c = c.lightened(0.08 * maxf(0.0, flecks)).darkened(0.1 * maxf(0.0, - flecks))
	var track: float
	if absf(x) > 10.0 or z < -16.0:
		track = minf(absf(z - 1.0), minf(absf(x - 14.2), absf(x + 14.2)))
	else:
		track = absf(x + sin(z * 0.38) * 0.84)
	c = c.lerp(Color("baa374"), (1.0 - smoothstep(0.22, 1.77, track)) * 0.68)
	var river: float = absf(x + 8 + sin(z * 0.4) * 1.25)
	if z > -14 and z < 4: c = c.lerp(Color("4a8272"), (1.0 - smoothstep(0.45, 1.56, river)) * 0.68)
	return c

func border():
	for i in 58:
		var t = i * TAU / 58
		var x = sin(t) * rng.randf_range(16, 22)
		var z = cos(t) * rng.randf_range(19, 24)
		var h = rng.randf_range(4, 13)
		if w == 1:
			x = sin(t) * (33.0 + 2.6 * sin(i * 0.88) + float(i % 3) * 1.95)
			z = cos(t) * (30.5 + 2.5 * cos(i * 0.64)) - 8.6
			h *= 1.03 if i % 4 == 0 else 0.78
		match w:
			1:
				var scale_x: float = 7.6 + float(i % 4) * 1.03
				a.lib.put(landscape, "forest/Rock_Medium_1", Vector3(x, - h * 0.5, z), Vector3(scale_x, h, 6.6 + float(i % 5) * 0.81), t + i * 0.35)
				if i % 3 != 1: tree(Vector3(x, h * 0.25, z), h * 0.48 + 1.6)
			2:
				var spread: float = 33.0 + 2.7 * sin(i * 0.88)
				x = sin(t) * spread
				z = cos(t) * (32.4 + 3.0 * cos(i * 0.61)) - 8.65
				for j in 4:
					var v: = Vector3(x, (j - 1) * h * 0.22 - 0.37, z)
					var shades: Array = ["3f394e", "51435e", "665271", "5a4a69"] if i % 3 != 1 else ["494253", "61516a", "80667b", "665372"]
					CUBARIUM_ATLAS.rock(a, landscape, v, Vector3(8.7 - j * 1.28, h * 0.44, 7.1 - j * 0.83), shades[j])
				if i % 6 == 0:
					a.box(landscape, Vector3(x, h * 0.72, z), Vector3(1.7, 1.27, 1.7), "866da9", Vector3(0.1, i * 1.19, 0.13))
			3:
				if i % 3 == 2: continue
				x = sin(t) * (32.2 + 3.3 * sin(i * 0.81))
				z = cos(t) * (32.5 + 3.0 * cos(i * 0.61)) - 8.65
				var elevation: float = -1.44 + h * (0.38 if i % 4 == 0 else 0.19)
				var p: = Vector3(x, elevation, z)
				a.part(landscape, "gem", p, Vector3(8.7, 7.2, 7.5), ["344350", "4d555e", "565262"][i % 3], Vector3(0.12, t, 0.09))
				a.part(landscape, "cap", p + Vector3.UP * 1.63, Vector3(6.7, 1.25, 5.1), "806358")
				a.lib.put(landscape, "ruins/template-floor-big", p + Vector3.UP * 2.17, Vector3(5.43, 0.34, 4.5))
				a.lib.put(landscape, "ruins/template-wall-corner", p + Vector3.UP * 2.48, Vector3(2.65, 4.35, 2.6), t)
				if i % 5 == 0:
					a.ring(landscape, p + Vector3.UP * 4.06, 2.79, CHRONOS_FINISH.orbital_finish(), 1.77)
					a.part(landscape, "gem", p + Vector3.UP * 3.93, Vector3(0.24, 0.57, 0.23), "+9bd9dc")

func tree(p, h):
	var tree_id = ["TwistedTree_1", "TwistedTree_3", "CommonTree_1", "CommonTree_3"][posmod(roundi(p.x * 3 + p.z), 4)]
	a.lib.put(landscape, "forest/" + tree_id, p - Vector3.UP * 0.15, h, p.x)
	if p.length() < 14:
		a.lib.put(landscape, "forest/Bush_Common_Flowers", p + Vector3(0.43, - 0.12, 0.33), 0.86)

func forest():
	for pair in [[-6, 9, 4], [5, 7, 3], [9, 1, 5], [-5, 0, 3], [6, -6, 5], [-9, -9, 4], [-3, -13, 4], [10, -12, 6]]:
		var p = at(pair[0], pair[1])
		a.mushroom(landscape, p, pair[2], "9761b7" if pair[0] < 0 else "ce6096")
		a.solid(root, p + Vector3.UP, Vector3(0.8, 2, 0.8))
	for pair in [[-10, 3], [9, 10], [4, -1], [-4, -6], [8, -9], [-8, -14]]:
		var p = at(pair[0], pair[1])
		tree(p, 7)
		a.solid(root, p + Vector3.UP, Vector3(0.94, 2, 0.86))
	for j in 5:
		var x: float = -9.22 + float(j) * 0.8
		a.lib.put(landscape, "forest/Rock_Medium_1", Vector3(x, 0.66, -12.58), Vector3(1.96, 2.97, 1.87), j * 0.83)
	LUMORIA_ATLAS.stream(landscape, Vector3(-7.6, 1.65, -11.86), Vector2(2.7, 3.54), true)
	LUMORIA_ATLAS.stream(landscape, Vector3(-7.6, 0.24, -10.85), Vector2(3.55, 2.85), false)
	a.sparks(root, Vector3(-7.6, 0.39, -11.53), "d3f8df", 18, 1, 1.35)
	for i in 6:
		var b = a.group(root, Vector3(sin(i) * 7, 1.16, cos(i) * 5))
		CHARACTERS.lantern(a, b, i)
		motes.append(b)

func quarry():
	for ss in [-1, 1]:
		for z in range(-14, 12, 3):
			var p = Vector3(ss * 10.36, 0, z)
			if z == 4 or z == -11:
				for side in [-1, 1]:
					a.box(landscape, p + Vector3(0, 1.39, side * 1.15), Vector3(0.36, 2.7, 0.26), "403548")
					a.box(landscape, p + Vector3( - ss * 0.1, 2.08, side * 1.15), Vector3(0.39, 0.13, 0.27), "+e5ad67")
				a.box(landscape, p + Vector3(0, 2.75, 0), Vector3(0.52, 0.38, 2.72), "9b715d")
				a.box(landscape, p + Vector3( - ss * 0.275, 2.66, 0), Vector3(0.04, 0.065, 2.51), "+efbd81")
				continue
			for j in rng.randi_range(2, 5):
				var stone_colors: Array = ["494353", "5a4b67", "746185", "64516d", "514158"]
				CUBARIUM_ATLAS.rock(a, landscape, p + Vector3(ss * j * 0.51, j * 1.42, 0), Vector3(2.5, 1.42, 2.994), stone_colors[j])
				if j == 1:
					CUBARIUM_ATLAS.rock(a, landscape, p + Vector3( - ss * 1.25, j * 1.42 + 0.03, 0), Vector3(0.058, 0.17, 2.98), "8d7293")
			a.solid(root, p + Vector3.UP, Vector3(2.5, 2, 3))
			if z % 2:
				var m = a.group(root, p + Vector3( - ss * 3, 5, 0))
				CUBARIUM_ATLAS.mineral(a, m, Vector3.DOWN * 0.72, 1.13, absi(z) + 1)
				m.rotation = Vector3(0.4, 0.6, 0.4)
				motes.append(m)
	CUBARIUM_ATLAS.rock(a, landscape, Vector3(0, 4.56, -11), Vector3(18, 1.68, 9), "574962")
	for i in 12: a.part(landscape, "cone", Vector3(rng.randf_range(-7, 7), 3.41, rng.randf_range(-14, -8)), Vector3(0.83, 1.98, 0.83), "956799", Vector3(PI, 0, 0))
	rocks = a.group(root)

func voxel_mesh():

	for c in rocks.get_children(): c.free()
	var blocks = {}
	for x in range(-3, 4):
		for y in range(2):
			var id = "vein_" + str(x) + "_" + str(y)
			if s.mined.get(id, 0) <= s.time: blocks[Vector3i(x, y, 0)] = true
	if blocks.is_empty(): return
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in blocks:
		for n in [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			if blocks.has(p + n): continue
			var v = Vector3(n)
			var u = Vector3.RIGHT if n.y else Vector3.UP
			var b = v.cross(u)
			for q in [u + b, u - b, - u - b, u + b, - u - b, b - u]:
				st.set_normal(v)
				var pos: Vector3=Vector3(p)+Vector3(0,.5,-9)+(v+q)*.5
				if new_cubarium:
					var strata := .49+.22*sin(pos.x*3.4+pos.y*9.5+pos.z*2.7)+.13*cos(pos.x*6.2-pos.y*11.0)
					st.set_color(Color("3e3b4a").lerp(Color("87798e"),strata))
					st.set_uv(Vector2(pos.x+pos.z*.55,pos.y)*.71)
				else: st.set_color(Color("6a5271") if (p.x+p.y)%2 else Color("8f74b3"))
				st.add_vertex(pos)
	var m = MeshInstance3D.new()
	m.mesh = st.commit()
	var mt = StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = cub_civic.seam_material() if new_cubarium else mt
	rocks.add_child(m)
	m.create_trimesh_collision()
	m.get_child(0).set_meta("use", "vein")
	m.get_child(0).get_child(0).shape.backface_collision = true

func clock():
	CHRONOS_FINISH.clock_face(a, landscape)
	main_dial.assign([landscape.get_node("ChronosDial/MinuteHand"), landscape.get_node("ChronosDial/HourHand")])
	var n: = 0
	for pair in [[-6, 4], [5, -3], [-7, -9]]:
		var p: Vector3 = at(pair[0], pair[1])
		var b2: Node3D = a.group(root, p + Vector3.UP * 2.1)
		for j in 3: CHRONOS_ATLAS.orbit_band(b2, Vector3.ZERO, 1.5 + j * 0.155, 0.109, CHRONOS_FINISH.orbital_finish(), j * 0.67)
		rings.append(b2)
		var hue: String = ["+93c8e9", "+f0ba7e", "+b5a2e9"][n]
		for j in 18:
			var t: float = j * TAU / 18.0
			var x: float = p.x + cos(t) * 1.99
			var z: float = p.z + sin(t) * 1.99
			a.box(landscape, at(x, z) + Vector3.UP * 0.062, Vector3(0.279, 0.038, 0.058), hue, Vector3(0, - t - PI * 0.5, 0))
		a.sparks(root, p + Vector3.UP * 0.56, "ffc55c", 18, 1.36, 1.44)
		if n < 2:
			var pt: Vector3 = at(p.x - 1.6, p.z + 1.37)
			CHRONOS_ATLAS.signpost(a, landscape, pt, ["I · ЗАМЕДЛЕНИЕ", "II · УСКОРЕНИЕ"][n], 0.15)
		n += 1
	for side in [-1, 1]:
		for i in 6:
			var p = at(8.6 * side, 10 - i * 4)
			a.lib.put(landscape, "ruins/template-wall-corner", p, Vector3(1.15, 4.1, 1.15), side * 0.67)
			a.tube(landscape, p + Vector3.UP * 4, Vector3(1.49, 0.47, 1.49), GOLD)
			a.solid(root, p + Vector3.UP, Vector3(1.07, 2, 1.07))

func ruins():
	if new_lumoria:
		new_lumoria_lock()
		return
	if new_cubarium:
		var builder: Dictionary=cub_civic.shutter(a,landscape,root,Callable(self,"at"))
		cliff=builder.cliff
		puzzle=builder.puzzle
		return
	if new_chronos:
		var builder:Dictionary=chr_civic.lock(a,landscape,root,Callable(self,"at"))
		cliff=builder.cliff
		puzzle=builder.puzzle
		return
	var c = ["", "689187", "725469", "c68849"][w]
	for x in [-2.4, 2.4]:
		var p = at(x, -7)
		if w == 2:
			for j in 5: a.lib.put(landscape, "voxel/block 19", p + Vector3.UP * j * 0.806, Vector3(1, 0.807, 0.92))
		elif w == 1: LUMORIA_FINISH.ruin_pier(a, landscape, p, signf(x))
		a.solid(root, p + Vector3.UP, Vector3(1, 3, 1))
	if w == 3:
		a.lib.put(landscape, "ruins/gate", Vector3(0, - 0.15, -7), Vector3(6.07, 4.67, 1.14))
		CHRONOS_FINISH.ruin_front(a, landscape)
	elif w == 1: LUMORIA_FINISH.ruin_lintel(a, landscape)
	else:
		a.lib.put(landscape, "ruins/template-wall", Vector3(0, 3.75, -7), Vector3(6.7, 0.73, 1.35))
		a.box(landscape, Vector3(0, 3.63, -6.244), Vector3(5.9, 0.215, 0.055), "3c394b")
		a.label(landscape, Vector3(0, 3.63, -6.199), "ГОРНАЯ СТАНЦИЯ  ·  02", 0.0054, "f5ca9b")
		for side in [-1, 1]:
			var x: float = 2.41 * side
			a.box(landscape, Vector3(x, 1.92, -6.518), Vector3(0.2, 3.02, 0.054), "514257")
			for hi in [1.01, 2.94]: a.box(landscape, Vector3(x, hi, -6.474), Vector3(0.57, 0.125, 0.064), "+e5ad67")
	a.ring(landscape, Vector3(0, 4.15, -6.29), 1.18, "+" + colour)
	var p = at(-1.41, -5.24)
	var b = at(1.35, -5.22)
	if w == 1:
		LUMORIA_RELICS.make_journal(a, landscape, p)
		lumoria_drive = LUMORIA_RELICS.make_drive(a, landscape, b)
		puzzle = lumoria_drive.status
	else:
		a.wall(landscape, p + Vector3.UP * 0.58, Vector3(0.83, 1.26, 0.78), ST, "note")
		a.box(landscape, p + Vector3.UP * 1.26, Vector3(0.56, 0.08, 0.56), GOLD)
		a.label(landscape, p + Vector3.UP * 1.72, "ДНЕВНИК", 0.0037)
		a.wall(landscape, b + Vector3.UP * 0.62, Vector3(0.71, 1.32, 0.68), c, "puzzle")
		a.ring(landscape, b + Vector3(0, 0.88, 0.36), 0.56, "+" + colour)
		puzzle = a.label(landscape, b + Vector3.UP * 1.8, "", 0.0039)
	cliff = a.group(root, Vector3(0, 0, -7.12))
	if w == 1:

		a.wall(cliff, Vector3(0, 1.3, 0), Vector3(24, 3.8, 0.24), colour + "40", "puzzle")
		for side in [-1, 1]:
			a.solid(cliff, Vector3(side * 18.05, 1.3, 0), Vector3(12.32, 3.8, 0.26))
			a.box(cliff, Vector3(side * 18.1, 1.25, 0), Vector3(12.1, 2.75, 0.067), colour + "3e")
			var warning: Label3D = a.label(cliff, Vector3(side * 15.3, 1.37, 0.19), "Роща закрыта · привод у арки", 0.005, "e0ebc2")
			warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		for i in range(-23, 24, 2): a.box(cliff, Vector3(i, 1.28, 0), Vector3(0.029, 2.88, 0.045), "+" + colour)
		a.batch(cliff)
	elif w == 2:
		a.wall(cliff, Vector3(0, 1.3, 0), Vector3(24, 3.8, 0.24), colour + "4d", "puzzle")
		for side in [-1, 1]:
			a.solid(cliff, Vector3(side * 18.05, 1.3, 0), Vector3(12.32, 3.8, 0.26))
			a.box(cliff, Vector3(side * 18.12, 1.28, 0), Vector3(12.22, 2.7, 0.074), colour + "3e")
			var warning: Label3D = a.label(cliff, Vector3(side * 15.3, 1.37, 0.19), "Северный сектор · включите привод", 0.005, "ffe0ab")
			warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		for i in range(-23, 24, 2): a.box(cliff, Vector3(i, 1.22, 0), Vector3(0.035, 2.79, 0.052), "+e2ad7c")
		a.batch(cliff)
	else:
		a.wall(cliff, Vector3(0, 1.3, 0), Vector3(24, 3.8, 0.24), colour + "49", "puzzle")
		for side in [-1, 1]:
			a.solid(cliff, Vector3(side * 18.05, 1.3, 0), Vector3(12.32, 3.8, 0.26))
			a.box(cliff, Vector3(side * 18.12, 1.28, 0), Vector3(12.22, 2.7, 0.074), colour + "3e")
			var warning: Label3D = a.label(cliff, Vector3(side * 15.3, 1.37, 0.19), "Рубеж времени · включите привод", 0.005, "ffe0ab")
			warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		for i in range(-23, 24, 2): a.box(cliff, Vector3(i, 1.2, 0), Vector3(0.031, 2.79, 0.052), "+a9d8da")
		a.batch(cliff)

func new_lumoria_lock() -> void:
	lum_civic.ruins(a,landscape,root,Callable(self,"at"))
	LUMORIA_RELICS.make_journal(a,landscape,at(-1.41,-5.24))
	lumoria_drive = LUMORIA_RELICS.make_drive(a,landscape,at(1.35,-5.22))
	puzzle = lumoria_drive.status
	cliff = a.group(root,Vector3(0,0,-7.12))
	# The lock still spans the entire valley. The central threshold is its
	# physical and visual landmark, rather than a glowing fence across the forest.
	a.solid(cliff,Vector3(0,1.3,0),Vector3(24,5.25,.25),"puzzle")
	for side in [-1,1]:
		a.solid(cliff,Vector3(side*18.05,1.3,0),Vector3(12.32,5.25,.26))
	for i in 15:
		var x := -1.92+float(i)*.27
		var h := 2.44 + .91*sin(PI*float(i)/14.)
		a.part(cliff,"cap",Vector3(x,h*.5-.24,.024+.045*cos(i*1.6)),Vector3(.126,h,.153),"65594b",Vector3(0,0,.026*sin(i*.88)))
	for y in [.65,1.49]:
		a.part(cliff,"cap",Vector3(0,y,-.022),Vector3(4.05,.10,.155),"807052")
	# The lock is also visible away from the arch: tangled, low root runs
	# continue to the perimeter instead of an unmarked invisible barrier.
	for side in [-1,1]:
		for i in 23:
			var x := float(side)*(2.62+float(i)*.95)
			var y: float = height(x,-7.10)
			var dowel := Vector3(x,y-.07,.06)
			var stilt := Vector3(x+.19*side,y+.72+.20*sin(i*1.1),-.11)
			a.beam(cliff,dowel,stilt,.115,"5f4b39")
			a.beam(cliff,dowel+Vector3(.34*side,.043,.15),stilt+Vector3(-.16*side,-.04,.05),.074,"765b44")
			var upper := stilt+Vector3(.73*side,-.19+.13*cos(i*1.65),.23)
			a.beam(cliff,stilt,upper,.065,"775b43")
			a.part(cliff,"gem",stilt+Vector3(.15*side,.02,.08),Vector3(.21,.11,.08),"879058",Vector3(.29,side*.6,.39))
			if i%3==0: a.part(cliff,"cap",dowel+Vector3.UP*.13,Vector3(.43,.34,.33),"566659")
	var label: Label3D = a.label(cliff,Vector3(0,1.71,.15),"РОЩА II · ПРИВОД СПРАВА",.0037,"fff1cb")
	label.font_size = 34
	label.outline_size = 4
	a.batch(cliff)

func portal():
	gate = a.group(root, at(0, 11.55))
	return_portal = gate
	portal_rotor = PORTAL_RIG.make(a, gate, 1.31, colour, true, w, false)
	if w == 1:
		if new_lumoria and lum_field and lum_field.has_method("portal"): lum_field.portal(a,gate,int(g.settings.quality))
		else: LUMORIA_FINISH.home_surround(a,gate)
	elif new_cubarium: cub_civic.portal(a,gate,int(g.settings.quality))
	elif new_chronos:chr_civic.portal(a,gate,int(g.settings.quality))
	elif w == 3: CHRONOS_FINISH.home_surround(a, gate)
	a.solid(gate, Vector3.UP * 1.31, Vector3(2.42, 2.6, 0.44), "home")
	a.label(gate, Vector3(0.,3.244,-.293) if new_chronos else Vector3.UP * 2.88, EXP.RETURN_LABEL.to_upper(), 0.0040 if new_chronos else 0.005, "ffffff", PI)
	a.sparks(gate, Vector3.UP * 1.45, colour, 32, 0.87)

func unlock():
	match w:
		1:
			if s.stage < 2: return g.msg("Нужна вторая стадия магазина")
		2:
			if s.tool < 2 or g.count(s.bag, "k1") < 1: return g.msg("Улучшите резак и принесите 1 уголь в рюкзаке")
			g.add(s.bag, "k1", -1)
		3:
			if s.zone != 2: return g.msg("Пройдите медленное кольцо слева, затем быстрое справа")
	g.mark("area" + str(w))
	g.effect.emit("portal")
	refresh()
	return true

func refresh():
	var unlocked = g.flag("area" + str(w))
	if new_cubarium:
		cub_lock_goal = -6. if unlocked else 0.
		if not cub_lock_initialized:
			cub_lock_initialized = true
			cliff.position.y = cub_lock_goal
	elif new_chronos:
		chr_lock_goal=-5.4 if unlocked else 0.
		if not chr_lock_initialized:
			chr_lock_initialized=true
			cliff.position.y=chr_lock_goal
	else: cliff.position.y = -6 if unlocked else 0
	puzzle.text = "ОТКРЫТО" if unlocked else ["", "РОЩА • II", "ПРИВОД", "I  →  II"][w]
	if not lumoria_drive.is_empty():
		lumoria_drive.open.visible = unlocked
		lumoria_drive.locked.visible = not unlocked
		puzzle.modulate = Color("9dffe0" if unlocked else "ffda9d")
	if w == 2 and (last_stage < 0 or (s.get("vein_at", 0) > 0 and s.vein_at <= s.time)):
		voxel_mesh()
		s.vein_at = 0.0
		for id in s.mined:
			if id.begins_with("vein") and s.mined[id] > s.time and ( not s.vein_at or s.mined[id] < s.vein_at): s.vein_at = s.mined[id]
	last_stage = s.stage
	for id in deposits:
		var d = deposits[id]
		var active = s.mined.get(id, 0) <= s.time and ( not id.ends_with("_atlas_n") or unlocked)
		if active == d.live: continue
		d.live = active
		if not active:
			d.node.free()
			d.node = null
			continue
		var b = a.group(root, d.p)
		d.node = b
		if new_lumoria and lum_field and lum_field.has_method("deposit"):
			lum_field.deposit(a,b,String(d.k),int(g.items[d.k].rarity),int(g.settings.quality))
		elif new_cubarium and cub_game and cub_game.has_method("deposit"):
			cub_game.deposit(a,b,String(d.k),int(g.items[d.k].rarity),int(g.settings.quality))
		elif w == 2:
			CUBARIUM_PEDESTAL.build(b, int(g.items[d.k].rarity))
		elif new_chronos:
			if chr_game and chr_game.has_method("deposit"):chr_game.deposit(a,b,String(d.k),int(g.items[d.k].rarity),int(g.settings.quality))
			else:chr_civic.deposit(a,b,String(d.k),int(g.items[d.k].rarity),int(g.settings.quality))
		elif w == 3:
			CHRONOS_ATLAS.pedestal(a, b)
		else:
			a.lib.put(b, "forest/Rock_Medium_1" if w == 1 else "ruins/template-floor-big", Vector3.DOWN * 0.11, Vector3(0.92, 0.39, 0.87))
			a.ring(b, Vector3.UP * 0.14, 1.11, "+" + colour, 0)
		if not (new_lumoria and lum_field and lum_field.has_method("deposit")) and not (new_cubarium and cub_game and cub_game.has_method("deposit")) and not new_chronos: a.product(b, Vector3.UP * (0.63 if w == 2 else 0.25), d.k, 2.81)
		a.solid(b, Vector3.UP * 0.65, Vector3(0.89, 1.41, 0.84), "mine:" + id, true)

func harvest(id):
	var vein = id.begins_with("vein")
	if s.mined.get(id, 0) > s.time: return false
	if not vein and not deposits.has(id): return false
	if id.ends_with("_atlas_n") and not g.flag("area" + str(w)): return false
	var k = ("k10" if s.event == 3 else "k0") if vein else deposits[id].k
	var n = g.cutter_yield() + int(s.event == w + 1) + int(deposits.has(id) and deposits[id].i > 11 and rng.randf() < 0.3)
	if g.items[k].rarity >= 4 and s.tool < 2: return g.msg("Требуется резак II • улучшения в управлении")
	if not g.take(k, n):
		if n == 1 or not g.take(k): return false
		n = 1
	s.mined[id] = s.time + (65 + g.items[k].rarity * 18) * g.cutter_regrowth()
	if vein: last_stage = -1
	g.msg("+%d   %s" % [n, g.items[k].name])
	g.effect.emit("mine" if w == 2 else "pick")
	refresh()
	return true

func local_rate(pos):
	if w != 3: return 1.0
	if pos.distance_to(Vector3(-6, 0, 4)) < 2.1:
		if s.zone == 0:
			s.zone = 1
			g.msg("I  •  Замедление. Теперь к правому кольцу.")
		return 0.54
	if pos.distance_to(Vector3(5, 0, -3)) < 2.1:
		if s.zone == 1:
			s.zone = 2
			g.msg("II  •  Ускорение. Привод готов.")
		return 1.62
	return 1.0

var effect_time: = PORTAL_RIG.MotionTime.new()
var spin_rate: = 0.61
func update(_wall_time, dt, pos):
	var t: = effect_time.advance(dt)
	var visual_dt: = effect_time.step
	if not new_chronos or not portal_rotor.has_meta(&"chrono_drive"): portal_rotor.rotation.z += visual_dt * 0.32
	if new_cubarium and is_instance_valid(cliff):
		cliff.position.y = move_toward(cliff.position.y,cub_lock_goal,minf(float(dt),.05)*10.9)
	if new_chronos:
		local_rate(pos)
		if is_instance_valid(cliff):cliff.position.y=move_toward(cliff.position.y,chr_lock_goal,minf(float(dt),.05)*8.8)
	elif w == 3:
		CHRONOS_ATLAS.animate(atlas_motors, t)
		main_dial[0].rotation.z = - 0.62 - t * 0.052
		main_dial[1].rotation.z = -2.52 - t * 0.00433
	if s.time >= next:
		next = s.time + 1
		refresh()
	for i in actors.keys():
		var b = actors[i]
		if s.staff.has(i):
			b.base.free()
			actors.erase(i)
			continue
		var v = pos - b.base.position
		var heading: = atan2(float(v.x), float(v.z))

		var old_heading: float = b.base.rotation.y + b.body.rotation.y
		b.base.rotation.y = heading
		b.body.rotation.y = angle_difference(heading, old_heading) * exp( - visual_dt * 10.0)
		b.tag.text = g.people[i].name + ("   •   +" if s.event == 7 else "   •   ?")
		if s.event == 7: b.body.scale = Vector3.ONE * (1 + 0.045 * sin(t * 4))
		else: b.body.scale = Vector3.ONE
		a.animate(b, t * 5 + i, false, false)
		if i == 2: b.body.position.y = 0.18 + sin(t * 3) * 0.075
	if not rings.is_empty():
		var target_spin: float = (2.0 if s.event == 4 else 0.61) * local_rate(pos)
		spin_rate = lerpf(spin_rate, target_spin, 1.0 - exp( - visual_dt * 7.0))
		for b in rings: b.rotation.y += visual_dt * spin_rate
	for j in motes.size():
		var m = motes[j]
		m.rotation.y += visual_dt * (0.53 + 0.09 * sin(j * 3.8 + t * 0.64))
		if w == 1:
			m.position.y = 1.19 + 0.175 * sin(t * 1.49 + j) + 0.04 * cos(t * 2.67 + j)
			m.position.z = cos(j) * 5 + 0.32 * sin(t * 0.57 + j * 2.0)
			m.position.x = sin(j) * 7 + cos(t * 0.55 + j) * 1.15
		else:
			m.position.y = 4.8 + 0.32 * sin(t * 0.85 + j * 2.47)
			m.rotation.z = 0.4 + 0.065 * sin(t * 0.79 + j)
