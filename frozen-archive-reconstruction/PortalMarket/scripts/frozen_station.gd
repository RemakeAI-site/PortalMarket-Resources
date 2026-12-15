extends Node3D
## Polar research facility • ID5. Static geometry is generated offline from
## qa/frozen_station_models.gd; opening the shop never pulls in this resource.
const BAKED := "res://scripts/frozen_station_models.res"
const KEY := "PolarStation"
const DOOR := Vector3(-15, 1.33, 2.74)
const DECK := Vector3(-12.4, 1.42, -23.3)
const WIDTH := 2.4
const TRAVEL := 1.224

signal seal_moving(opening:bool)
signal seal_end(opened:bool)

var aperture := 0.0
var demand := false
var leaves: Array[Node3D] = []
var status: MeshInstance3D
var rotors: Array[Node3D] = []
var receiver: Node3D
var cursor: Node3D
var t := 0.0
var level := 1

static func build(_a, root:Node3D, q:int) -> void:
	if not is_instance_valid(root) or root.has_node(KEY): return
	var model := load(BAKED) as PackedScene
	if model == null: return
	var shell = new()
	shell.name = KEY
	var group := model.instantiate() as Node3D
	shell.add_child(group)
	shell.leaves.append(group.get_node("Laboratory/WestSeal"))
	shell.leaves.append(group.get_node("Laboratory/EastSeal"))
	shell.status = group.get_node("Laboratory/EntrySignal")
	shell.rotors.append(group.get_node("Laboratory/Exhaust"))
	shell.rotors.append(group.get_node("NorthernLookout/WindCups"))
	shell.receiver = group.get_node("Laboratory/Receiver")
	shell.cursor = group.get_node("NorthernLookout/WindCursor")
	root.add_child(shell)
	shell.set_quality(q)

static func quality(_app,root:Node3D,q:int) -> void:
	var station := root.get_node_or_null(KEY)
	if station: station.set_quality(q)

func set_quality(q:int) -> void:
	level = clampi(q,0,2)
	for light in find_children("*","Light3D",true,false):
		light.visible = level > 0
	for part in find_children("*Detail","GeometryInstance3D",true,false):
		part.visibility_range_end = [10.0,17.0,24.0][level]
		part.visibility_range_end_margin = 1.2

func _physics_process(dt:float) -> void:
	if not is_visible_in_tree(): return
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var eye := to_local(camera.global_position)
	var delta := eye-DOOR
	# Hysteresis keeps the hatch quiet if a player pauses near the sensor.
	# Door collision follows each real leaf; the fixed wall has a 2.4 m gap.
	var nearby := absf(delta.x)<(2.15 if demand else 1.82) and absf(delta.z)<(3.08 if demand else 2.55) and absf(delta.y)<1.70
	if nearby != demand:
		demand = nearby
		seal_moving.emit(demand)
		status.visible = demand
	var target := 1.0 if demand else 0.0
	if aperture != target:
		aperture = move_toward(aperture, target, dt*(2.85 if demand else 1.4))
		# Player already in doorway on save restore or a teleport.
		if demand and absf(delta.z)<.55 and absf(delta.x)<1.56: aperture = 1.0
		var amount := TRAVEL*smoothstep(0.0,1.0,aperture)
		leaves[0].position.x = -amount
		leaves[1].position.x = amount
		if aperture == target: seal_end.emit(demand)
	t = fmod(t+dt, TAU*100.)
	if delta.length_squared()<([121.0,361.0,1000.0][level]):
		rotors[0].rotation.z = fmod(5.8*t, TAU)
		receiver.rotation.y = .87+.27*sin(t*.17)
	if eye.distance_squared_to(DECK)<([144.0,450.0,1296.0][level]):
		rotors[1].rotation.y = fmod(3.7*t+.38*sin(2.12*t), TAU)
		if eye.distance_squared_to(DECK)<64.:
			cursor.position.x = -.338+.532*sin(t*1.03)
