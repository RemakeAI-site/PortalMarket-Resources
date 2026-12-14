extends CanvasLayer
const EXP = preload("res://scripts/expansion_progress.gd")
const HudSkin = preload("res://scripts/hud_skin.gd")
const Save = preload("res://scripts/save.gd")
const MenuSkin = preload("res://scripts/menu_skin.gd")
const BG = "101f2bf2"
const LINE = "304455"
const LIGHT = "f4f8fa"
const DIM = "b5c9d2"
const MINT = "60e7c1"
const GOLD = "ffcc83"
const cost = {"rack": 110, "glass": 180, "cold": 220}
const furniture = {"rack": "Стеллаж", "glass": "Витрина", "cold": "Холодильник"}
const modes = ["По специальности", "Выкладка", "Касса", "Уборка", "Отдых"]
const jobs = {"cash": "За кассой", "pickup": "На склад", "stock": "Выкладка", "clean": "Уборка", "guide": "Консультация", "lab": "Анализ", "boost": "Ускорение", "fix": "Ремонт", "stand": "Ожидание", "rest": "Отдых", "trip": "К порталу", "away": "В экспедиции", "return": "С добычей", "make": "Синтез", "collect": "Приём партии", "grow": "Уход за растениями", "idle": "Свободен"}
const logs = ["", "Люмория. Я вернул лесу семя. В ответ корни обвили кольцо, как провод. Кажется, этот лес питает все три двери.", "Кубариум. Под шахтой нашёл тот же узор корней, только из металла. Город стал якорем. Кто-то должен держать лавку открытой.", "Хронос. Наконец понял, где я пропал. Для вас прошли годы, для меня лишь минута. Я оставил частицу времени в каждой двери."]
const chapter = "Три кольца образуют единый мост. Лес даёт энергию, шахта держит форму, часы соединяют эпохи. На полях появилась свежая строчка. «Спасибо, что сохранили лавку. Теперь я вижу свет в её окне».\nГлава завершена • торговля продолжается."
var app
var g
var s
var page = ""
var arg
var hud
var overlay
var window
var list
var veil
var toast_box
var toast_text
var toast_until = 0
var status
var shift_status
var shortcut_i
var shortcut_q
var goal
var guide_box: PanelContainer
var guide_title: Label
var guide_body: Label
var guide_button: Button
var prompt
var quick
var return_cue: Panel
var return_arrow: Polygon2D
var balance
var event
var mobile
var stick
var knob
var use_button
var bag_button
var manage_button
var world_card
var context_finger: = -1
var context_press: = Vector2.ZERO
var context_body: StaticBody3D
var context_key: = ""
var context_cancelled: = false
var rotate
var abort
var move_id = -1
var look_id = -1
var look_from: = Vector2.ZERO
var look_buffer: = Vector2.ZERO
const TOUCH_LOOK_GAIN: = 0.0022
const TOUCH_LOOK_DAMPING: = 30.0
const STICK_DEADZONE: = 0.08
var origin = Vector2.ZERO
var icons = {}
var page_tint: = Color("77e3c3")

var scroll
var previous = []
const Gear = preload("res://scripts/equipment.gd")
const PackArt = preload("res://scripts/field_pack.gd")
const CutterArt = preload("res://scripts/cutter.gd")
var gear_kind: = "tool"
var gear_choice: = -1
var preview_model
var preview_time = 0.0
var live_price_refs: Dictionary = {}
var price_refresh_elapsed: = 0.0
var menu_balance: Label
var menu_clock: Label

func style(color, r = 12, pad = 12):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(color)
	box.set_corner_radius_all(r)
	if pad > 0:
		box.set_border_width_all(1)
		box.border_color = Color("c4fff628")
		box.shadow_color = Color("06122135")
		box.shadow_size = 4
		box.shadow_offset = Vector2(0, 3)
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = pad * 0.56
	box.content_margin_bottom = pad * 0.56
	return box

func area(parent):
	var v = Control.new()
	parent.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func pin(n, x, y, dx, dy, w, h):
	n.anchor_left = x
	n.anchor_right = x
	n.anchor_top = y
	n.anchor_bottom = y
	n.offset_left = dx
	n.offset_top = dy
	n.offset_right = dx + w
	n.offset_bottom = dy + h
	return n

