extends RefCounted
## Title-only animation. No wait, input capture or moving hit areas on the menu.
## The entry seal exists only while Main is actually preparing a destination.

# A short-lived listener lets the very first click, tap or key finish the
# reveal AND reach the underlying command in the same event dispatch.
class Arrival extends Node:
	var layers: Array[Control] = []
	var mark: Control
	var age := 0.0

	func reveal(item: Control) -> void:
		if is_instance_valid(item): layers.append(item)

	func _input(event: InputEvent) -> void:
		if event.is_pressed(): finish()

	func _process(delta: float) -> void:
		age += delta
		if age >= 0.30 or not get_parent().is_visible_in_tree():
			finish()
		else:
			paint()

	func paint() -> void:
		if is_instance_valid(mark):
			var rest := pow(maxf(0.0, 1.0 - age / 0.26), 3.0)
			mark.pivot_offset = mark.size * Vector2(0.5, 0.83)
			mark.scale = Vector2.ONE * (1.0 - 0.055 * rest)
			mark.modulate.a = 1.0 - 0.36 * rest
		for i in layers.size():
			var layer := layers[i]
			if not is_instance_valid(layer): continue
			var start := minf(0.018 * i, 0.09)
			var t := clampf((age - start) / 0.20, 0.0, 1.0)
			layer.modulate.a = 1.0 - (0.22 if i == 0 else 0.49) * (1.0 - t) * (1.0 - t)

	func finish() -> void:
		if is_queued_for_deletion(): return
		age = 1.0
		paint()
		set_process_input(false)
		set_process(false)
		queue_free()

static func install(root: Control, actions: Array, reduced: bool) -> void:
	if reduced or not is_instance_valid(root) or root.has_meta(&"title_motion"): return
	root.set_meta(&"title_motion", true)
	var intro := Arrival.new()
	intro.name = "TitleArrival"
	intro.mark = root.get_node_or_null("Identity")
	for b in actions:
		if not b is BaseButton: continue
		intro.reveal(b)
		# The native button still owns its pressed, hover and focus styles.
		b.mouse_entered.connect(_accent.bind(b, 1.0))
		b.mouse_exited.connect(_accent.bind(b, 0.0))
		b.button_down.connect(_accent.bind(b, -0.55))
		b.button_up.connect(_release.bind(b))
		b.focus_entered.connect(_accent.bind(b, 1.0))
		b.focus_exited.connect(_accent.bind(b, 0.0))
	intro.reveal(root.get_node_or_null("Footer"))
	root.add_child(intro)
	intro.paint()

static func _release(b: BaseButton) -> void:
	_accent(b, 1.0 if b.is_hovered() or b.has_focus() else 0.0)

static func _accent(b: BaseButton, target: float) -> void:
	if b.disabled or not b.is_inside_tree() or not b.is_visible_in_tree(): return
	var old: Tween = b.get_meta(&"title_tween", null) if b.has_meta(&"title_tween") else null
	if old and old.is_valid(): old.kill()
	var from := float(b.get_meta(&"title_nudge", 0.0))
	if is_equal_approx(from, target): return
	var tween := b.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	b.set_meta(&"title_tween", tween)
	tween.tween_method(_nudge.bind(b), from, target, 0.065 if target < 0.0 else 0.14)

static func _nudge(value: float, b: BaseButton) -> void:
	b.set_meta(&"title_nudge", value)
	b.queue_redraw()

# This hook is only for opening subpages from the front door, never for
# in-game panels, slider refreshes or orientation changes.
static func present_panel(panel: Control, reduced: bool) -> void:
	if reduced or not is_instance_valid(panel): return
	panel.modulate.a = 0.68
	panel.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(panel, "modulate:a", 1.0, 0.14)

