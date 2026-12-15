extends RefCounted
## Portal Market · device defaults and launch sheets. No gameplay input remap.
## All measures on the canvas are logical units, not browser CSS pixels.
const Save := preload("res://scripts/save.gd")
const IVORY := Color("fff0d7")
const BRASS := Color("e6bc84")
const CYAN := Color("a4e9ed")
const INK := Color("15161b")

static func safe_rect(view_size: Vector2) -> Rect2:
	var whole := Rect2(Vector2.ZERO, view_size)
	if OS.has_feature("web"):
		# Query env() only at layout time. Do not retain elements, timers or handlers.
		var data = JSON.parse_string(str(JavaScriptBridge.eval("""(() => {
			const probe=document.createElement('i');
			probe.style.cssText='position:fixed;visibility:hidden;pointer-events:none;inset:0;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
			document.body.appendChild(probe);
			const cs=getComputedStyle(probe);
			const result=[innerWidth,innerHeight,...[cs.paddingLeft,cs.paddingTop,cs.paddingRight,cs.paddingBottom].map(t=>parseFloat(t)||0)];
			probe.remove();
			return JSON.stringify(result);
		})()""")))
		if data is Array and data.size() == 6 and data[0] > 0 and data[1] > 0:
			var ratio := view_size / Vector2(data[0], data[1])
			var begin := (Vector2(data[2], data[3]) * ratio).ceil()
			var end := (Vector2(data[4], data[5]) * ratio).ceil()
			var inner := Rect2(begin, view_size - begin - end)
			if inner.has_area(): return whole.intersection(inner)
	elif OS.has_feature("mobile"):
		var pixels := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if pixels.x > 0 and pixels.y > 0 and safe.has_area():
			var inner := whole.intersection(Rect2(safe.position * view_size / pixels, safe.size * view_size / pixels))
			if inner.has_area(): return inner
	return whole

static func configure(settings: Dictionary, saved: Dictionary) -> void:
	var touch := OS.has_feature("mobile")
	var low := touch
	if OS.has_feature("web"):
		# Touch-capable laptops with a primary mouse keep mouse/keyboard defaults.
		touch = bool(JavaScriptBridge.eval("matchMedia('(pointer:coarse)').matches || (!matchMedia('(pointer:fine)').matches && navigator.maxTouchPoints > 0)"))
		low = touch or bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('quality')==='fast' || (new URLSearchParams(location.search).get('quality')!=='native' && ((navigator.hardwareConcurrency || 8)<=2 || (navigator.deviceMemory || 8)<=2))"))
	settings.touch = touch
	settings.quality = 0 if low else 1
	# Automatic defaults are not preferences. Explicit saved choices always win.
	settings.merge(saved, true)
	if not settings.touch is bool: settings.touch = touch
	if not settings.quality is int or settings.quality < 0 or settings.quality > 2:
		settings.quality = 0 if low else 1

