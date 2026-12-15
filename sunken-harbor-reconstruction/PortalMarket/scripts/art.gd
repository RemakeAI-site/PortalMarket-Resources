extends RefCounted

const ExpeditionProducts = preload("res://scripts/expedition_products.gd")
const WARDROBE = preload("res://scripts/character_wardrobe.gd")

var expedition_finds = preload("res://scripts/expedition_finds.gd").new()
var world_relics = preload("res://scripts/world_relics.gd").new()
var workshop_goods = preload("res://scripts/workshop_goods.gd").new()
var chronos_goods = preload("res://scripts/chronos_goods.gd").new()
var cubarium_goods = preload("res://scripts/cubarium_goods.gd").new()
var lumoria_goods = preload("res://scripts/lumoria_goods.gd").new()
var supply = preload("res://scripts/supply_art.gd").new()
var lib = preload("res://scripts/library.gd").new()
var meshes = {}
var mats = {}
var db
var context_targets = preload("res://scripts/context_targets.gd").new()
const WOOD = "d39b66"
const STEEL = "344656"
const WHITE = "f6f3e8"
const MINT = "49e5cc"
const DARK = "182939"
const GOLD = "ffc264"

func _init(game):
	db = game

func group(parent, p = Vector3.ZERO):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func mat(code):
	if code is Material: return code
	if mats.has(code): return mats[code]
	var m = StandardMaterial3D.new()
	var s = str(code)
	var c = Color.from_string(s.trim_prefix("+"), Color.WHITE)
	m.albedo_color = c
	m.roughness = 0.86
	m.metallic_specular = 0.22
	if c.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if s.begins_with("+"):
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.72
	mats[code] = m
	return m

func shape(t):
	if meshes.has(t): return meshes[t]
	var mesh
	match t:
		"ball", "gem":
			mesh = SphereMesh.new()
			mesh.height = 1.0
			mesh.radius = 0.5
			mesh.radial_segments = 12 if t == "ball" else 6
			mesh.rings = 6 if t == "ball" else 1
		"tube", "cone", "pot", "cap":
			mesh = CylinderMesh.new()
			mesh.height = 1
			mesh.radial_segments = 12
			mesh.bottom_radius = 0.38 if t == "pot" else 0.5
			mesh.top_radius = {"tube": 0.5, "cone": 0, "pot": 0.5, "cap": 0.27}[t]
		"ring":
			mesh = TorusMesh.new()
			mesh.outer_radius = 0.5
			mesh.inner_radius = 0.39
			mesh.rings = 32
			mesh.ring_segments = 8
		_: mesh = BoxMesh.new()
	meshes[t] = mesh
	return mesh

func part(parent, t, p, d, c, rot = Vector3.ZERO):
	var m = MeshInstance3D.new()
	m.mesh = shape(t)
	m.material_override = mat(c)
	parent.add_child(m)
	m.transform = Transform3D(Basis.from_euler(rot).scaled_local(d), p)
	if str(c).begins_with("+") or m.material_override.albedo_color.a < 1: m.cast_shadow = 0
	return m

func box(parent, p, d, c, rot = Vector3.ZERO):
	return part(parent, "box", p, d, c, rot)

func ball(parent, p, d, c):
	return part(parent, "ball", p, d, c)

func tube(parent, p, d, c):
	return part(parent, "tube", p, d, c)

func ring(parent, p, r, c, tilt = PI / 2):
	return part(parent, "ring", p, Vector3.ONE * r, c, Vector3(tilt, 0, 0))

func beam(parent, a, b, w, c):
	var v = b - a
	var m = tube(parent, (a + b) * 0.5, Vector3(w, v.length(), w), c)
	m.quaternion = Quaternion(Vector3.UP, v.normalized())
	return m

func label(parent, p, txt, width = 0.004, col = "ffffff", yaw = 0.0):
	var l = Label3D.new()
	parent.add_child(l)
	l.position = p
	l.rotation.y = yaw
	l.text = txt
	l.font_size = 40
	l.modulate = Color(col)
	l.pixel_size = width
	l.outline_size = 7
	l.outline_modulate = Color("202f3b")
	l.double_sided = false
	return l