# Ten inset stones, one per world, and the same ringed star as the O in
# PORTAL. No screenshot copies, postprocess shaders or asset dependencies.
class Passage extends Control:
	var cool := false
	var caption := ""
	var last_focus: Control
	var elapsed := 0.0
	var pending := 0.0

	func _gui_input(_event: InputEvent) -> void:
		accept_event()

	func _process(delta: float) -> void:
		pending += delta
		if pending < 1.0 / 24.0: return
		elapsed += pending
		pending = 0.0
		queue_redraw()

	func _draw() -> void:
		if size.x < 1 or size.y < 1: return
		var brass := Color("e6bc84")
		var mint := Color("a4e9ed")
		var accent := mint if cool else brass
		var light := brass if cool else mint
		var ink := Color("06141b") if cool else Color("171715")
		var pixel := size.x / maxf(float(get_window().size.x), 1.0)
		var unit := minf(minf(size.x / 390.0, size.y / 390.0), maxf(size.y / 648.0, pixel))
		var c := (size * 0.5 - Vector2(0, 25.0 * unit)).round()
		draw_rect(Rect2(Vector2.ZERO, size), Color(ink, 0.89))
		var fold := 1.0 - 0.11 * pow(maxf(0.0, 1.0 - elapsed / 0.21), 3.0)
		var u := unit * fold
		var r := 48.0 * u
		for i in range(7, 0, -1):
			draw_circle(c, (49 + i * i * 1.45) * u, Color(accent, 0.019))
		draw_circle(c, r, ink, true, -1, true)
		draw_arc(c, r, 0, TAU, 96, Color(accent, 0.74), 1.4 * u, true)
		draw_arc(c, 39 * u, 0, TAU, 80, Color(accent, 0.45), u, true)
		var needle := -1.26 + 2.45 * elapsed
		draw_arc(c, 43.5 * u, needle - 0.66, needle, 18, accent, 1.6 * u, true)
		draw_circle(c + Vector2.from_angle(needle) * 43.5 * u, 2.4 * u, Color("fff0d7"), true, -1, true)
		for i in 10:
			var dir := Vector2.from_angle(TAU * i / 10.0 - PI * 0.5)
			var side := dir.orthogonal() * 2.8 * u
			var p := c + dir * r
			draw_colored_polygon(PackedVector2Array([p - side, p - dir * 4.7 * u, p + side, p + dir * 4.7 * u]), accent)
		# Curved orbit passes behind the illuminated core.
		draw_set_transform(c, -0.41, Vector2(u, 0.275 * u))
		draw_arc(Vector2.ZERO, 34, 0, TAU, 64, accent, 2.2, true)
		draw_set_transform(Vector2.ZERO)
		draw_circle(c, 12 * u, ink)
		var ray := 1.0 + 0.045 * sin(elapsed * 3.2)
		var star := PackedVector2Array()
		for xy in [Vector2(0,-26), Vector2(4,-5), Vector2(18,0), Vector2(4,5), Vector2(0,26), Vector2(-4,5), Vector2(-18,0), Vector2(-4,-5)]:
			star.append(c + xy * u * ray)
		draw_colored_polygon(star, light)
		draw_line(c - Vector2(0,13) * u, c + Vector2(0,13) * u, Color("fff8df"), 1.5 * u, true)
		var font := get_theme_default_font()
		var pt := maxi(11, roundi(21 * unit))
		var span := size.x * 0.90
		while pt > 11 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > span:
			pt -= 1
		var baseline := c.y + 77 * unit + font.get_ascent(pt) * 0.5
		draw_string(font, Vector2(size.x * 0.05, baseline).round(), caption, HORIZONTAL_ALIGNMENT_CENTER, span, pt, Color("fff0d7"))

static func begin_entry(host: Node, cool: bool, reduced: bool, caption: String = "Открываем магазин…") -> Control:
	if not is_instance_valid(host) or not host.is_inside_tree(): return null
	var seal := Passage.new()
	seal.name = "EntrySeal"
	seal.cool = cool
	seal.caption = caption
	seal.last_focus = host.get_viewport().gui_get_focus_owner()
	seal.mouse_filter = Control.MOUSE_FILTER_STOP
	seal.focus_mode = Control.FOCUS_ALL
	host.add_child(seal)
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.set_process(not reduced)
	seal.grab_focus()
	return seal

static func end_entry(curtain: Control, failed: bool = false) -> void:
	if not is_instance_valid(curtain) or curtain.is_queued_for_deletion(): return
	curtain.set_process(false)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.hide()
	if failed and curtain is Passage:
		var old: Control = curtain.last_focus
		if is_instance_valid(old) and old.is_inside_tree() and old.is_visible_in_tree():
			old.grab_focus()
	curtain.queue_free()
