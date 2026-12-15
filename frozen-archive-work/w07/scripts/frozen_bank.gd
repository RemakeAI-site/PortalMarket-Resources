extends Node3D

## «Шёлковый лёд»: polar depository, ID 5 only. All static castings and
## their lower LODs are built offline. The gameplay owner assigns actions,
## restores puzzle state and grants items; this node never edits a save.
const ATLAS := "res://scripts/frozen_bank_atlas.bin"
const EXTRACTOR := Vector3(2.65, 1.30, -20.40)
const READER := Vector3(-2.35, 1.12, -26.95)
const DECK := 2.86
const END := -22.50
const START := -17.70
const SIGNS := [-1.,1.]

var _parts := {}
var _grade := 0
var _goal := 0.
var _opening := 0.
var _empty := false
var _phase := 0.
var _active := false

static func build(_a, root:Node3D, q:int) -> Node3D:
	if root.has_node("FrozenBank"):
		return root.get_node("FrozenBank") as Node3D
	var bank := new()
	bank.name = "FrozenBank"
	root.add_child(bank)
	bank._fit()
	bank._install(q)
	return bank

func _body(tag:String, where:Vector3 = Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = tag
	b.position = where
	b.collision_mask = 0
	add_child(b)
	return b

func _block(body:StaticBody3D, centre:Vector3, size:Vector3, rot:float = 0.) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = centre
	collider.rotation.x = rot
	body.add_child(collider)

func _fit() -> void:
	var room := _body("PolarShell")
	# Separate entrance jambs: a completely open passage along x=0.
	_block(room,Vector3(0,-.076,-21.94),Vector3(11.62,.20,13.07))
	_block(room,Vector3(0,3.33,-28.11),Vector3(11.91,7.,.53))
	_block(room,Vector3(0,3.94,-15.86),Vector3(3.21,1.87,1.03))
	var walk := _body("Gallery")
	_block(walk,Vector3(0,DECK-.135,-25.83),Vector3(7.10,.27,1.94))
	_block(walk,Vector3(0,DECK+.48,-24.91),Vector3(6.88,1.05,.105))
	_block(walk,Vector3(0,DECK+.48,-26.74),Vector3(10.88,1.05,.105))
	var angle := atan2(DECK-.024,START-END)
	var length := Vector2(START-END,DECK-.024).length()
	var step_axis := Vector3.UP.rotated(Vector3.RIGHT,angle)
	var rack := _body("ColdStorage")
	for s:float in SIGNS:
		_block(room,Vector3(s*5.684,3.12,-21.91),Vector3(.58,6.55,12.76))
		_block(room,Vector3(s*3.55,2.1,-15.96),Vector3(4.05,4.4,1.08))
		# Single ramp per flight follows the upper tread edges. Visible
		# steps have no individual colliders that could catch the player.
		var mid := Vector3(s*4.34,(DECK+.024)*.5,(START+END)*.5)
		_block(walk,mid-step_axis*.118,Vector3(2.11,.236,length+.02),angle)
		_block(walk,mid+Vector3(-s*.951,.44,0),Vector3(.116,1.31,length+.14),angle)
		_block(walk,Vector3(s*4.34,DECK-.125,-24.64),Vector3(2.06,.25,4.31))
		_block(walk,Vector3(s*3.39,DECK+.48,-23.69),Vector3(.116,1.05,2.42))
		_block(walk,Vector3(s*4.37,.35,-20.56),Vector3(2.01,.70,3.94))
		_block(rack,Vector3(s*4.40,1.24,-24.62),Vector3(1.97,2.48,4.42))
		_block(rack,Vector3(s*2.65,1.24,-21.13),Vector3(1.29,2.48,1.31))
		_block(rack,Vector3(s*2.55,1.22,-27.65),Vector3(1.62,2.44,.80))
	_block(rack,Vector3(0,1.30,-27.76),Vector3(3.30,2.61,.62))
	# Keep the entire front faces hittable. Both targets are standard
	# StaticBody3D objects for the game's existing ray and touch systems.
	var machine := _body("Extractor",EXTRACTOR)
	_block(machine,Vector3(0,-.12,0),Vector3(1.09,1.68,.31))
	var reader := _body("KeyReader",READER)
	_block(reader,Vector3(0,-.33,0),Vector3(.92,1.62,.62))

func set_extractor(progress:float,spent:bool) -> void:
	_goal = clampf(progress,0.,1.)
	_empty = spent
	if _parts.has("Specimen"):
		_parts.Specimen.visible = not spent

func _install(q:int) -> void:
	_grade = clampi(q,0,2)