# Called instead of the standard draw_page for the four launch sheets. Keep
# the game's real save, confirmation and licence builders as the source of truth.
static func mount(ui) -> void:
	var view: Vector2 = ui.get_viewport().get_visible_rect().size
	var area := safe_rect(view)
	var display_w := float(ui.get_window().size.x)
	if OS.has_feature("web"):
		display_w = float(JavaScriptBridge.eval("Number(innerWidth || 1)"))
	var u := maxf(1.0, view.x / display_w) if display_w > 48 else 1.0
	var usable := area.size / u
	var compact := usable.y < 500
	var narrow := usable.x < 460
	var split: bool = compact and usable.x >= 538 and ui.page == "options"
	var inset := 8 if narrow or compact else 22
	var pad := 12 if narrow or compact else 24
	var width := minf(768 if split else 606, usable.x - 2*inset)
	var height := minf(546, usable.y - 2*inset)
	if ui.page == "load": height = minf(height, 313.0)
	if ui.page == "new": height = minf(height, 260.0)
	if split: height = minf(height, 336.0)
	var panel: PanelContainer = ui.window
	var size := (Vector2(width, height) * u).floor()
	var pos := (area.get_center() - size*0.5).round()
	ui.pin(panel, 0, 0, pos.x, pos.y, size.x, size.y)
	var frame := _box("101923fc", "c39c68bd", pad, u)
	frame.content_margin_top = roundf((8 if compact else 15)*u)
	frame.content_margin_bottom = frame.content_margin_top
	frame.shadow_color = Color("03070b70")
	frame.shadow_size = roundi(12*u)
	panel.add_theme_stylebox_override("panel", frame)
	var stack: VBoxContainer = panel.get_child(0)
	stack.add_theme_constant_override("separation", roundi((6 if compact else 12)*u))
	var identity: VBoxContainer = stack.get_node("MenuIdentity")
	var eyebrow: Label = identity.get_child(0)
	eyebrow.text = "PORTAL MARKET    /    ПОРТОВАЯ, 7"
	eyebrow.visible = not compact
	eyebrow.add_theme_font_size_override("font_size", roundi(11*u))
	eyebrow.add_theme_color_override("font_color", BRASS)
	var row: HBoxContainer = identity.get_child(1)
	var title: Label = row.get_child(0)
	if ui.page == "credits": title.text = "Об игре"
	title.add_theme_color_override("font_color", IVORY)
	title.add_theme_font_size_override("font_size", roundi((21 if narrow or compact else 28)*u))
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if is_instance_valid(ui.menu_balance):
		ui.menu_balance.get_parent().visible = not narrow and not compact
	var back: Button = row.get_child(-1)
	_button(back, u)
	back.name = "Back"
	back.custom_minimum_size.x = roundf((92 if narrow else 108)*u)
	stack.get_child(1).color = Color("e6bc845c")
	ui.scroll.follow_focus = true
	ui.scroll.scroll_deadzone = roundi(7*u)
	ui.list.add_theme_constant_override("separation", roundi((6 if compact else 9)*u))
	var sb: VScrollBar = ui.scroll.get_v_scroll_bar()
	var thumb := _box("b19a7b", "00000000", 3, u)
	thumb.content_margin_top = 8*u
	thumb.content_margin_bottom = 8*u
	sb.add_theme_stylebox_override("grabber", thumb)
	sb.add_theme_stylebox_override("grabber_hover", thumb)
	if ui.page == "options":
		_options(ui, u, width - 2*pad, split)
	else:
		ui.draw_page()
		_content(ui, u, narrow)
	if not ui.g.settings.touch:
		var selected: Control = ui.list.find_child("Preset%d" % ui.g.settings.quality, true, false)
		# Don't let Return/Space from the title immediately confirm a restart.
		if selected == null: selected = back
		selected.grab_focus()

static func _box(color: String, edge: String, pad: float, u: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color)
	box.border_color = Color(edge)
	box.set_border_width_all(maxi(1, roundi(u)))
	box.set_corner_radius_all(roundi(6*u))
	box.content_margin_left = roundf(pad*u)
	box.content_margin_right = box.content_margin_left
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box

static func _button(b: Button, u: float, active := false, small := false) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = ceilf(46*u)
	b.add_theme_font_size_override("font_size", roundi((14 if small else 16)*u))
	var pad := 3 if small else 10
	b.add_theme_stylebox_override("normal", _box("e6bc84" if active else "1a2936", "fee0af" if active else "43576a", pad, u))
	b.add_theme_stylebox_override("hover", _box("f5d6a5" if active else "263e4d", "f7ddb7" if active else "95d2d7", pad, u))
	b.add_theme_stylebox_override("pressed", _box("d29e63" if active else "203543", "f0bb78", pad, u))
	var focus := _box("00000000", "a4e9ed", 0, u)
	focus.set_border_width_all(maxi(2, roundi(2*u)))
	b.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(state, INK if active else IVORY)

static func _content(ui, u: float, narrow: bool) -> void:
	if ui.page == "load" and not ui.list.get_child_count():
		ui.info("Здесь появятся автосохранение и ручной слот.")
	for c in ui.list.get_children():
		if c is Button:
			_button(c, u, ui.page == "new", narrow)
			c.alignment = HORIZONTAL_ALIGNMENT_CENTER if ui.page == "new" else HORIZONTAL_ALIGNMENT_LEFT
			if ui.page == "load":
				var pieces: PackedStringArray = c.text.split("    /    ")
				if pieces.size() == 4:
					c.text = "%s   ·   %s\n%s   ·   %s" % [pieces[0], pieces[1], pieces[2], pieces[3]]
				c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				c.custom_minimum_size.y = ceilf(74*u)
		elif c is PanelContainer:
			var card := _box("16232f", "314655", 12, u)
			card.content_margin_top = roundf(11*u)
			card.content_margin_bottom = card.content_margin_top
			c.add_theme_stylebox_override("panel", card)
			var body: Label = c.get_child(0)
			body.add_theme_color_override("font_color", Color("e5e5e2"))
			body.add_theme_font_size_override("font_size", roundi((15 if narrow else 16)*u))
		elif c is VBoxContainer and c.get_child(-1) is Label:
			c.get_child(0).hide()
			c.get_child(-1).add_theme_color_override("font_color", CYAN)
			c.get_child(-1).add_theme_font_size_override("font_size", roundi(17*u))