func solid(parent, p, d, action = "", only = false):
	var b = StaticBody3D.new()
	parent.add_child(b)
	b.position = p
	b.collision_layer = 2 if only else 1
	if action != "":
		b.set_meta("use", action)
		context_targets.track(b, action)
	var c = CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = d
	b.add_child(c)
	return b

func wall(parent, p, d, c, action = ""):
	box(parent, p, d, c)
	return solid(parent, p, d, action)


func has_surface_overrides(mesh_instance: MeshInstance3D) -> bool:
	for i in mesh_instance.get_surface_override_material_count():
		if mesh_instance.get_surface_override_material(i) != null:
			return true
	return false

func batch(parent):
	var groups = {}
	for m in parent.get_children():
		if m is MeshInstance3D and not has_surface_overrides(m):
			var id = str(m.mesh.get_instance_id()) + "_" + str(m.material_override.get_instance_id() if m.material_override else 0)
			if not groups.has(id): groups[id] = []
			groups[id].append(m)
	for nodes in groups.values():
		if nodes.size() < 3: continue
		var m = MultiMeshInstance3D.new()
		parent.add_child(m)
		var data = MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = nodes[0].mesh
		data.instance_count = nodes.size()
		m.material_override = nodes[0].material_override
		m.cast_shadow = nodes[0].cast_shadow
		for i in nodes.size():
			data.set_instance_transform(i, nodes[i].transform)
			nodes[i].free()
		m.multimesh = data

func sparks(parent, p, c, n = 12, r = 0.45, h = 1.2):
	var fx = CPUParticles3D.new()
	parent.add_child(fx)
	fx.position = p
	fx.amount = n
	fx.lifetime = 2.2
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = r
	fx.direction = Vector3.UP
	fx.initial_velocity_min = 0.1
	fx.initial_velocity_max = h * 0.52
	fx.gravity = Vector3.ZERO
	fx.mesh = shape("gem")
	fx.material_override = mat("+" + str(c).trim_prefix("#"))
	fx.scale_amount_min = 0.018
	fx.scale_amount_max = 0.069
	fx.cast_shadow = 0
	return fx

func plant(parent, p, f = 1.0, c = "54ac74", pot = true):
	var id = "home/pottedPlant" if pot else "forest/Fern_1"
	lib.put(parent, id, p, f if pot else f * 0.78)

func mushroom(parent, p, h, c):
	lib.put(parent, "forest/Mushroom_Common", p, h, p.x * 0.8, c)

const AlchemyTrade = preload("res://scripts/alc_trade.gd")

func product(parent, p, k, f = 1.0):
	if AlchemyTrade.handles(str(k)): return AlchemyTrade.product(self,parent,p,str(k),float(f))
	var b = group(parent, p)
	b.scale = Vector3.ONE * f
	var relic_world: int = world_relics.world_for(k)
	if relic_world > 0:
		world_relics.material = ExpeditionProducts.product_material()
		world_relics.put(b, relic_world)
		_fit_on_deck(parent, b)
		return b
	var id = int(k.substr(1))
	match int(db.items[k].origin):
		0: supply.put(b, id)
		1: lumoria_goods.put(b, id)
		2: cubarium_goods.put(b, id)
		3: chronos_goods.put(b, id)
		4: workshop_goods.put(b, id)
		_:
			var it: Dictionary = db.items[k]
			if int(it.origin) >= 5:
				expedition_finds.material = ExpeditionProducts.product_material()
				var sku: int = int(it.origin) * 10 + int(k.get_slice("_", 1))
				# Sunken fish need their own range; x7_10 must not alias the Storm loot.
				if int(it.origin)==7 and str(k).begins_with("hf_"):
					sku = 700 + clampi(int(str(k).get_slice("_",1)),1,39)
				expedition_finds.put(b,sku)
			else: push_error("Unsupported product origin for " + k)
	_fit_on_deck(parent, b)
	return b

