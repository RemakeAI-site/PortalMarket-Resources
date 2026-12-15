extends Control


var title_label: Label
var action_label: Label
var key_label: Label
var dot_local: = Vector2.ZERO
var shown_key: = ""
var shell: PanelContainer
var accent: = Color("8ceec9")
const CARD_SIZE: = Vector2(236, 63)

func construct(ui) -> void :
	name = "WorldActionCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = CARD_SIZE
	shell = PanelContainer.new()
	add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin: StyleBoxFlat = ui.style("0b2925fa", 8, 12)
	skin.border_color = Color("8ceec9aa")
	skin.set_border_width(SIDE_LEFT, 2)
	skin.shadow_color = Color("030f0e78")
	skin.shadow_size = 9
	shell.add_theme_stylebox_override("panel", skin)
	var rows: = VBoxContainer.new()
	shell.add_child(rows)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 1)
	var top: = HBoxContainer.new()
	rows.add_child(top)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label = ui.txt(top, "", 11, "a4f5d9")
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	key_label = ui.txt(top, "", 11, "ffda96")
	action_label = ui.txt(rows, "", 17, "fff8e9")
	action_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hide()

func apply(data: Dictionary, camera: Camera3D, room: Vector2, touch_mode: bool, is_key_target: bool, dt: float) -> void :
	if data.is_empty():
		clear()
		return
	var body: StaticBody3D = data.body
	if not is_instance_valid(body) or not body.is_inside_tree() or camera.is_position_behind(body.global_position):
		clear()
		return
	var contract: bool = str(data.key).begins_with("contract:") or str(data.key).begins_with("alc:") or str(data.key).begins_with("frozen:") or str(data.key).begins_with("copper:") or str(data.key).begins_with("sunken:") or str(data.key).begins_with("storm:") or str(data.key).begins_with("amber:")
	var card_size := Vector2(minf(344.0, maxf(236.0, room.x - 44.0)), 92.0) if contract else CARD_SIZE
	if size != card_size: size = card_size
	action_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if contract else TextServer.AUTOWRAP_OFF
	action_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if contract else TextServer.OVERRUN_TRIM_ELLIPSIS
	action_label.custom_minimum_size.y = 49.0 if contract else 0.0
	action_label.max_lines_visible = 2 if contract else -1
	var anchor: Vector2 = camera.unproject_position(body.global_position)
	var favor_right: = anchor.x < room.x * 0.52
	var preferred: = anchor + Vector2(30 if favor_right else - card_size.x - 30, - card_size.y - 18)
	var safe_left: = 22.0 if preferred.y < room.y - 223.0 or not touch_mode else 220.0
	if contract: safe_left = minf(safe_left,maxf(12.0,room.x-card_size.x-24.0))
	preferred.x = clampf(preferred.x, safe_left, maxf(safe_left, room.x - card_size.x - 24))
	var overlaps_right: = preferred.x + card_size.x > room.x - 193.0
	var top: = 201.0 if overlaps_right else 115.0
	var floor_gap: = 160.0 if overlaps_right and touch_mode else 110.0
	preferred.y = clampf(preferred.y, top, maxf(top, room.y - card_size.y - floor_gap))
	var reset: bool = shown_key != data.key or not visible
	shown_key = data.key
	title_label.text = data.title
	action_label.text = data.caption
	key_label.text = ("НАЖАТЬ" if contract else "НАЖАТЬ  ↗") if touch_mode else "E" if is_key_target else ""
	position = preferred if reset else position.lerp(preferred, 1.0 - exp( - maxf(dt, 0.001) * 18.0))
	modulate.a = 0.86 if reset else minf(1, modulate.a + dt * 6.0)
	dot_local = anchor - position
	show()
	queue_redraw()

func clear() -> void :
	shown_key = ""
	hide()

func _draw() -> void :
	if shown_key.is_empty(): return
	var pin: = Vector2(clampf(dot_local.x, 15, size.x - 15), size.y)
	if dot_local.y < 0: pin.y = 0
	if dot_local.x < 0: pin = Vector2(0, clampf(dot_local.y, 13, size.y - 13))
	elif dot_local.x > size.x: pin = Vector2(size.x, clampf(dot_local.y, 13, size.y - 13))
	var bridge: = pin + Vector2(0, clampf(dot_local.y - pin.y, -14, 14))
	if pin.distance_to(dot_local) > 7:
		draw_polyline(PackedVector2Array([pin, bridge, dot_local]), Color("88f3d9aa"), 1.25, true)
		draw_circle(dot_local, 4.0, Color("11282d"))
		draw_circle(dot_local, 2.1, accent)