static func _options(ui, u: float, width: float, split: bool) -> void:
	var left: VBoxContainer = ui.list
	var right: VBoxContainer = left
	if split:
		var cols := HBoxContainer.new()
		ui.list.add_child(cols)
		cols.add_theme_constant_override("separation", roundi(16*u))
		left = VBoxContainer.new()
		right = VBoxContainer.new()
		for col in [left, right]:
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", roundi(7*u))
			cols.add_child(col)
		width = width*0.5 - 8.0
	var small := width < 360.0
	var heading: Label = ui.txt(left, "Графика", roundi(16*u), IVORY)
	heading.name = "Graphics"
	var presets: BoxContainer = VBoxContainer.new() if width < 224 else HBoxContainer.new()
	left.add_child(presets)
	presets.add_theme_constant_override("separation", roundi((5 if small else 9)*u))
	var note: Label = ui.txt(left, "", roundi((13 if small else 14)*u), CYAN, true)
	var choose := func(index: int):
		for b: Button in presets.get_children():
			_button(b, u, b.get_index() == index, small)
		note.text = _quality_note(ui, index)
	for i in 3:
		var apply := func():
			if ui.g.settings.quality != i:
				ui.g.settings.quality = i
				ui.app.apply_settings()
				Save.write("options", ui.g.settings)
			choose.call(i)
		var b: Button = ui.button(presets, ["Низкая", "Средняя", "Высокая"][i], apply)
		b.name = "Preset%d" % i
	choose.call(int(ui.g.settings.quality))
	_slider(ui, right, "Громкость", "volume", 0, 1, u)
	_slider(ui, right, "Чувствительность", "sens", 0.25, 2.5, u)
	var touch: Button = ui.button(left, "", func(): pass)
	touch.name = "TouchControls"
	_button(touch, u, false, small)
	var describe := func(): touch.text = "Сенсорное управление: " + ("вкл" if ui.g.settings.touch else "выкл")
	describe.call()
	touch.pressed.connect(func():
		ui.g.settings.touch = not ui.g.settings.touch
		ui.controls()
		describe.call()
		Save.write("options", ui.g.settings)
	)
	if Fullscreen.available():
		var fs := Fullscreen.new()
		fs.name = "Fullscreen"
		left.add_child(fs)
		_button(fs, u, false, small)
	var credits: Button = ui.button(right, "Об игре и лицензиях   ›", ui.show_page.bind("credits"))
	credits.name = "Credits"
	_button(credits, u, false, small)
	if ui.app.playing and ui.s and int(ui.s.world)==8 and ui.app.world and ui.app.world.new_storm:
		_storm_effects(ui,u,small)

static func _storm_effects(ui,u:float,small:bool)->void:
	var area:=VBoxContainer.new()
	area.name="StormOnlyEffectOptions"
	ui.list.add_child(area)
	area.add_theme_constant_override("separation",roundi(6*u))
	var title:Label=ui.txt(area,"Вспышки и частицы грозы",roundi(16*u),IVORY)
	title.name="StormEffectsTitle"
	var row:=HBoxContainer.new()
	area.add_child(row)
	row.add_theme_constant_override("separation",roundi(4*u))
	var soft_default:=0 if ui.app._held_quiet else 1
	var choose:=func(value:int):
		for child:Button in row.get_children():
			_button(child,u,child.get_index()==value,true)
	for i:int in 3:
		var action:=func():
			ui.g.settings["stf_effects"]=i
			ui.app.apply_settings()
			Save.write("options",ui.g.settings)
			choose.call(i)
		var b:Button=ui.button(row,["Без вспышек","Мягко","Полные"][i],action)
		b.name="StormEffect%d"%i
		b.custom_minimum_size.y=roundf(51*u)
	choose.call(clampi(int(ui.g.settings.get("stf_effects",soft_default)),0,2))
	if ui.app._held_quiet:
		ui.txt(area,"Полные эффекты приглушены системной настройкой движения.",roundi(13*u),CYAN,true)

static func _quality_note(ui, q: int) -> String:
	if q > 0 and OS.has_feature("web") and bool(JavaScriptBridge.eval("Boolean(window.portalPC?.lowDetail())")):
		return "Автоснижение: до 74%, без теней"
	return ["3D: 72%   ·   Без теней", "3D: 92%   ·   С тенями", "3D: 100%   ·   С тенями"][q]