func panel(parent, col = BG, r = 14, pad = 14):
	var b = PanelContainer.new()
	b.add_theme_stylebox_override("panel", style(col, r, pad))
	parent.add_child(b)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func txt(parent, t, sz = 19, col = LIGHT, wrap = false):
	var b = Label.new()
	parent.add_child(b)
	b.text = str(t)
	b.add_theme_color_override("font_color", Color(col))
	b.add_theme_font_size_override("font_size", sz)
	if wrap: b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func button(parent, t, cb, main = false, h = 52):
	var b = Button.new()
	parent.add_child(b)
	b.text = t
	b.add_theme_constant_override("outline_size", 0)
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_color_override("font_color", Color(BG if main else LIGHT))
	b.add_theme_color_override("font_hover_color", Color(BG if main else LIGHT))
	b.add_theme_color_override("font_pressed_color", Color(BG if main else MINT))
	var light_hex: = page_tint.to_html()
	var idle_style: StyleBoxFlat = style(light_hex if main else "162c38f7", 11, 16)
	idle_style.border_color = Color("99cccc70" if main else "607d825f")
	b.add_theme_stylebox_override("normal", idle_style)
	b.add_theme_stylebox_override("hover", style(page_tint.lightened(0.14).to_html() if main else "223f4c", 11, 16))
	b.add_theme_stylebox_override("pressed", style(page_tint.darkened(0.16).to_html() if main else "11252f", 11, 16))
	b.add_theme_stylebox_override("disabled", style("17242c", 11, 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(click.bind(cb))
	return b

func click(cb):
	app.sound.play("ui")
	cb.call()

func init(main):
	app = main
	g = app.g
	hud = area(self)
	var shift_strip = pin(hud_shell("11212df0", "6a9c9b60"), 0, 0, 20, 19, 250, 59)
	var shift_row = HBoxContainer.new()
	shift_strip.add_child(shift_row)
	shift_row.add_theme_constant_override("separation", 10)
	HudSkin.glyph(shift_row, "clock", HudSkin.MINT, 20)
	var shift_col = VBoxContainer.new()
	shift_row.add_child(shift_col)
	shift_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shift_col.add_theme_constant_override("separation", 0)
	txt(shift_col, "ПОРТОВАЯ 07  /  СМЕНА", 10, HudSkin.WASH)
	status = txt(shift_col, "", 16, "f0f8fa")
	shift_status = txt(shift_row, "", 11, HudSkin.GOLD)
	shift_status.name = "ShiftStatus"
	var cash_strip = pin(hud_shell("11212df0", "dab48768"), 1, 0, -184, 19, 164, 59)
	var cash_row = HBoxContainer.new()
	cash_strip.add_child(cash_row)
	cash_row.add_theme_constant_override("separation", 9)
	HudSkin.glyph(cash_row, "coin", HudSkin.GOLD, 22)
	var cash_col = VBoxContainer.new()
	cash_row.add_child(cash_col)
	cash_col.add_theme_constant_override("separation", 0)
	txt(cash_col, "КАССА", 10, HudSkin.GOLD)
	balance = txt(cash_col, "", 20, "f2dcba")
	var objective = pin(hud_shell("142734ed", "8cc8bb58"), 0.5, 0, -216, 19, 432, 62)
	var objrow = HBoxContainer.new()
	objective.add_child(objrow)
	objrow.add_theme_constant_override("separation", 10)
	HudSkin.glyph(objrow, "pin", HudSkin.MINT, 21)
	var objcol = VBoxContainer.new()
	objrow.add_child(objcol)
	objcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objcol.add_theme_constant_override("separation", 1)
	txt(objcol, "ТЕКУЩАЯ ЦЕЛЬ", 10, HudSkin.MINT)
	goal = txt(objcol, "", 15, "e6eff1", true)

	objcol.size_flags_stretch_ratio = 1.0
	objrow.add_child(Control.new())
	objrow.get_child(objrow.get_child_count() - 1).custom_minimum_size.x = 92
	guide_button = pin(button(hud, "Помощь", toggle_guide, false, 42), 0.5, 0, 106, 29, 101, 42)
	guide_button.name = "HudGuide"
	guide_button.add_theme_font_size_override("font_size", 15)
	guide_button.tooltip_text = "Что делать дальше? · H"
	guide_box = pin(hud_shell("142734f4", "8cc8bb80"), 0.5, 0, -245, 88, 490, 111)
	guide_box.name = "NextStep"
	var steps: = VBoxContainer.new()
	guide_box.add_child(steps)
	steps.add_theme_constant_override("separation", 3)
	txt(steps, "СЛЕДУЮЩИЙ ШАГ", 10, HudSkin.MINT)
	guide_title = txt(steps, "", 18, "f6ebd0")
	guide_body = txt(steps, "", 15, "e3eff0", true)
	guide_box.hide()
	event = txt(pin(hud_shell("132632df", "d3b88a72"), 0, 0, 20, 85, 257, 34), "", 14, HudSkin.GOLD)
	draw_reticle()
	prompt = txt(pin(hud_shell("112933ed", "7fc7bb68"), 0.5, 1, -210, -147, 420, 43), "", 17, HudSkin.MINT)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick = txt(pin(hud_shell("10242fe4", "6ba49e5c"), 0.5, 1, -224, -63, 448, 42), "", 15, "dceeed")
	quick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_return_cue()
	bag_button = pin(hud_control(hud, "HudBag", "Рюкзак", "bag", HudSkin.MINT, show_page.bind("bag")), 1, 0, -184, 86, 164, 51)
	manage_button = pin(hud_control(hud, "HudShop", "Магазин", "shop", HudSkin.GOLD, show_page.bind("manage")), 1, 0, -184, 144, 164, 51)
	bag_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	manage_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	shortcut_i = keycap(bag_button, "I")
	shortcut_q = keycap(manage_button, "Q")
	var pause = pin(hud_control(hud, "HudPause", "", "pause", HudSkin.WASH, show_page.bind("pause")), 0, 0, 20, 125, 49, 49)
	pause.tooltip_text = "Пауза"
	mobile = area(hud)
	stick = pin(panel(mobile, "0f292e96", 83, 0), 0, 1, 55, -218, 166, 166)
	knob = pin(panel(mobile, "78ead2ce", 34, 0), 0, 1, 105, -168, 66, 66)
	HudSkin.gyro(stick, false)
	HudSkin.gyro(knob, true)
	use_button = pin(hud_control(mobile, "HudAction", "Действие", "hand", HudSkin.MINT, app.interact, true), 1, 1, -185, -143, 151, 66)
	rotate = pin(button(hud, "Повернуть", app.rotate_build), 1, 1, -199, -231, 161, 53)
	abort = pin(button(hud, "Отмена", app.cancel_build), 1, 1, -199, -67, 161, 53)
	world_card = preload("res://scripts/world_action_card.gd").new()
	hud.add_child(world_card)
	world_card.construct(self)
	overlay = area(self)
	overlay.hide()
	toast_box = pin(panel(self, "113244f5"), 0.5, 0.5, -310, 55, 620, 57)
	toast_text = txt(toast_box, "", 18, MINT, true)
	toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.hide()
	veil = ColorRect.new()
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.hide()

func hud_shell(base: String, edge: String) -> PanelContainer:
	var n = panel(hud)
	n.add_theme_stylebox_override("panel", HudSkin.block(base, edge))
	return n

func hud_control(parent: Control, id: String, caption: String, symbol: String, tint: String, cb: Callable, primary: = false) -> Button:
	var n = button(parent, caption, cb, primary, 48)
	n.name = id
	HudSkin.button_skin(n, symbol, tint, primary)
	return n

func keycap(parent: Button, key: String) -> Label:
	var cap = panel(parent, "263944", 4, 0)
	pin(cap, 1, 0.5, -28, -10, 17, 20)
	var mark = txt(cap, key, 11, HudSkin.WASH)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return mark

func draw_reticle() -> void :
	for offset in [Vector2(-10, 0), Vector2(6, 0), Vector2(0, -10), Vector2(0, 6)]:
		var tick = ColorRect.new()
		hud.add_child(tick)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.color = Color("dbfffaba")
		var dim: = Vector2(4, 1) if offset.x != 0 else Vector2(1, 4)
		pin(tick, 0.5, 0.5, offset.x, offset.y, dim.x, dim.y)
	var center = ColorRect.new()
	hud.add_child(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.color = Color("effffbad")
	pin(center, 0.5, 0.5, -1, -1, 3, 3)

func make_return_cue() -> void :
	return_cue = Panel.new()
	hud.add_child(return_cue)
	return_cue.name = "ReturnPortalCue"
	return_cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return_cue.add_theme_stylebox_override("panel", HudSkin.block("10242ff2", "80b6aa80"))
	pin(return_cue, 0, 0, 81, 132, 136, 35)
	return_arrow = Polygon2D.new()
	return_arrow.name = "Arrow"
	return_arrow.position = Vector2(20, 17.5)
	return_arrow.color = Color(HudSkin.MINT)
	return_arrow.polygon = PackedVector2Array([Vector2(0, -9), Vector2(7, 3), Vector2(2.5, 1.7), Vector2(2.5, 8), Vector2(-2.5, 8), Vector2(-2.5, 1.7), Vector2(-7, 3)])
	return_cue.add_child(return_arrow)
	var caption: Label = txt(return_cue, EXP.RETURN_LABEL, 15, "e6eff1")
	caption.name = "Label"
	pin(caption, 0, 0, 36, 0, 96, 35)
	return_cue.hide()

func refresh_return_cue() -> void :
	if not app.active() or not s.world or not app.world or not is_instance_valid(app.world.return_portal):
		return_cue.hide()
		return
	var camera: Camera3D = app.cam
	var portal: Node3D = app.world.return_portal
	var center: = portal.global_position + Vector3.UP * 1.35

	var ring_right: = portal.global_basis.x.normalized() * 1.23
	for sample: Vector3 in [center, center + ring_right, center - ring_right, center + Vector3.UP * 1.18, center - Vector3.UP * 1.18]:
		if camera.is_position_in_frustum(sample):
			return_cue.hide()
			return
	var delta: = center - camera.global_position
	delta.y = 0.0
	if delta.length_squared() < 0.1:
		return_cue.hide()
		return

	var right: = camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var forward: = Vector3.UP.cross(right)
	return_arrow.rotation = atan2(delta.dot(right), delta.dot(forward))
	# Beside Pause, below the event strip. Leave the arrival arch clear.
	var y := 132.0
	for blocker in [guide_box, world_card]:
		if blocker.visible and blocker.get_rect().grow(7.0).intersects(Rect2(81, y, 136, 35)):
			y = ceilf(blocker.position.y + blocker.size.y + 8.0)
	if y + 35.0 > hud.size.y:
		return_cue.hide()
		return
	return_cue.offset_top = y
	return_cue.offset_bottom = y + 35.0
	return_cue.show()

func controls():
	mobile.visible = g.settings.touch
	shortcut_i.get_parent().visible = not g.settings.touch
	shortcut_q.get_parent().visible = not g.settings.touch
	rotate.visible = app.build.size() > 0
	abort.visible = rotate.visible
	use_button.text = "Поставить" if rotate.visible else "Действие"

func reset_touch():
	move_id = -1
	look_id = -1
	look_buffer = Vector2.ZERO
	context_finger = -1
	context_body = null
	context_key = ""
	context_cancelled = false
	if is_instance_valid(world_card): world_card.clear()
	app.joystick = Vector2.ZERO
	knob.position = stick.position + Vector2(50, 50)

func _input(e):
	if not app.active() or not g.settings.touch: return
	if e is InputEventScreenTouch and e.index == context_finger and not e.pressed:
		var body: = context_body
		var key: = context_key
		var ok: bool = not e.canceled and not context_cancelled and world_card.visible and world_card.shown_key == key and world_card.get_global_rect().has_point(e.position)
		context_finger = -1
		context_body = null
		context_key = ""
		context_cancelled = false
		get_viewport().set_input_as_handled()
		if ok and is_instance_valid(body): app.interact_context(body, key)
		return
	if e is InputEventScreenDrag and e.index == context_finger:
		context_cancelled = context_cancelled or context_press.distance_to(e.position) > 19.0
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch and e.pressed and world_card.visible and world_card.get_global_rect().has_point(e.position):
		if context_finger < 0 and not app.context_focus.is_empty() and world_card.shown_key == app.context_focus.key:
			context_finger = e.index
			context_press = e.position
			context_body = app.context_focus.body
			context_key = app.context_focus.key
			context_cancelled = false
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			for n in [hud, mobile]:
				for b in n.get_children():
					if b is Button and b.is_visible_in_tree() and b.get_global_rect().has_point(e.position):
						if e.index != 0:
							b.pressed.emit()
							get_viewport().set_input_as_handled()
						return

			if e.position.x < hud.size.x * 0.44:
				if move_id >= 0: return
				move_id = e.index
				origin = e.position
				stick.position = origin - Vector2.ONE * 83
				knob.position = origin - Vector2.ONE * 33
			elif look_id < 0:
				look_id = e.index
				look_from = e.position
				look_buffer = Vector2.ZERO
		else:
			if move_id == e.index:
				move_id = -1
				app.joystick = Vector2.ZERO
				stick.position = Vector2(55, hud.size.y - 218)
				knob.position = stick.position + Vector2.ONE * 50
			if look_id == e.index:
				look_id = -1
				look_buffer = Vector2.ZERO
	elif e is InputEventScreenDrag:
		if e.index == move_id:
			var magnitude: = minf(1.0, origin.distance_to(e.position) / 66.0)
			app.joystick = origin.direction_to(e.position) * maxf(0.0, (magnitude - STICK_DEADZONE) / (1.0 - STICK_DEADZONE))
			knob.position = origin + app.joystick * 55 - Vector2.ONE * 33
		elif e.index == look_id:

			var delta: Vector2 = e.position - look_from
			look_from = e.position
			var reference_scale: = 648.0 / maxf(1.0, minf(hud.size.x, hud.size.y))
			look_buffer = (look_buffer + (delta * reference_scale).limit_length(52.0)).limit_length(65.0)

func _process(_dt):
	if not live_price_refs.is_empty() and overlay.visible:
		price_refresh_elapsed += _dt
		if price_refresh_elapsed >= 0.8:
			price_refresh_elapsed = 0.0
			for k in live_price_refs:
				if is_instance_valid(live_price_refs[k]): set_market_label(live_price_refs[k], k)
	if app.active() and g.settings.touch and look_id >= 0 and look_buffer.length_squared() > 0.01:
		var step: = (look_buffer * (1.0 - exp( - TOUCH_LOOK_DAMPING * minf(_dt, 0.05)))).limit_length(23.0)
		look_buffer -= step
		app.look(step * TOUCH_LOOK_GAIN)
	if app.active() and app.gathering.is_empty() and app.build.is_empty():
		var uses_key: bool = app.prompt.is_empty() or app.focus == app.context_focus.get("key", "")
		world_card.apply(app.context_focus, app.cam, hud.size, g.settings.touch, uses_key, _dt)
	else: world_card.clear()
	if toast_box.visible and Time.get_ticks_msec() > toast_until: toast_box.hide()
	if is_instance_valid(preview_model) and overlay.visible:
		preview_time += _dt
		preview_model.rotation.y = sin(preview_time * 1.35) * 0.51 - 0.25

func toast(t):
	toast_box.show()
	toast_text.text = t
	toast_until = Time.get_ticks_msec() + 3200

func toggle_guide() -> void :
	if not app.active(): return
	guide_box.visible = not guide_box.visible
	guide_button.text = "Скрыть" if guide_box.visible else "Помощь"
	if guide_box.visible: refresh_guide()

func refresh_guide() -> void :
	var hint: Dictionary = g.next_hint(g.settings.touch)
	if guide_title.text != hint.title: guide_title.text = hint.title
	if guide_body.text != hint.body: guide_body.text = hint.body

func update_hud():
	s = app.s
	refresh_return_cue()
	var minutes = int(fmod(s.time, g.eco.day) / g.eco.day * 840) + 480
	status.text = "День %d  ·  %02d:%02d" % [g.day(), int(minutes / 60), minutes % 60]
	shift_status.text = "ОТКРЫТО" if s.open else "ЗАКРЫТО"
	shift_status.add_theme_color_override("font_color", Color(HudSkin.MINT if s.open else HudSkin.GOLD))
	balance.text = "%d р." % s.cash
	goal.text = g.goal()
	if guide_box.visible: refresh_guide()
	event.get_parent().visible = s.event >= 0 or s.ad >= 0
	if s.event >= 0: event.text = g.EVENTS[s.event] + (" • " + g.items[s.hot].name if s.event == 0 else "")
	elif s.ad >= 0: event.text = "%s   %d с" % [g.eco.ads[s.ad][0], ceili(s.until - s.time)]
	prompt.get_parent().visible = (app.prompt != "" and world_card.shown_key != app.focus) or not app.gathering.is_empty()
	prompt.text = ("E   /   " if not g.settings.touch else "") + app.prompt
	if app.gathering: prompt.text = "Сбор   %d %%" % min(100, app.elapsed * 149)
	if s.hand.size() and not s.world: quick.text = "Коробка    •    %s  × %d" % [g.items[s.hand.keys()[0]].name, s.hand.values()[0]]
	elif s.world: quick.text = "%s    /    Резак %d    /    Свободно %d" % [g.worlds[s.world].name, s.tool, g.space()]
	elif app.build.size(): quick.text = "Сетка 25 см    /    " + str(furniture.get(app.build.kind, app.build.kind))
	elif app.tasks.due(0) or app.tasks.due(1): quick.text = "На кассе ждут оплаты"
	else: quick.text = "Зал  %d     /     Продано  %d     /     Репутация  %.1f" % [s.stage, s.sales, s.rep]

func close():
	previous = []
	page = ""
	overlay.hide()
	hud.show()
	reset_touch()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if g.settings.touch else Input.MOUSE_MODE_CAPTURED
	controls()

func back():
	if page == "title": return
	if page == "":
		if app.build.size(): app.cancel_build()
		else: show_page("pause")
	elif previous.size():
		var pair = previous.pop_back()
		show_page(pair[0], pair[1], true)
	elif app.playing: close()
	else: show_page("title")

func refresh():
	var y = scroll.scroll_vertical
	show_page(page, arg, true)
	scroll.set_deferred("scroll_vertical", y)

func row(parent = null):
	var r = HBoxContainer.new()
	if parent == null: parent = list
	parent.add_child(r)
	r.add_theme_constant_override("separation", 10)
	return r

func info(t, col = DIM):
	var shade: = "18252ed9" if col != GOLD else "302a23e3"
	var card = panel(list, shade, 9, 10)
	return txt(card, t, 16, col, true)

func heading(t):
	var wrap = VBoxContainer.new()
	list.add_child(wrap)
	wrap.add_theme_constant_override("separation", 4)
	var mark = ColorRect.new()
	wrap.add_child(mark)
	mark.custom_minimum_size = Vector2(30, 2)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mark.color = page_tint.darkened(0.16)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return txt(wrap, t, 21, LIGHT, true)

func act(t, cb, main = false):
	var b = button(list, t, cb, main, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b

func goto(t, key, value = 0, par = null):
	var b = button(list if par == null else par, t if par != null else t + "   ›", show_page.bind(key, value))
	if par == null: b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b

func section_metric(parent, label, value):
	var card = panel(parent, "172b37", 12, 12)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col = VBoxContainer.new()
	card.add_child(col)
	col.add_theme_constant_override("separation", 2)
	txt(col, label, 11, "a3b8c5")
	return txt(col, value, 21, page_tint.to_html())

func menu_outline(target: PanelContainer) -> void :
	var w = target.size.x
	var h = target.size.y
	var accent: = page_tint
	accent.a = 0.8
	target.draw_line(Vector2(24, 1.5), Vector2(minf(134.0, w * 0.45), 1.5), accent, 2.0, true)
	accent.a = 0.31
	target.draw_line(Vector2(w - 53, h - 2), Vector2(w - 25, h - 2), accent, 2.0, true)

func live_shop_page() -> bool:
	if page in ["title", "pause", "load", "new", "options", "credits"]: return false
	if page == "manage": return true
	for i in range(previous.size() - 1, -1, -1):
		if previous[i][0] in ["pause", "title"]: return false
		if previous[i][0] == "manage": return true
	return s.world == 0 and page in ["expeditions", "expedition_gate"]

func update_shop_header() -> void :
	if not live_shop_page(): return
	if is_instance_valid(menu_balance): menu_balance.text = "%d р." % s.cash
	if is_instance_valid(menu_clock):
		var mins: = int(fmod(s.time, g.eco.day) / g.eco.day * 840) + 480
		menu_clock.text = "%02d:%02d" % [int(mins / 60.0), mins % 60]

func show_page(key, value = 0, stay = false):
	if app.switching: return
	s = app.s
	if not stay and page != "" and key != "title" and key != page: previous.append([page, arg])
	if key == "title": previous = []
	page = key
	arg = value
	menu_balance = null
	menu_clock = null
	live_price_refs.clear()
	price_refresh_elapsed = 0.0
	reset_touch()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	overlay.show()
	toast_box.hide()
	for n in overlay.get_children():
		overlay.remove_child(n)
		n.queue_free()
	page_tint = MenuSkin.accent(key)
	if key == "title":
		preload("res://scripts/premium_title.gd").mount(self)
		return
	var dark = TextureRect.new()
	overlay.add_child(dark)
	dark.texture = MenuSkin.vignette(key == "title")
	dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_STOP
	window = panel(overlay, "0b1c27fa" if key == "title" else "0d1d28fa", 23, 21)
	window.name = "PortalMenuWindow"
	window.draw.connect(menu_outline.bind(window))
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	if key == "title":
		var wanted_h: float = 550.0 if Save.read("auto").size() or Save.read("manual").size() else 433.0
		var title_h: = minf(wanted_h, view_size.y - 44.0)
		var title_w: = minf(436.0, view_size.x - 62.0)
		pin(window, 0, 0.5, clampf(view_size.x * 0.05, 20, 65), - title_h * 0.5, title_w, title_h)
	else:
		var w: = minf(810.0, view_size.x - 52.0)
		var panel_h: = minf(585.0, view_size.y - 44.0)
		pin(window, 0.5, 0.5, - w * 0.5, - panel_h * 0.5, w, panel_h)
	var col = VBoxContainer.new()
	window.add_child(col)
	col.add_theme_constant_override("separation", 13)
	if key != "title":
		var identity = VBoxContainer.new()
		identity.name = "MenuIdentity"
		col.add_child(identity)
		identity.add_theme_constant_override("separation", 2)
		txt(identity, "ПОРТОВАЯ 07  /  " + str(MenuSkin.GROUPS.get(key, "МЕНЮ")), 12, page_tint.to_html())
		var h = row(identity)
		var title = {"pause": "Пауза", "survey": "Карта осмотра", "load": "Сохранения", "new": "Новая игра", "options": "Настройки", "bag": "Рюкзак", "manage": "Магазин", "depot": "Склад", "supply": "Закупка", "rack": "Стеллаж", "price": "Ценники", "gate": "Кольцо", "portals": "Порталы", "expeditions": "Экспедиции", "expedition_gate": "Маршрут", "expedition_note": "Схема узлов", "meet": "Знакомство", "team": "Команда", "staff": "Задачи", "ads": "Продвижение", "stats": "Журнал продаж", "quest": "Маршрут", "book": "Атлас", "item": "Карточка", "lab": "Лаборатория", "craft": "Мастерская", "build": "Строительство", "orders": "Заказы", "clockmaker": "Особый заказ", "note": "Запись владельца", "garden": "Оранжерея", "museum": "Коллекция", "tools": "Улучшения", "cookbook": "Рецепты", "expand": "Расширение"}.get(key, "Portal Market")
		var l = txt(h, title, 31)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if app.playing:
			if live_shop_page():
				var time_box = panel(h, "172d37", 11, 10)
				menu_clock = txt(time_box, "", 17, MINT)
			var money = panel(h, "192c37", 11, 12)
			menu_balance = txt(money, "%d р." % s.cash, 18, page_tint.to_html())
			update_shop_header()
		var x = button(h, "‹  Назад" if previous.size() else "Закрыть", back, false, 43)
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.custom_minimum_size.x = 124
		var separator = ColorRect.new()
		separator.color = Color("81c4c136")
		separator.custom_minimum_size.y = 1
		separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(separator)
	scroll = ScrollContainer.new()
	col.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list = VBoxContainer.new()
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	var scrollbar: VScrollBar = scroll.get_v_scroll_bar()
	var thumb = style(page_tint.darkened(0.39).to_html(), 5, 0)
	thumb.content_margin_left = 3
	thumb.content_margin_right = 3
	thumb.content_margin_top = 8
	thumb.content_margin_bottom = 8
	scrollbar.add_theme_stylebox_override("grabber", thumb)
	scrollbar.add_theme_stylebox_override("grabber_hover", thumb)
	if key in ["options", "credits", "load", "new"]:
		preload("res://scripts/premium_device.gd").mount(self)
	else:
		draw_page()
	if key in ["options", "load", "new", "credits"] and not app.playing and not stay:
		preload("res://scripts/title_motion.gd").present_panel(window, app._held_quiet)


func option(t, k, low, high):
	var l = info(t + "    %.2f" % g.settings[k])
	var slider = HSlider.new()
	slider.custom_minimum_size.y = 44
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = g.settings[k]
	list.add_child(slider)
	slider.value_changed.connect( func(v):
		g.settings[k] = v
		l.text = t + "    %.2f" % v
		app.apply_settings()
	)
	slider.drag_ended.connect( func(_changed): Save.write("options", g.settings))
	slider.tree_exiting.connect( func(): Save.write("options", g.settings))

func draw_page():
	match page:
		"title":
			txt(list, "ПОРТОВАЯ, 7     /     " + str(ProjectSettings.get_setting("application/config/version")), 17, MINT)
			var title = txt(list, "PORTAL\nMARKET", 54)
			title.add_theme_constant_override("line_spacing", -17)
			title.add_theme_color_override("font_color", Color("eefffa"))
			title.add_theme_constant_override("shadow_offset_y", 3)
			title.add_theme_color_override("font_shadow_color", Color("17695f"))
			info("Магазин между мирами", MINT)
			var data = Save.read("auto")
			if Save.survey_mode():
				info("Режим осмотра · все 10 миров открыты", MINT)
				act("Продолжить осмотр" if data.size() else "Начать осмотр", app.start.bind(data), true)
				if data.size(): goto("Начать осмотр заново", "new")
			else:
				if data.size(): act("Продолжить", app.start.bind(data), true)
				if data.size(): goto("Новая игра", "new")
				else: act("Новая игра", app.start, true)
			if data.size() or Save.read("manual").size(): goto("Загрузить сохранение", "load")
			goto("Настройки", "options")
			if not OS.has_feature("mobile") and not OS.has_feature("web"): act("Выход", get_tree().quit)
		"new":
			info("Сбросится только сохранение режима осмотра." if Save.survey_mode() else "Новое прохождение заменит автосохранение. Ручной слот останется доступен.")
			act("Начать заново", app.start, true)
		"pause":
			act("Вернуться", close, true)
			if Save.survey_mode(): goto("Карта осмотра · 10 миров", "survey")
			act("Сохранить вручную", manual)
			goto("Загрузить сохранение", "load")
			goto("Настройки", "options")
			act("Сохранить и выйти в меню", leave)
			info("WASD — движение  •  E или ЛКМ — действие  •  Q — магазин  •  I — рюкзак  •  B — строительство  •  R — поворот  •  J — цели  •  H — подсказка  •  F5 — сохранить")
		"survey":
			if Save.survey_mode():
				heading("Карта осмотра · все миры")
				act("Магазин", app.travel.bind(0))
				for w in EXP.ALL:
					if w != s.world: act(g.worlds[w].name, app.travel.bind(w))
		"load":
			for slot in ["auto", "manual"]:
				var d = Save.read(slot)
				if d.size(): act("%s    /    %s    /    %d р.    /    зал %d" % ["Авто" if slot == "auto" else "Вручную", g.worlds[d.world].name, d.cash, d.stage], app.start.bind(d))
		"options":
			heading("Графика")
			var r = row()
			for i in 3: button(r, ["Низкая", "Средняя", "Высокая"][i], setting.bind("quality", i), g.settings.quality == i)
			option("Громкость", "volume", 0, 1)
			option("Чувствительность", "sens", 0.25, 2.5)
			act("Сенсорное управление   /   " + ("Вкл" if g.settings.touch else "Выкл"), setting.bind("touch", not g.settings.touch))
			info("Слева движение, справа обзор. Нажмите подсказку рядом с объектом или используйте кнопку «Действие».")
			goto("Об игре и лицензиях", "credits")
		"credits":
			heading("PORTAL MARKET   /   " + str(ProjectSettings.get_setting("application/config/version")))
			info("Игра создана на Godot 4.7.2. Модели и текстуры Kenney и Quaternius распространяются по CC0 1.0. Лицензии компонентов движка доступны на godotengine.org/license.")
			info(FileAccess.get_file_as_string("res://licenses/Godot-LICENSE.txt"))
		"manage":
			var overview = row()
			section_metric(overview, "МАГАЗИН", g.eco.upgrades[s.stage - 1][0])
			section_metric(overview, "РЕПУТАЦИЯ", "%.1f" % s.rep)
			section_metric(overview, "ЧИСТОТА", "%d%%" % (100 - s.dirt))
			act("Закрыть магазин" if s.open else "Открыть магазин", toggle, true)
			for pair in [[["Закупка", "supply"], ["Цены", "price"], ["Заказы", "orders"]], [["Строительство", "build"], ["Расширение", "expand"], ["Улучшения", "tools"]], [["Команда", "team"], ["Реклама", "ads"], ["Статистика", "stats"]], [["Задания", "quest"], ["Атлас", "book"], ["Порталы", "portals"]]]:
				var r = row()
				for btn in pair: goto(btn[0], btn[1], 0, r)
			info("Подойдите к складу за коробкой. Наведите прицел на полку для выкладки. Касса принимает покупателей по очереди.")
			if s.world: act("Аварийный возврат в магазин", app.travel.bind(0))
		"bag", "depot", "rack", "price", "supply", "build", "tools", "expand", "orders", "stats", "ads": store_page()
		"clockmaker": clockmaker_page()
		"gate", "portals", "meet", "staff", "team", "note", "quest", "book", "item", "cookbook", "expeditions", "expedition_gate", "expedition_note": journey_page()
		"lab", "craft", "garden", "museum": production_page()

func manual():
	if app.save_game("manual"):
		app.save_game()
		toast("Ручное сохранение записано")

func leave():
	if app.save_game(): app.title()

func setting(k, v):
	g.settings[k] = v
	Save.write("options", g.settings)
	app.apply_settings()
	refresh()

func toggle():
	app.toggle()
	close()

func icon(k, unknown = false):
	var id = k + str(unknown)
	if icons.has(id): return icons[id]
	var it = g.items[k]
	var c = it.color if not unknown else "#657680"
	var details = "" if unknown else "<path d=\"M12 17l7-6\" stroke=\"#fff\" stroke-width=\"2.4\" stroke-linecap=\"round\" opacity=\".8\"/>"
	var path = ""
	match it.icon:
		"box", "juice", "pack": path = "<rect x=\"7\" y=\"5\" width=\"21\" height=\"27\" rx=\"3\"/><path d=\"M8 23h19\" stroke=\"#fff\" stroke-width=\"3\"/>"
		"crystal", "ore": path = "<path d=\"M3 15L17 2 32 14 17 34Z\"/><path d=\"M4 15H31L17 33Z\" fill=\"#121324\" opacity=\".25\"/>"
		"jar", "can", "water", "flask": path = "<path d=\"M12 3H23V12Q34 25 25 32H10Q2 24 12 12Z\"/><rect x=\"10\" y=\"3\" width=\"15\" height=\"4\" fill=\"#e7b963\"/>"
		"shroom": path = "<path d=\"M3 19C3 0 32 0 32 19H22L25 32H10L13 19Z\"/>"
		"berry", "flower", "plant": path = "<circle cx=\"12\" cy=\"21\" r=\"9\"/><circle cx=\"22\" cy=\"21\" r=\"9\"/><circle cx=\"17\" cy=\"12\" r=\"9\"/>"
		_: path = "<circle cx=\"17\" cy=\"17\" r=\"11\"/><ellipse cx=\"17\" cy=\"17\" rx=\"16\" ry=\"7\" fill=\"none\" stroke=\"#ffd398\" stroke-width=\"2\" transform=\"rotate(-37 17 17)\"/>"
	var im = Image.new()
	im.load_svg_from_string("<svg width=\"35\" height=\"35\" xmlns=\"http://www.w3.org/2000/svg\"><g fill=\"" + c + "\">" + path + details + "</g></svg>")
	icons[id] = ImageTexture.create_from_image(im)
	return icons[id]

func item_row(k, extra = "", unknown = false):
	var card = panel(list, "142833e3", 10, 8)
	var r = row(card)
	var tile = panel(r, "213943", 8, 5)
	var b = TextureRect.new()
	b.texture = icon(k, unknown)
	b.custom_minimum_size = Vector2(41, 40)
	b.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(b)
	var l = txt(r, "Неизвестно" if unknown else g.items[k].name + extra, 17, DIM if unknown else LIGHT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = 2.35
	return r

func business_progress():
	for check in g.business_checklist():
		var done: bool = check.have >= check.need
		info(("%s  %s  ·  %d / %d" % ["✓" if done else "•", check.label, mini(check.have, check.need), check.need]), MINT if done else DIM)

func store_page():
	match page:
		"bag":
			var cap: int = g.bag_capacity()
			var remaining: = int(g.space())
			var meter = row()
			section_metric(meter, "СВОБОДНО", str(remaining) + " / " + str(cap))
			section_metric(meter, "СНАРЯЖЕНИЕ", "Рюкзак " + Gear.ROMAN[g.gear_index("pack")] + "  ·  Резак " + Gear.ROMAN[g.gear_index("tool")])
			var capacity = ProgressBar.new()
			list.add_child(capacity)
			capacity.custom_minimum_size.y = 7
			capacity.show_percentage = false
			capacity.max_value = cap
			capacity.value = cap - remaining
			capacity.mouse_filter = Control.MOUSE_FILTER_IGNORE
			capacity.add_theme_stylebox_override("background", style("223542", 5, 0))
			capacity.add_theme_stylebox_override("fill", style(page_tint.to_html(), 5, 0))
			info("В зале подойдите к полке, чтобы выложить добычу. Для анализа и синтеза разгрузитесь на складе.")
			if s.hand.size(): info("В руках • " + g.items[s.hand.keys()[0]].name + " × " + str(s.hand.values()[0]), GOLD)
			for k in s.bag: goto("Свойства", "item", k, item_row(k, "  × " + str(s.bag[k])))
			if s.world: act("Вернуться через аварийный маяк", app.travel.bind(0))
			act("Вид рюкзака и улучшения", open_pack)
			goto("Атлас находок", "book")
		"depot":
			if s.bag.size() or s.hand.size(): act("Оставить всё на складе", unload, true)
			info("Откройте коробку и заберите до 6 единиц за раз.")
			for k in s.stock:
				var line = item_row(k, "   × " + str(s.stock[k]))
				if not s.hand.size(): button(line, "Взять коробку", carry.bind(k))
				if g.alchemy_ingredient(str(k)): button(line,"В рюкзак ×1",alchemy_depot_take.bind(str(k)))
			goto("Закупить у поставщика", "supply")
			if s.get("empty_crates", 0) > 0: act("Вернуть пустую коробку   +5 р.", recycle)
			if not g.flag("signal") and s.cash < 100 and s.time >= s.get("sample_at", 0): act("Принять пробную поставку от соседей", sample)
		"supply":
			info("Доставка за 6 секунд на склад. В каждой коробке 6 шт.")
			for d in s.deliveries: info("%s • в пути %d с" % [g.items[d.key].name, ceili(d.at - s.time)], GOLD)
			for k in g.items:
				var it = g.items[k]
				if it.origin == 0: button(item_row(k, "    •    холод" if it.storage == "Холод" else ""), "6 шт.  /  %d р." % ceili(it.price * g.eco.wholesale * 6), supply.bind(k))
		"rack":
			var r = g.shelf(arg)
			if r == null: return
			heading(furniture[r.kind] + "  /  " + g.rack_status(r))
			info("Место на полках: %d / %d" % [g.rack_used(r), g.rack_limit(r)], MINT)
			for k in g.rack_items(r):
				var count_on_rack = g.rack_count(r, k)
				heading(g.items[k].name + "  × " + str(count_on_rack))
				price_row(k)
				act(("Снять на склад" if count_on_rack else "Не пополнять") + " • " + g.items[k].name, clear_rack.bind(r, k))
			var hand_added = false
			if s.hand.size():
				var k = s.hand.keys()[0]
				var n = mini(int(s.hand[k]), g.rack_free(r, k))
				if n > 0:
					hand_added = true
					button(item_row(k, "   · Из коробки"), "Выложить × %d" % n, put_from.bind(r, k, s.hand))
			var bag_added = false
			for k in s.bag:
				var n = mini(int(s.bag[k]), g.rack_free(r, k))
				if n > 0:
					bag_added = true
					button(item_row(k, "   · Из рюкзака"), "Выложить × %d" % n, put.bind(r, k))
			if not hand_added and not bag_added:
				info("Возьмите коробку на складе или принесите товар в рюкзаке." if s.hand.is_empty() and s.bag.is_empty() else "Нет свободного места для этих товаров либо нужна другая витрина.")
			if r.id != 3: act("Переместить стеллаж", app.start_build.bind(r.kind, r.id))

		"price":
			global_price_controls()
			heading("Цены по товарам")
			info("Ориентир учитывает спрос и бюджеты покупателей. Если ваша цена выше, часть гостей может отказаться.")
			for k in s.seen: price_row(k)
		"build":
			if s.world: info("Строительство доступно в магазине.");return
			info("Направьте прицел на пол. Зелёная мебель доступна для установки. Перед полкой должен быть свободный подход.")
			for k in cost:
				if k != "glass" or s.stage >= 2: act(furniture[k] + "   /   " + str(cost[k]) + " р.", app.start_build.bind(k, 0))
			heading("Перемещение")
			var facility = preload("res://scripts/facility_layout.gd")
			info("Кассы и станции можно переносить бесплатно. Сохраните место для покупателей и сотрудников.")
			for key in facility.keys(s.stage):
				act("Переместить  ·  " + facility.LABELS[key], app.start_facility_move.bind(key))
			for r in s.shelves:
				if r.id != 3: act("%s  №%d    •    %s" % [furniture[r.kind], r.id, g.rack_status(r)], app.start_build.bind(r.kind, r.id))
		"tools": equipment_page()
		"expand":
			if s.stage >= 5: heading("Все залы открыты");return
			var n = g.eco.upgrades[s.stage]
			heading(n[0])
			info(["", "Новый зал, лаборатория и витрины", "Мастерская, склад и второй портал", "Оранжерея, вторая касса и третий портал", "Выставочный зал, коллекция и автосинтез"][s.stage])
			info("Нужно %d р.    /    Репутация %.1f из %d" % [n[1], s.rep, n[2]], GOLD)
			var blocker: String = g.upgrade_tip()
			if not blocker.is_empty(): info(blocker)
			heading("Условия следующего зала")
			business_progress()
			if not s.world: act("Расширить магазин", expand, true)
			else: info("Вернитесь в магазин для расширения")
		"orders":
			if s.gates[0] > 0: goto(clockmaker_link(), "clockmaker")
			info("Заказчик забирает партию со склада. Выполнение повышает репутацию.")
			for o in s.orders:
				button(item_row(o.key, "  %d / %d" % ([g.count(s.stock, o.key), o.n])), "Сдать  •  %d р." % o.value, order.bind(o))
		"stats":
			heading("Прибыль   %d р." % (s.income - s.spent))
			info("Доходы %d р.    /    Расходы %d р.    /    Продано %d" % ([s.income, s.spent, s.sales]))
			heading("Популярное")
			var keys = s.sold.keys()
			keys.sort_custom( func(x, y): return s.sold[x] > s.sold[y])
			for k in keys.slice(0, 4): item_row(k, "   × " + str(s.sold[k]))
			heading("Последние операции")
			for line in s.last: info(line)
		"ads":
			info("Новая кампания заменяет текущую. Указаны продолжительность и множитель притока гостей.")
			if s.ad >= 0: heading(g.eco.ads[s.ad][0] + "  •  %d с" % ceili(s.until - s.time))
			for i in g.eco.ads.size():
				var ad = g.eco.ads[i]
				act("%s   /   %d р.   •   %d с   •   ×%.2f" % [ad[0], ad[1], ad[2], ad[3]], promote.bind(i))

func global_price_controls() -> void :
	var pct: int = g.price_adjustment()
	heading("Общая наценка: %+d%%" % pct)
	info("Меняет розничные цены всех товаров. «Сброс» убирает только общую наценку; свои цены сохраняются.", MINT)
	var r = row()
	var lower = button(r, "−5%", price_bulk.bind(-5), false, 48)
	lower.disabled = pct <= g.MIN_PRICE_ADJUSTMENT
	for delta in [5, 10]:
		var up = button(r, "+%d%%" % delta, price_bulk.bind(delta), delta == 10, 48)
		up.disabled = pct >= g.MAX_PRICE_ADJUSTMENT
	var reset = button(r, "Сброс", price_bulk.bind(0), false, 48)
	reset.disabled = pct == 0

func set_market_label(label: Label, k: String) -> void :
	var market: int = g.market_reference(k)
	var now: int = g.price(k)
	var diff: = now - market
	var comparison: String = "на уровне" if diff == 0 else ("%d р. выше" % diff if diff > 0 else "%d р. ниже" % - diff)
	var caption: String = "Ориентир ≈ %d р.  ·  ваша цена %s" % [market, comparison]
	if label.text != caption:
		label.text = caption
		label.add_theme_color_override("font_color", Color(GOLD if diff > 0 else MINT))

func price_row(k):
	var card = panel(list, "142833e3", 10, 8)
	var col = VBoxContainer.new()
	card.add_child(col)
	col.add_theme_constant_override("separation", 4)
	var r = row(col)
	r.add_theme_constant_override("separation", 5)
	var tile = TextureRect.new()
	tile.texture = icon(k)
	tile.custom_minimum_size = Vector2(38, 38)
	tile.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(tile)
	var name_label = txt(r, g.items[k].name, 17, LIGHT, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for signum in [-1, 0, 1]:
		var b = button(r, ["−", "%d р." % g.price(k), "+"][signum + 1], price.bind(k, signum), false, 42)
		b.custom_minimum_size.x = 96 if signum == 0 else 49
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		if signum == 0: b.tooltip_text = "Сбросить индивидуальную цену"
	var label = txt(col, "", 15, MINT, true)
	label.name = "PriceMarketReference"
	live_price_refs[k] = label
	set_market_label(label, k)

func price_bulk(delta: int) -> void :
	if g.set_price_adjustment(g.price_adjustment() + delta if delta != 0 else 0):
		refresh()

func price(k, d):
	var base: int = g.items[k].price
	var changed: bool = g.set_item_retail(k, g.price(k) + d * maxi(1, roundi(base * 0.1))) if d else g.reset_item_retail(k)
	if changed: refresh()

func expand():
	if g.expand(): close()

func open_pack():
	gear_kind = "pack"
	gear_choice = g.gear_index("pack")
	show_page("tools")

func gear_select(kind: String, idx: int) -> void :
	gear_kind = kind
	gear_choice = idx
	refresh()

func equipment_page():
	var tabs = row()
	for kind in ["tool", "pack"]:
		var title: String = "Резак" if kind == "tool" else "Рюкзак"
		var tab = button(tabs, title, gear_select.bind(kind, g.gear_index(kind)), kind == gear_kind)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tiers: = Gear.rows(gear_kind)
	var current: int = g.gear_index(gear_kind)
	var idx: = current if gear_choice < 0 else clampi(gear_choice, 0, tiers.size() - 1)
	var selected: Array = tiers[idx]
	var levels = row()
	levels.add_theme_constant_override("separation", 5)
	for i in tiers.size():
		var marker = button(levels, Gear.ROMAN[i], gear_select.bind(gear_kind, i), i == idx, 40)
		marker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		marker.tooltip_text = "Установлено" if i == current else ("Освоено" if i < current else tiers[i][0])
	var title: String = "Резак" if gear_kind == "tool" else "Рюкзак"
	heading("%s %s  ·  %s" % [title, Gear.ROMAN[idx], selected[0]])
	info(Gear.facts(gear_kind, idx), MINT)
	preview("", false, gear_kind, idx)
	if idx == current:
		info("Установлено", MINT)
		if current + 1 < tiers.size(): act("Посмотреть следующее улучшение  ›", gear_select.bind(gear_kind, current + 1), true)
	elif idx < current:
		info("Этот уровень уже пройден.")
	elif idx > current + 1:
		info("Улучшения устанавливаются по порядку.")
		act("К следующему уровню  ›", gear_select.bind(gear_kind, current + 1))
	elif s.stage < selected[2]:
		info("Откроется с залом №%d" % selected[2], GOLD)
	else:
		act("Установить  ·  %d р." % selected[1], upgrade.bind(gear_kind), true)

func upgrade(k: String) -> void :
	if g.upgrade_gear(k):
		gear_choice = g.gear_index(k)
		refresh()

func recycle():
	if not s.get("empty_crates", 0): return
	s.empty_crates -= 1
	g.log_cash(5, "Возврат тары")
	refresh()

func sample():
	s.sample_at = s.time + 60
	g.add(s.stock, "e2", 2)
	g.change.emit("hand")
	refresh()

func order(o):
	g.complete_order(o)
	refresh()

func promote(i):
	g.promote(i)
	refresh()

func supply(k):
	g.supply(k)
	refresh()

func unload():
	g.unload()
	refresh()

func alchemy_depot_take(k: String) -> void:
	if page!="depot": return
	if g.alchemy_take_from_depot(k):
		app.save_game()
		refresh()

func carry(k):
	if g.carry(k): close()

func put(r, k):
	put_from(r, k, s.bag)

func put_from(r, k, inv):
	if g.put(r, k, inv):
		app.save_game()
		refresh()

func clear_rack(r, k):
	g.rack_clear(r, k)
	app.save_game()
	refresh()

func clockmaker_link() -> String:
	return "Огонёк для часовщика  ·  " + ["Новый заказ", "Поиск", "Можно сдавать", "Выполнено"][g.clock_status()]

func clockmaker_page():
	heading("Огонёк для часовщика")
	info("МИРОН  /  ЭТАП I: ОБРАЗЕЦ", MINT)
	if not s.gates[0]:
		info("Мирон придёт после починки портала Люмории.")
		return
	match g.clock_status():
		0:
			info("«Хочу сделать светильник, который светит без масла. Из Люмории мне нужен живой светогриб. Обычный гриб с прилавка не подойдёт.»", LIGHT)
			info("Награда за образец: %d р." % g.CLOCK_REWARD, GOLD)
			if app.clock_near(): act("Принять заказ", clockmaker_accept, true)
			else: info("Мирон ждёт у окна справа от входа. Подойди и поговори с ним.", MINT)
		1:
			info("В Люмории от обратного портала поверни налево, к большому лиловому грибу. Ищи золотое кольцо и бирюзовое свечение.")
			info("Светогриб для Мирона хранится отдельно и не занимает место в рюкзаке.", MINT)
			act("Снять отслеживание" if g.clock_tracked() else "Отслеживать заказ", clockmaker_track)
		2:
			info("Образец найден. Вернись в магазин и передай его Мирону у окна справа от входа.", MINT)
			info("Награда: %d р." % g.CLOCK_REWARD, GOLD)
			if app.clock_near(): act("Передать образец", clockmaker_deliver, true)
			else: act("Снять отслеживание" if g.clock_tracked() else "Отслеживать заказ", clockmaker_track)
		3:
			info("«Вот он, свет без масла. Спасибо. Сначала проверю, как долго он хранит свет.»", LIGHT)
			info("Образец передан. Получено %d р." % g.CLOCK_REWARD, MINT)

func clockmaker_accept():
	if app.clock_near() and g.clock_accept(): close()

func clockmaker_deliver():
	if app.clock_near() and g.clock_deliver(): refresh()

func clockmaker_track():
	g.clock_track( not g.clock_tracked())
	refresh()

func journey_page():
	match page:
		"gate":
			var lv = s.gates[arg]
			heading(g.worlds[arg + 1].name + "    /    " + ("Повреждён" if not lv else "Уровень %d" % lv))
			if lv:
				if arg == 0 and g.clock_status() == 0: info("У окна магазина ждёт часовщик Мирон: появилось особое поручение.", MINT)
				info("Стабильность %d%%  •  Зарядка %.2f/с  •  Переход расходует 20" % [s.energy[arg], 0.45 + 0.22 * lv])
				act("Войти в портал", app.travel.bind(arg + 1), true)
				if lv < 3: act("Улучшить   /   %d р." % g.gate_cost(arg), gate_up)
			elif arg == 0: act("Установить стабилизатор", gate_up, true)
			else:
				info("Нужен изученный компонент на складе • " + g.items[g.gate_need(arg)].name)
				act("Активировать   /   %d р." % g.gate_cost(arg), gate_up, true)
		"portals":
			if not g.flag("moved"): info("За стеной слышен странный гул.")
			for i in 3:
				heading(g.worlds[i + 1].name if s.gates[i] else "Кольцо %d" % (i + 1))
				if s.gates[i]: info("Уровень %d   /   Стабильность %d%%" % [s.gates[i], s.energy[i]])
				else: info(["Ищите за задней полкой", "Зал III и кристалл рассвета", "Зал IV и куб энергии"][i])
			info("Вход и настройка доступны у самих колец.")
			goto("Карта дальних экспедиций", "expeditions")
		"expeditions":
			heading("Дальние экспедиции   /   %d из %d" % [EXP.count_complete(g), EXP.EXTRA.size()])
			info("Дальний узел находится в портальной комнате пятого зала. Возврат через кольцо «В магазин». Вход расходует 20 заряда; возврат бесплатный.", MINT)
			for id in EXP.EXTRA:
				var entry: Dictionary = s.expeditions.get(id, {})
				var open_gate: int = EXP.gate_level(s, id)
				var line: String = "Артефакт найден" if entry.get("claimed", false) else ("Доступ открыт" if open_gate else ("Можно открыть" if EXP.unlocked_in_order(g, id).is_empty() else "Закрыто"))
				goto("%02d   %s   ·   %s" % [EXP.ALL.find(id) + 1, g.worlds[id].name, line], "expedition_gate", id)
		"expedition_gate":
			heading(g.worlds[arg].name)
			info(g.worlds[arg].biome, MINT)
			var lvl: = EXP.gate_level(s, arg)
			if not lvl:
				var reason: = EXP.unlocked_in_order(g, arg)
				if reason.is_empty() and not s.world: act("Открыть допуск   /   %d р." % EXP.cost(arg), expedition_open.bind(arg), true)
				else: info(reason if not reason.is_empty() else "Вернитесь в магазин для настройки.", GOLD)
			elif s.world:
				info("Прямой переход между экспедициями недоступен. Сначала вернитесь в магазин.", GOLD)
				act("Вернуться в магазин", app.travel.bind(0), true)
			else:
				info("Стабильность %d%%  •  Требуется 20%% для входа" % EXP.energy(s, arg), GOLD)
				act("Войти в портал", app.travel.bind(arg), true)
				if int(EXP.energy(s, arg)) < 20:
					info("Кольцо заряжается. В магазине время идёт даже при открытой карте.")
				if EXP.energy(s, arg) >= 20: app.web_packs.prefetch(arg)
		"expedition_note":
			heading(g.worlds[arg].name)
			info(g.worlds[arg].note, MINT)
			if app.world and s.world == arg:
				heading("Порядок настройки")
				info(app.world.puzzle_tip(), GOLD)
				var snapshot: Dictionary = s.expeditions.get(arg, {})
				if snapshot.get("claimed", false): info("Артефакт извлечён. Можно возвращаться.")
				elif snapshot.get("opened", false): info("Хранилище открыто. Заберите находку за третьим узлом.")
				else: info("Включено узлов: %d из 3" % int(snapshot.get("step", 0)))
		"meet":
			var p = g.people[arg]
			heading(p.name + "   /   " + p.kind)
			preview(arg, true)
			info(["Покажешь, что растёт за кольцом?", "Люблю перебирать запасы!", "Я знаю самые быстрые тропы.", "Хочу рассказывать гостям о лесе.", "Я легко подниму целый прилавок!", "У вас есть что починить?", "Знаю, как найти жилу даже в темноте.", "Для меня минута длится вечность.", "По моим часам очередь уже подошла.", "Собираю записи об исчезнувших мирах."][arg])
			info("Специальность • " + p.role, MINT)
			info("Сегодня слёт мастеров. Я готов помочь без подарка!" if s.event == 7 else "Принесите в рюкзаке подарок • " + g.items[p.gift].name, GOLD)
			act("Пригласить" if s.event == 7 else "Подарить и пригласить", invite, true)
		"team":
			if not s.staff.size(): info("Встретьтесь с жителями других миров и заслужите их доверие подарком.")
			var order_ids = s.staff.keys()
			order_ids.sort_custom( func(i, j): return s.staff[i].priority > s.staff[j].priority)
			for i in order_ids:
				var p = g.people[i]
				var job = "В пути"
				for n in s.npcs:
					if n.staff == i: job = jobs.get(n.job, "На смене")
				goto("%s  •  %s    /    %s" % [p.name, p.kind, job], "staff", i)
		"staff":
			var p = g.people[arg]
			var person = s.staff[arg]
			heading("%s   /   %s" % [p.name, p.role])
			info("Уровень %d    /    Выполнено %d    /    Силы %d%%    /    Груз %d" % [g.level(arg), person.xp, person.energy, p.capacity + g.level(arg) - 1])
			for i in modes.size(): act(modes[i], assign.bind(i), person.mode == i)
			act("Приоритет   /   " + ["Низкий", "Обычный", "Высокий"][person.priority], priority)
		"note":
			heading(g.worlds[arg].name)
			info(logs[arg], LIGHT)
			if g.flag("chapter"):
				heading("Свет в окне")
				info(chapter, GOLD)
		"quest":
			heading(g.goal())
			var tip: Dictionary = g.next_hint(g.settings.touch)
			heading("Что сделать сейчас: " + tip.title)
			info(tip.body, MINT)
			if s.gates[0] > 0: goto(clockmaker_link(), "clockmaker")
			if not g.business_checklist().is_empty():
				heading("Цели для зала " + str(s.stage + 1))
				business_progress()
			info("Записи владельца  %d / 3    •    Встречи  %d / 10    •    Атлас  %d / %d" % [s.notes.size(), s.met.size(), g.AlchemyTrade.atlas_count(g), g.AlchemyTrade.atlas_total(g)])
			for id in s.notes: goto("Дневник   /   " + g.worlds[id].name, "note", id)
			if s.stage >= 5:
				heading("Дальние экспедиции")
				info("Извлечено артефактов   %d / %d" % [EXP.count_complete(g), EXP.EXTRA.size()], MINT)
				goto("Карта маршрутов", "expeditions")
				for id in EXP.EXTRA:
					if s.expeditions.get(id, {}).get("reads", false): goto("Схема   /   " + g.worlds[id].name, "expedition_note", id)
			if g.flag("chapter"): info(chapter, GOLD)
			heading("Поручения")
			for q in [["Исследовать три образца", s.studied.size() >= 3], ["Завершить заказ", g.flag("order")], ["Собрать команду из троих", s.staff.size() >= 3], ["Отдать смену сотруднику", s.task_count >= 8], ["Сохранить реликвию", s.display.size() > 0]]:
				if s.quests.has(q[0]): info("OK   " + q[0], MINT)
				elif q[1]: act(q[0] + "    /    Забрать 75 р.", reward.bind(q[0]), true)
				else: info("•   " + q[0])
		"book":
			heading("Миры   /   " + str(s.visits.size()) + " из " + str(EXP.ALL.size()))
			for i in EXP.ALL:
				var world_data: Dictionary = g.worlds[i]
				info((world_data.name + "   •   " + str(world_data.get("biome", ["", "Грибные террасы", "Кристальные шахты", "Застывшие часы", ""][mini(i, 4)]))) if s.visits.has(i) else "?    Неизвестный мир")
			goto("Карта дальних экспедиций", "expeditions")
			goto("Книга рецептов", "cookbook")
			heading("Существа и сотрудники")
			for i in g.people.size():
				var p = g.people[i]
				if s.met.has(i): info("%s • %s   /   %s   /   %s" % [p.name, p.kind, p.role, g.worlds[int(p.world)].name], MINT if s.staff.has(i) else LIGHT)
				else: info("?    Неизвестное существо")
			var atlas: Array = g.AlchemyTrade.atlas_keys(g)
			for section in 4:
				heading(["Товары Земли", "Ресурсы", "Изделия", "Артефакты"][section])
				for k in atlas:
					if section == 3 and g.AlchemyTrade.handles(str(k)): continue
					var it = g.items[k]
					if [it.origin == 0, it.origin >= 1 and it.origin != 4, it.origin == 4, it.rarity >= 4][section]:
						var r = item_row(k, "", not s.seen.has(k))
						if s.seen.has(k): goto("Открыть", "item", k, r)
		"item":
			var it = g.items[arg]
			item_row(arg, "    /    " + g.RARITY[int(it.rarity)])
			preview(arg, false)
			info(g.worlds[int(it.origin)].name + "    •    " + it.category + "    •    " + it.source)
			info(it.description, LIGHT)
			if it.origin in [0, 4] or s.studied.has(arg):
				info("%s    /    База %d р.    /    Спрос ×%.2f" % [it.property, it.price, g.demand(arg)], GOLD)
			else: info("Полные свойства откроются в лаборатории.")
			info("%s   /   Размер %d    /    Стопка %d" % [it.storage, it.size, it.stack])
			for r in g.recipes:
				if r.cost.has(arg): info("Используется • " + g.items[r.out].name, MINT)
		"cookbook":
			for i in g.recipes.size():
				var r = g.recipes[i]
				heading(g.items[r.out].name if g.available_recipe(i) else "?   Неизученный рецепт")
				info(formula(r))

func expedition_open(world: int) -> void :
	if EXP.open_gate(g, world): refresh()

func assign(mode):
	s.staff[arg].mode = mode
	for n in s.npcs:
		if n.staff == arg: app.tasks.cancel(n)
	refresh()

func priority():
	s.staff[arg].priority = (s.staff[arg].priority + 1) % 3
	refresh()

func reward(id):
	if s.quests.has(id): return
	s.quests.append(id)
	g.log_cash(75, id)
	s.rep += 1
	refresh()

func gate_up():
	g.improve_gate(arg)
	refresh()

func invite():
	g.teach(arg)
	if s.staff.has(arg): close()

func formula(r):
	var strings = []
	for k in r.cost: strings.append(g.items[k].name + " × " + str(int(r.cost[k])))
	return "  +  ".join(strings)

func production_page():
	match page:
		"lab":
			info("Изучайте запасы склада. После анализа образец вернётся в коробку. Все ингредиенты рецепта нужно изучить.")
			if s.research.size(): heading("%s   /   %d с" % [g.items[s.research.key].name, ceili(s.research.left)])
			else:
				for k in s.stock:
					if g.items[k].origin in [1, 2, 3] and not s.studied.has(k): button(item_row(k), "Изучить", study.bind(k))
			goto("Рецепты", "cookbook")
			heading("Изучено  •  " + str(s.studied.size()))
			for k in s.studied: goto("Свойства", "item", k, item_row(k))
		"craft":
			if s.done.size(): act("Забрать готовое на склад   /   " + str(s.done.values().reduce( func(x, y): return x + y, 0)), collect, true)
			info("Очередь %d / 4    •    Износ %d%%" % [s.queue.size(), s.wear])
			for q in s.queue: info("%s    /    %d с" % [g.items[g.recipes[q.id].out].name, ceili(q.left)], GOLD)
			if s.wear > 0: act("Обслужить станцию   /   25 р.", repair)
			if s.auto >= 0: act("Отключить автосинтез", set_auto.bind(-1))
			for i in g.recipes.size():
				var r = g.recipes[i]
				heading(g.items[r.out].name)
				info(formula(r), LIGHT)
				if g.available_recipe(i):
					var line = row()
					button(line, "Создать   /   %d р.  •  %d с" % [r.fee, r.seconds], make.bind(i), g.can_make(i))
					if s.stage >= 5: button(line, "Авто", set_auto.bind(i), s.auto == i)
				else: info("Изучите ингредиенты" + (" и найдите архивариуса или все дневники" if i == 14 else ""))
		"garden":
			if s.plant.size():
				heading(g.items[s.plant.key].name)
				if s.plant.left > 0: info("До созревания %d с" % ceili(s.plant.left))
				else: act("Собрать урожай ×3", harvest, true)
			else:
				info("Посадите один растительный образец со склада. Через 32 секунды созреют три.")
				for k in s.stock:
					if k in ["l1", "l2", "l3", "l5", "l8", "l9"]: button(item_row(k), "Посадить", plant.bind(k))
		"museum":
			heading("Коллекция   %d / 8" % s.display.size())
			for k in s.display: button(item_row(k), "На склад", exhibit.bind(k, false))
			if s.display.size() < 8:
				info("Редкие предметы на складе")
				for k in s.stock:
					if g.items[k].rarity >= 2 and not s.display.has(k): button(item_row(k), "Выставить", exhibit.bind(k, true))

func exhibit(k, put_in):
	if put_in: g.move(s.stock, s.display, k, 1)
	else: g.move(s.display, s.stock, k, 1)
	g.change.emit("machine")
	refresh()

func plant(k):
	g.add(s.stock, k, -1)
	s.plant = {"key": k, "left": 32.0}
	g.change.emit("machine")
	close()

func harvest():
	g.add(s.stock, s.plant.key, 3)
	s.plant = {}
	g.change.emit("machine")
	close()

func study(k):
	if g.study(k): close()

func collect():
	for k in s.done.keys(): g.move(s.done, s.stock, k, s.done[k])
	g.change.emit("machine")
	g.change.emit("hand")
	refresh()

func repair():
	if g.spend(25, "Обслуживание"):
		s.wear = 0
		refresh()

func set_auto(i):
	s.auto = i
	refresh()

func make(i):
	g.craft(i)
	refresh()

func preview(key, friend, gear: String = "", gear_tier: int = 0):
	var stage_card = panel(list, "102f3bab", 15, 10)
	var center = CenterContainer.new()
	stage_card.add_child(center)
	var panel3 = SubViewportContainer.new()
	center.add_child(panel3)
	var v = SubViewport.new()
	v.size = Vector2i(280, 192) if not gear.is_empty() else Vector2i(190, 166)
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	panel3.add_child(v)
	if gear.is_empty() and not friend and g.AlchemyTrade.handles(str(key)):
		panel3.custom_minimum_size = Vector2(190,166)
		panel3.stretch = true
	if not gear.is_empty():
		panel3.custom_minimum_size = Vector2(280, 192)
		panel3.stretch = true
	panel3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view = Camera3D.new()
	v.add_child(view)
	view.position = Vector3(0, 0.21, 1.81)
	view.fov = 38
	view.look_at(Vector3.ZERO)
	var lamp = DirectionalLight3D.new()
	v.add_child(lamp)
	lamp.rotation_degrees = Vector3(-32, -42, 0)
	lamp.light_energy = 0.94
	var fill = DirectionalLight3D.new()
	v.add_child(fill)
	fill.rotation_degrees = Vector3(-15, 58, 0)
	fill.light_energy = 0.66
	preview_model = app.a.group(v)
	if gear == "tool":
		var stand: Node3D = app.a.group(preview_model, Vector3(0, - 0.394, 0))
		stand.scale = Vector3.ONE * 2.7
		stand.rotation.z = - 0.42
		CutterArt.attach(app.a, stand, gear_tier + 1)
	elif gear == "pack":
		var model = PackArt.attach(app.a, preview_model, gear_tier)
		model.scale = Vector3.ONE * 2.5
	elif friend:
		var b = app.a.actor(preview_model, key, true)
		b.base.position.y = - 0.51
		b.base.scale = Vector3.ONE * 0.65
	else: app.a.product(preview_model, Vector3(0, - 0.44, 0), key, 3)
