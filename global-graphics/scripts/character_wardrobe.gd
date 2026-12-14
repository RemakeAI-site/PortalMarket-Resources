extends RefCounted


const MATERIAL_SHADER = preload("res://scripts/character_fabric.gdshader")
const ATLAS = preload("res://assets/people/Textures/colormap.png")
const BRASS = "c09860"
const LEATHER = "543e38"
const LINEN = "e8d4a7"
const INK = "27373d"
const GUEST_EDGE = ["afd9be", "e6bd77", "a8c9de", "e0abc7", "f0c482", "a3b8f1", "c3d693", "f7cab3"]
const WORLD_DYE = ["648451", "9b5049", "bf9448", "497e6e", "77728a", "ad693e", "40677b", "aa7742", "486c76", "695f87"]
const WORLD_EDGE = ["afcd81", "f0bb83", "f5e1a3", "9ed7bb", "c1c4cf", "f0c578", "8fd7ea", "ead697", "a1d9e3", "e2c7ee"]
const CLOTH_KEY = {
	"male-a": "5ac487", "female-b": "9065d9", "male-c": "658ed6", "female-d": "6e6b98", 
	"male-e": "f8f8fb", "female-f": "6281d0", "male-f": "5ac487", "female-a": "a072e3", 
	"alien": "f8f8fb", "female-e": "36363a", "female-c": "658ed6", "male-g": "7573a9", 
	"knight": "555472", "worker": "6281d0", "raider": "5ac487", "male-b": "fa6b41", "robot": "a3a1cd"
}

static var finishes: Dictionary = {}
static var outfits: Dictionary = {}
static var stitched: StandardMaterial3D
const CLOTH_VARIANTS = [
	["276b64", "b54131", "c58132", "434971"],
	["974141", "395b7b", "c66c49", "677641"],
	["335e83", "844356", "317568", "744e3d"],
	["78567e", "316a75", "864653", "987334"],
	["9d6d3e", "437685", "8e4751", "606737"],
	["3a5886", "ad5239", "2b756b", "956937"],
	["416b49", "76364a", "264e68", "7c573c"],
	["9f536a", "46556c", "905d35", "517267"]
]
const PIPING = ["e4d0a6", "f7cc80", "e4bd8d", "bdd8cb"]

static func decorate(a, skin: Node3D, id: int, role: bool, model: String, look: int = 0) -> void :
	var dye: String = WORLD_DYE[id] if role else CLOTH_VARIANTS[id][look]
	var edge: String = WORLD_EDGE[id] if role else (GUEST_EDGE[id] if look == 0 else PIPING[look])
	var key: = str(role) + ":" + str(id) + ":" + model + ":" + str(look)
	if not finishes.has(key):
		var mat: = ShaderMaterial.new()
		mat.shader = MATERIAL_SHADER
		mat.set_shader_parameter("atlas", ATLAS)
		mat.set_shader_parameter("dye", Color(dye))
		mat.set_shader_parameter("edge_dye", Color(edge))
		mat.set_shader_parameter("old_cloth", Color(CLOTH_KEY.get(model, dye)))
		mat.set_shader_parameter("metal_mix", 0.84 if role and id in [4, 5, 8] else 0.03)
		finishes[key] = mat
	var costume = skin.find_child("body-mesh", true, false)
	if costume is MeshInstance3D:
		for i in costume.mesh.get_surface_count():
			costume.set_surface_override_material(i, finishes[key])
	var rigs = skin.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty(): return
	var rig: Skeleton3D = rigs[0]
	if rig.find_bone("torso") < 0: return
	var attached: = BoneAttachment3D.new()
	attached.name = "CharacterWardrobe"
	rig.add_child(attached)
	attached.bone_name = "torso"
	var gear: Node3D = a.group(attached)
	if role:
		world_gear(a, gear, id, dye, edge)
		a.batch(gear)
		return
	# Existing torso details move as one piece with their bone.
	if not outfits.has(key):
		visitor_gear(a, gear, id, dye, edge)
		_sew(gear, key)
	_wear(gear, key)
	# Both smooth short cuts have a free crown. Preserve all original hats,
	# ponytails and fringes; never mount anything across the eyes or glasses.
	if model not in ["male-a", "male-e", "male-f"] or rig.find_bone("head") < 0: return
	var cap := BoneAttachment3D.new()
	cap.name = "VisitorHat"
	rig.add_child(cap)
	cap.bone_name = "head"
	var hat := key + ":hat"
	if not outfits.has(hat):
		if model == "male-e":
			a.part(cap, "ball", Vector3(0, .302, 0), Vector3(.444, .183, .443), dye)
			a.part(cap, "tube", Vector3(0, .299, 0), Vector3(.46, .06, .46), dye)
			a.part(cap, "tube", Vector3(0, .291, 0), Vector3(.463, .011, .463), edge)
			a.ball(cap, Vector3(0, .396, 0), Vector3.ONE * .061, edge)
		else:
			var felt := "324554" if model == "male-f" else dye
			a.part(cap, "pot", Vector3(0, .312, 0), Vector3(.468, .087, .472), felt)
			a.part(cap, "tube", Vector3(0, .284, 0), Vector3(.422, .025, .423), INK)
			a.part(cap, "tube", Vector3(0, .282, .123), Vector3(.337, .016, .264), felt, Vector3(.09, 0, 0))
			a.part(cap, "tube", Vector3(0, .304, 0), Vector3(.432, .009, .435), edge)
			a.ball(cap, Vector3(0, .357, 0), Vector3(.041, .018, .041), edge)
		_sew(cap, hat)
	_wear(cap, hat)