static func _slider(ui, parent: Control, title: String, key: String, low: float, high: float, u: float) -> void:
	var field := VBoxContainer.new()
	field.add_theme_constant_override("separation", 0)
	parent.add_child(field)
	var row: HBoxContainer = ui.row(field)
	var label: Label = ui.txt(row, title, roundi(15*u), IVORY)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number: Label = ui.txt(row, "", roundi(15*u), CYAN)
	var slider := HSlider.new()
	slider.name = key.capitalize()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.custom_minimum_size.y = ceilf(44*u)
	slider.value = ui.g.settings[key]
	slider.scrollable = false
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for id in ["slider", "grabber_area", "grabber_area_highlight"]:
		var track := _box("3c4c5d" if id == "slider" else "dfb882", "00000000", 0, u)
		track.content_margin_top = ceilf(3*u)
		track.content_margin_bottom = track.content_margin_top
		slider.add_theme_stylebox_override(id, track)
	field.add_child(slider)
	var readout := func(value: float):
		number.text = ("%d%%" % roundi(value*100)) if key == "volume" else ("%.2f×" % value).replace(".", ",")
	readout.call(slider.value)
	var save := func():
		if slider.get_meta("dirty", false):
			Save.write("options", ui.g.settings)
			slider.set_meta("dirty", false)
	slider.value_changed.connect(func(value):
		readout.call(value)
		ui.g.settings[key] = value
		if key == "volume":
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.00001, value)))
		slider.set_meta("dirty", true)
		if not slider.get_meta("drag", false): save.call()
	)
	slider.drag_started.connect(func(): slider.set_meta("drag", true))
	slider.drag_ended.connect(func(_changed):
		slider.set_meta("drag", false)
		save.call()
	)
	slider.tree_exiting.connect(save)

class Fullscreen extends Button:
	var _doc: JavaScriptObject
	var _changed: JavaScriptObject

	static func available() -> bool:
		if OS.has_feature("web"):
			return bool(JavaScriptBridge.eval("""(() => {
				const c=document.getElementById('canvas'),d=document;
				return !!(c && ((d.fullscreenEnabled && c.requestFullscreen && d.exitFullscreen) ||
				    (d.webkitFullscreenEnabled && c.webkitRequestFullscreen && d.webkitExitFullscreen)));
			})()"""))
		return DisplayServer.get_name() != "headless" and OS.has_feature("pc")

	func _ready() -> void:
		if OS.has_feature("web"):
			_doc = JavaScriptBridge.get_interface("document")
			_changed = JavaScriptBridge.create_callback(_update)
			_doc.addEventListener("fullscreenchange", _changed)
			_doc.addEventListener("webkitfullscreenchange", _changed)
			_doc.addEventListener("fullscreenerror", _changed)
		pressed.connect(_toggle)
		_update()

	func _exit_tree() -> void:
		if _doc:
			_doc.removeEventListener("fullscreenchange", _changed)
			_doc.removeEventListener("webkitfullscreenchange", _changed)
			_doc.removeEventListener("fullscreenerror", _changed)
			_changed = null
			_doc = null

	func _update(events = []) -> void:
		if not events.is_empty() and events[0].type == "fullscreenerror":
			text = "Браузер запретил полный экран"
			return
		var on := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if OS.has_feature("web"):
			on = bool(JavaScriptBridge.eval("Boolean(document.fullscreenElement || document.webkitFullscreenElement)"))
		text = "Выйти из полного экрана" if on else "Во весь экран"

	func _toggle() -> void:
		if OS.has_feature("web"):
			# Synchronous with the real Button press. Never auto-enter on launch,
			# defer the request, or turn the next unrelated tap into fullscreen.
			var ok := bool(JavaScriptBridge.eval("""(() => {
				const d=document,c=d.getElementById('canvas');
				if (!c || (window.event && !window.event.isTrusted) ||
				    (navigator.userActivation && !navigator.userActivation.isActive)) return false;
				try {
					const p=(d.fullscreenElement||d.webkitFullscreenElement)
					    ? (d.exitFullscreen||d.webkitExitFullscreen).call(d)
					    : (c.requestFullscreen||c.webkitRequestFullscreen).call(c);
					p?.catch(()=>{}); return true;
				} catch(e){ return false; }
			})()"""))
			if not ok: text = "Полный экран недоступен"
			return
		var on := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)
		_update()