# Only shop.gd's stocked racks own both metadata keys. Keep identical meshes, LODs
# and shelf slots. Their reparent/batch step preserves these local transforms.
func _fit_on_deck(parent: Node3D, model: Node3D) -> void:
	if not parent.has_meta("slots") or not parent.has_meta("assortment"): return
	if model.get_child_count() != 1: return
	var piece := model.get_child(0) as MeshInstance3D
	if not piece or not piece.mesh: return
	var bounds: AABB = piece.transform * piece.mesh.get_aabb()
	var span := bounds.size.max(Vector3.ONE * 0.0001)
	# Top deck to cornice: .3145 m. Give the lower shelves more facing area
	# while clearing the centre price rail, glazing and .451 m neighbour pitch.
	var limit := 0.289 if model.position.y > 1.6 else 0.353
	var fit := minf(model.scale.x * 1.26, minf(limit / span.y, minf(0.376 / span.x, 0.295 / span.z)))
	model.scale = Vector3.ONE * fit
	# Face every carton and find toward the same line just behind the oak lip.
	model.position.y -= bounds.position.y * fit
	model.position.z = 0.206 - bounds.end.z * fit

func carton(parent, p, k):
	var b = group(parent, p)
	lib.put(b, "home/cardboardBoxClosed", Vector3.ZERO, Vector3(0.58, 0.4, 0.46))
	box(b, Vector3(0, 0.204, 0.234), Vector3(0.26, 0.126, 0.009), WHITE)
	box(b, Vector3( - 0.06, 0.204, 0.24), Vector3(0.088, 0.09, 0.005), db.items[k].color)
	for i in 5: box(b, Vector3(0.012 + i * 0.019, 0.204, 0.24), Vector3(0.009, 0.072, 0.005), DARK)
	return b

const GUESTS = ["male-a", "female-b", "male-c", "female-d", "male-e", "female-f", "male-f", "female-a"]
const CREW = ["alien", "female-e", "female-c", "male-g", "knight", "worker", "raider", "male-b", "robot", "female-a"]

# Looks cycle separately per customer profile, without touching game RNG, IDs or saves.
var _looks := [0,0,0,0,0,0,0,0]
const VISITORS = [
	[0,1,4,5], [1,6,3,7], [2,3,0,4], [3,0,7,1],
	[4,5,0,3], [5,4,1,0], [6,7,4,1], [7,2,5,6]
]
func actor(parent, i, friend):
	var b = group(parent)
	var body = group(b)
	var look: int = 0
	if not friend:
		look = _looks[i]
		_looks[i] = (look + 1) % 4
	var variant = CREW[i] if friend else GUESTS[VISITORS[i][look]]
	var skin = lib.scene("people/character-" + variant)
	if not skin: skin = lib.scene("people/character-male-a")
	var height = [1.23, 1.37, 1.04, 1.56, 1.75, 1.51, 1.47, 1.54, 1.45, 1.55][i] if friend else 1.57 + 0.034 * (i % 4)
	if not friend: height *= [1.0, 0.966, 1.027, 0.987][look]
	body.add_child(skin)
	skin.scale = Vector3.ONE * height / 0.672
	WARDROBE.decorate(self, skin, i, friend, variant, look)
	var player = skin.find_child("AnimationPlayer", true, false)
	if player:
		for clip in ["idle", "walk", "holding-both"]:
			if player.has_animation(clip):
				player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if friend:
		var col = db.people[i].color
		var emblem = ring(body, Vector3.UP * 0.021, 0.454, "+" + col, 0)
		emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cargo = group(body, Vector3(0, height * 0.4, 0.47))
	var shadow = ball(b, Vector3(0, 0.014, 0), Vector3(0.71, 0.012, 0.51), "0d172534")
	shadow.cast_shadow = 0
	return {"base": b, "body": body, "player": player, "cargo": cargo, "held": "", "tag": label(body, Vector3.UP * (height + 0.35), "", 0.0038)}

func animate(r, t, moving, held, working = false):
	var player = r.player
	if not player: return
	var clip = "walk" if moving else "idle"
	if held and not moving: clip = "holding-both"
	elif working: clip = "interact-right"
	if player.current_animation != clip and player.has_animation(clip):
		player.play(clip, 0.14)

func vortex(parent, p, c):
	var b = MeshInstance3D.new()
	b.mesh = QuadMesh.new()
	b.mesh.size = Vector2.ONE * 2.08
	var material = ShaderMaterial.new()
	material.shader = preload("res://scripts/portal.gdshader")
	material.set_shader_parameter("tint", Color(c))
	b.material_override = material
	b.cast_shadow = 0
	parent.add_child(b)
	b.position = p
	return b