# Cache a single solid vertex-coloured draw per rigid accessory set. Customer
# details are all opaque and non-emissive. Staff materials remain untouched.
static func _sew(group: Node3D, key: String) -> void:
	if not stitched:
		stitched = StandardMaterial3D.new()
		stitched.vertex_color_use_as_albedo = true
		stitched.vertex_color_is_srgb = true
		stitched.roughness = .86
		stitched.metallic_specular = .22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in group.get_children():
		var m := part as MeshInstance3D
		if not m: continue
		var streams := m.mesh.surface_get_arrays(0)
		var pts: PackedVector3Array = streams[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = streams[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = streams[Mesh.ARRAY_INDEX]
		var normal_xform := m.transform.basis.inverse().transposed()
		st.set_color(m.material_override.albedo_color)
		for index in indices:
			st.set_normal((normal_xform * normals[index]).normalized())
			st.add_vertex(m.transform * pts[index])
		m.free()
	st.index()
	outfits[key] = st.commit()

static func _wear(group: Node3D, key: String) -> void:
	var m := MeshInstance3D.new()
	m.mesh = outfits[key]
	m.material_override = stitched
	group.add_child(m)

static func visitor_gear(a, g: Node3D, i: int, dye: String, edge: String) -> void :

	match i:
		0, 3:
			crossbody(a, g, dye, edge, i == 3)
			a.box(g, Vector3( - 0.06, 0.132, 0.134), Vector3(0.048, 0.027, 0.014), edge, Vector3(0, 0, - 0.17))
		1, 5:
			scarf(a, g, dye, edge, i == 5)
			pin(a, g, Vector3( - 0.066, 0.116, 0.135), edge)
		2, 6:
			vest(a, g, dye, edge)
			a.box(g, Vector3(0.065, 0.106, 0.141), Vector3(0.049, 0.052, 0.023), INK)
		_:
			a.box(g, Vector3(0, 0.154, 0.088), Vector3(0.149, 0.027, 0.109), edge)
			a.box(g, Vector3(0.031, 0.109, 0.131), Vector3(0.07, 0.071, 0.025), dye, Vector3(0, 0, - 0.24))
			pin(a, g, Vector3(0.027, 0.142, 0.149), edge)

static func world_gear(a, g: Node3D, i: int, dye: String, edge: String) -> void :

	match i:
		0:
			vest(a, g, dye, edge)
			a.box(g, Vector3(0, 0.09, - 0.141), Vector3(0.161, 0.177, 0.054), LEATHER)
			for side in [-1, 1]:
				a.part(g, "gem", Vector3(0.042 * float(side), 0.132, 0.151), Vector3(0.043, 0.085, 0.023), edge, Vector3(0, 0, - 0.5 * float(side)))
			pin(a, g, Vector3(0, 0.101, 0.164), LINEN)
		1:
			crossbody(a, g, dye, edge, true)
			var basket: Node3D = a.group(g, Vector3( - 0.098, 0.041, - 0.028))
			a.part(basket, "pot", Vector3(0, 0.008, 0), Vector3(0.109, 0.094, 0.116), BRASS)
			a.part(basket, "cap", Vector3(0, 0.067, 0), Vector3(0.105, 0.037, 0.103), edge)
			a.ball(basket, Vector3(0.012, 0.085, 0.0), Vector3(0.045, 0.017, 0.041), LINEN)
		2:
			crossbody(a, g, dye, edge, false)
			for side in [-1, 1]:
				a.part(g, "gem", Vector3(0.082 * float(side), 0.145, - 0.143), Vector3(0.1, 0.155, 0.029), edge + "cf", Vector3(0, 0, 0.51 * float(side)))
			a.part(g, "gem", Vector3(0, 0.116, 0.15), Vector3(0.056, 0.067, 0.028), "+" + edge)
		3:
			scarf(a, g, dye, edge, true)
			for j in 3:
				a.part(g, "gem", Vector3(0.046 + j * 0.026, 0.126 - j * 0.026, 0.148), Vector3(0.033, 0.077, 0.022), edge, Vector3(0, 0, 0.45))
		4:
			vest(a, g, dye, edge)
			for side in [-1, 1]:
				a.part(g, "gem", Vector3(0.111 * float(side), 0.119, 0.046), Vector3(0.088, 0.09, 0.134), dye, Vector3(0, 0.18 * float(side), 0.0))
			a.part(g, "gem", Vector3(0, 0.113, 0.154), Vector3(0.083, 0.084, 0.049), edge)
		5:
			vest(a, g, dye, edge)
			for x in [ - 0.056, - 0.004, 0.047]:
				a.box(g, Vector3(x, 0.049, 0.133), Vector3(0.031, 0.061, 0.025), BRASS)
				a.part(g, "cap", Vector3(x, 0.084, 0.136), Vector3(0.02, 0.031, 0.023), edge)
			a.box(g, Vector3(0.054, 0.133, 0.154), Vector3(0.075, 0.039, 0.037), INK)
		6:
			crossbody(a, g, dye, edge, true)
			for j in 3:
				a.part(g, "gem", Vector3(0.036 + j * 0.027, 0.098 + j * 0.018, 0.148), Vector3(0.035, 0.065, 0.044), "+" + edge, Vector3(0.16, 0.27, 0.11))
		7:
			vest(a, g, dye, edge)
			medallion(a, g, Vector3(0, 0.123, 0.149), edge)
			a.box(g, Vector3(0.057, 0.071, 0.142), Vector3(0.055, 0.014, 0.017), BRASS, Vector3(0, 0, - 0.45))
		8:
			a.box(g, Vector3(0, 0.111, 0.154), Vector3(0.153, 0.087, 0.032), INK)
			for j in 3:
				a.box(g, Vector3( - 0.044 + j * 0.044, 0.114, 0.174), Vector3(0.024, 0.043, 0.012), "+" + edge)
			for side in [-1, 1]:
				a.box(g, Vector3(0.091 * float(side), 0.088, 0.131), Vector3(0.039, 0.077, 0.039), BRASS)
		9:
			scarf(a, g, dye, edge, true)
			var field_book: Node3D = a.group(g, Vector3(0.087, 0.073, 0.12))
			field_book.rotation.z = - 0.23
			a.box(field_book, Vector3.ZERO, Vector3(0.096, 0.126, 0.037), LEATHER)
			a.box(field_book, Vector3(0, 0.004, 0.021), Vector3(0.084, 0.111, 0.011), LINEN)
			a.box(field_book, Vector3(0, - 0.028, 0.029), Vector3(0.085, 0.021, 0.013), dye)
			pin(a, g, Vector3( - 0.067, 0.137, 0.146), edge)

static func vest(a, g: Node3D, dye: String, edge: String) -> void :
	for side in [-1, 1]:
		var sx: = float(side)
		a.box(g, Vector3(0.062 * sx, 0.099, 0.13), Vector3(0.043, 0.159, 0.024), dye, Vector3(0, 0, 0.12 * sx))
		a.box(g, Vector3(0.063 * sx, 0.125, 0.146), Vector3(0.019, 0.059, 0.009), edge, Vector3(0, 0, 0.12 * sx))
	a.box(g, Vector3(0, 0.032, 0.124), Vector3(0.173, 0.025, 0.048), INK)
	a.box(g, Vector3(0, 0.032, 0.156), Vector3(0.056, 0.033, 0.016), BRASS)

static func scarf(a, g: Node3D, dye: String, edge: String, left: bool) -> void :
	a.box(g, Vector3(0, 0.156, 0.057), Vector3(0.213, 0.03, 0.201), dye)
	var sign_x: = -1.0 if left else 1.0
	a.box(g, Vector3(0.04 * sign_x, 0.106, 0.137), Vector3(0.061, 0.108, 0.019), dye, Vector3(0, 0, sign_x * - 0.19))
	a.box(g, Vector3(0.051 * sign_x, 0.062, 0.141), Vector3(0.059, 0.017, 0.019), edge, Vector3(0, 0, sign_x * - 0.19))

static func crossbody(a, g: Node3D, dye: String, edge: String, left: bool) -> void :
	var sign_x: = -1.0 if left else 1.0
	a.box(g, Vector3(0, 0.103, 0.124), Vector3(0.034, 0.188, 0.021), LEATHER, Vector3(0, 0, 0.48 * sign_x))
	a.box(g, Vector3(0.071 * sign_x, 0.06, 0.139), Vector3(0.119, 0.078, 0.05), dye, Vector3(0, 0, - 0.12 * sign_x))
	a.box(g, Vector3(0.071 * sign_x, 0.089, 0.169), Vector3(0.096, 0.027, 0.01), edge, Vector3(0, 0, - 0.12 * sign_x))
	a.box(g, Vector3(0.076 * sign_x, 0.061, 0.17), Vector3(0.022, 0.027, 0.016), BRASS)

static func pin(a, g: Node3D, point: Vector3, accent: String) -> void :
	a.part(g, "gem", point, Vector3(0.037, 0.045, 0.02), accent, Vector3(0, 0, 0.12))

static func medallion(a, g: Node3D, point: Vector3, accent: String) -> void :
	var dial: MeshInstance3D = a.tube(g, point, Vector3(0.085, 0.025, 0.085), BRASS)
	dial.rotation.x = PI * 0.5
	var glass: MeshInstance3D = a.tube(g, point + Vector3.BACK * 0.015, Vector3(0.063, 0.015, 0.063), INK)
	glass.rotation.x = PI * 0.5
	a.box(g, point + Vector3(0, 0.008, 0.024), Vector3(0.009, 0.049, 0.012), accent, Vector3(0, 0, - 0.48))

static func lantern(a, actor: Node3D, i: int) -> void :
	var body: Node3D = a.group(actor)
	body.name = "LanternBody"
	a.ball(body, Vector3(0, - 0.012, - 0.079), Vector3(0.373, 0.25, 0.355), "956344")
	a.ball(body, Vector3(0, 0.022, 0.105), Vector3(0.328, 0.222, 0.236), "d99d57")
	var glow: String = ["+f7c95a", "+dfa265", "+d0ce6c"][i % 3]
	a.ball(body, Vector3(0, - 0.038, - 0.131), Vector3(0.267, 0.143, 0.216), glow)
	for side in [-1, 1]:
		var sx: = float(side)
		var wing: MeshInstance3D = a.part(body, "gem", Vector3(sx * 0.195, 0.105, - 0.054), Vector3(0.288, 0.086, 0.173), "c8fff2ae", Vector3(0.18, 0, 0.43 * sx))
		wing.name = "WingLeft" if side < 0 else "WingRight"
		a.ball(body, Vector3(sx * 0.073, 0.04, 0.203), Vector3(0.066, 0.077, 0.045), INK)
		a.ball(body, Vector3(sx * 0.068, 0.058, 0.222), Vector3(0.019, 0.022, 0.016), "fff3d4")
		a.beam(body, Vector3(sx * 0.049, 0.101, 0.08), Vector3(sx * 0.126, 0.219, 0.12), 0.014, "79533b")
		a.ball(body, Vector3(sx * 0.126, 0.22, 0.12), Vector3.ONE * 0.042, glow)
