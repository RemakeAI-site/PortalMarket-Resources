extends RefCounted
## Portal Market's brass storefront. No external fonts/images or loading gate.
## The original title page continues to own all callbacks and save decisions.
const TitleMotion := preload("res://scripts/title_motion.gd")
const Device := preload("res://scripts/premium_device.gd")
const Save := preload("res://scripts/save.gd")
const Glyph := preload("res://scripts/hud_skin.gd")
const IVORY := Color("fff0d7")
const BRASS := Color("e6bc84")
const CYAN := Color("a4e9ed")
const INK := Color("221b14")
const MARK := """<svg xmlns="http://www.w3.org/2000/svg" width="818" height="294" viewBox="0 0 818 294"><g fill-rule="evenodd" transform="translate(2 5)"><g fill="#fff0d7"><path transform="translate(0 0)" d="M0 0H57C93 0 111 14 111 40S92 82 56 82H38V120C38 133 40 136 59 136V140H0V136C15 136 18 133 18 120V20C18 8 15 4 0 4ZM38 6V76H55C80 76 89 62 89 40C89 18 79 6 55 6Z"/><path transform="translate(128 0)" d="M66 -3C104 -3 132 26 132 70S104 143 66 143S0 114 0 70S28 -3 66 -3ZM66 3C37 3 22 28 22 70S37 137 66 137S110 112 110 70S95 3 66 3Z"/><path transform="translate(284 0)" d="M0 0H58C95 0 111 15 111 37C111 57 98 68 75 74L111 122C118 132 125 136 134 136V140H101L55 77H38V120C38 133 40 136 56 136V140H0V136C15 136 18 133 18 120V20C18 8 15 4 0 4ZM38 6V71H50C76 71 89 59 89 38S77 6 54 6Z"/><path transform="translate(428 0)" d="M3 0H122L125 36H120C116 12 110 7 92 7H73V118C73 133 76 136 94 136V140H31V136C49 136 52 133 52 118V7H33C15 7 9 12 5 36H0Z"/><path transform="translate(542 0)" d="M70 -3H75L126 119C132 133 134 135 145 136V140H91V136C102 135 108 134 103 121L92 94H39L29 119C24 132 27 135 44 136V140H0V136C11 135 15 132 22 116ZM42 87H89L66 30Z"/><path transform="translate(700 0)" d="M0 0H59V4C41 4 38 7 38 21V121C38 131 40 133 52 133H65C89 133 97 128 108 102H113L103 140H0V136C15 136 18 133 18 120V20C18 8 15 4 0 4Z"/></g><path fill="#a4e9ed" d="M194 29C197 61 199 65 224 70C199 74 197 79 194 111C191 79 189 74 164 70C189 65 191 61 194 29Z"/><path fill="#e6bc84" d="M128 85C116 94 109 103 113 108C123 125 276 52 275 35C274 29 260 30 252 32L250 29C269 25 276 27 279 32C290 55 124 136 109 111C104 103 113 92 127 82Z"/><g transform="translate(0 169) scale(.836)" fill="#e6bc84"><path transform="translate(0 0)" d="M0 0H39L84 108L127 0H164V4C149 4 146 7 146 21V119C146 133 149 136 164 136V140H107V136C123 136 126 133 126 119V20L77 142H74L25 25V116C25 132 28 136 45 136V140H0V136C15 136 18 132 18 116V21C18 8 15 4 0 4Z"/><path transform="translate(188 0)" d="M70 -3H75L126 119C132 133 134 135 145 136V140H91V136C102 135 108 134 103 121L92 94H39L29 119C24 132 27 135 44 136V140H0V136C11 135 15 132 22 116ZM42 87H89L66 30Z"/><path transform="translate(364 0)" d="M0 0H58C95 0 111 15 111 37C111 57 98 68 75 74L111 122C118 132 125 136 134 136V140H101L55 77H38V120C38 133 40 136 56 136V140H0V136C15 136 18 133 18 120V20C18 8 15 4 0 4ZM38 6V71H50C76 71 89 59 89 38S77 6 54 6Z"/><path transform="translate(530 0)" d="M0 0H57V4C41 4 38 7 38 21V75L93 20C105 8 104 5 87 4V0H137V4C125 5 119 6 104 21L60 65L119 123C129 133 134 135 145 136V140H108L46 77L38 85V119C38 133 41 136 57 136V140H0V136C15 136 18 133 18 119V21C18 8 15 4 0 4Z"/><path transform="translate(703 0)" d="M0 0H104L106 33H101C97 12 92 7 74 7H38V64H67C82 64 84 60 87 43H91V93H87C84 75 82 71 67 71H38V121C38 131 40 133 52 133H71C90 133 99 128 109 105H114L104 140H0V136C15 136 18 133 18 120V20C18 8 15 4 0 4Z"/><path transform="translate(847 0)" d="M3 0H122L125 36H120C116 12 110 7 92 7H73V118C73 133 76 136 94 136V140H31V136C49 136 52 133 52 118V7H33C15 7 9 12 5 36H0Z"/></g></g></svg>"""
static var _mark: Texture2D

static func mount(ui) -> void:
	var root := Control.new()
	root.name = "PremiumTitle"
	ui.window = root
	ui.overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer(root, "Shade")
	_layer(root, "FloorFade")
	var identity := _group(root, "Identity")
	var address := _text(identity, "Address", "ПОРТОВАЯ, 7", BRASS)
	address.draw.connect(_rule.bind(address))
	var sign := _layer(identity, "Mark")
	sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sign.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _mark == null:
		var image := Image.new()
		if image.load_svg_from_string(MARK) == OK:
			image.generate_mipmaps()
			_mark = ImageTexture.create_from_image(image)
	sign.texture = _mark
	if _mark == null:
		_text(sign, "Wordmark", "PORTAL MARKET", IVORY)
	_text(identity, "Tagline", "МАГАЗИН МЕЖДУ МИРАМИ", Color("f6e5ca"))
	if Save.survey_mode():
		_text(identity, "Survey", "Режим осмотра   ·   Все 10 миров открыты", CYAN)

	var scroll := ScrollContainer.new()
	scroll.name = "Actions"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	root.add_child(scroll)
	ui.scroll = scroll
	var list := VBoxContainer.new()
	list.name = "Commands"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	ui.list = list
	# Keep the real Button instances (including their original button signals and save data).
	# Discard only the legacy panel's decorative title and intro labels.
	ui.draw_page()
	for child in list.get_children():
		if not child is Button: child.free()
	var actions := list.get_children()
	# Resolve focus neighbours only after every sibling has its stable name.
	for i in actions.size():
		actions[i].name = "Launch" if i == 0 else "Action%d" % i
	for i in actions.size():
		var b: Button = actions[i]
		b.text = b.text.trim_suffix("   ›")
		b.set_meta("title_text", b.text)
		b.accessibility_name = b.text
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.focus_previous = b.get_path_to(actions[i - 1])
		b.focus_next = b.get_path_to(actions[(i + 1) % actions.size()])
		b.focus_neighbor_top = b.focus_previous
		b.focus_neighbor_bottom = b.focus_next
		b.draw.connect(_etch.bind(b, i == 0))
	var footer := _group(root, "Footer")
	_text(footer, "Version", "Версия " + str(ProjectSettings.get_setting("application/config/version")), Color("dfd6c6d9"))
	var hints := _group(footer, "Keys")
	hints.draw.connect(_keys.bind(hints))
	root.resized.connect(_arrange.bind(root, ui))
	_arrange(root, ui)
	if not actions.is_empty(): actions[0].grab_focus()
	TitleMotion.install(root, actions, ui.app._held_quiet)

static func _group(parent: Control, tag: String) -> Control:
	var box := Control.new()
	box.name = tag
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box

static func _layer(parent: Control, tag: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = tag
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect

static func _text(parent: Control, tag: String, caption: String, color: Color) -> Label:
	var label := Label.new()
	label.name = tag
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("070c10c4"))
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.clip_text = true
	var variation := FontVariation.new()
	variation.base_font = label.get_theme_font("font")
	label.add_theme_font_override("font", variation)
	parent.add_child(label)
	return label

static func _size_label(label: Label, rect: Rect2, fs: float, tracking: float) -> void:
	var font: FontVariation = label.get_theme_font("font")
	font.spacing_glyph = roundi(tracking)
	var point := roundi(fs)
	while font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x > rect.size.x - 1:
		if font.spacing_glyph > 0: font.spacing_glyph -= 1
		elif point > 8: point -= 1
		else: break
	label.add_theme_font_size_override("font_size", point)
	label.position = rect.position.round()
	label.size = rect.size.round()

static func _gradient(vert: bool, stops: Array, colors: Array) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 4 if vert else 192
	texture.height = 192 if vert else 4
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2.DOWN if vert else Vector2.RIGHT
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array(stops)
	texture.gradient.colors = PackedColorArray(colors)
	return texture

static func _arrange(root: Control, ui) -> void:
	if not root.visible or not root.is_inside_tree() or not root.size.x or not root.size.y: return
	var area := Device.safe_rect(root.size)
	var w := area.size.x
	var h := area.size.y
	var portrait := root.size.x < root.size.y
	# Logical Godot coordinates are not always CSS pixels. Guard the real tap size.
	var css_width := float(root.get_window().size.x)
	if OS.has_feature("web"):
		css_width = float(JavaScriptBridge.eval("Number(window.innerWidth || 1)"))
	var px := root.size.x / css_width if css_width >= 64.0 else 1.0
	var u := minf(w / 1152.0, h / 648.0) if not portrait else minf(w / 390.0, h / 800.0)
	u = maxf(u, minf(px, h / 310.0))
	var count: int = ui.list.get_child_count()
	var compact := h < 522.0 * u or (portrait and h < (880.0 if count >= 4 else 716.0) * u)
	var tight := compact and not portrait and count >= 4 and h < 365.0 * u
	var touch: bool = ui.g.settings.touch
	var width := minf(w * 0.837, 371*u) if portrait else clampf(346*u, w * 0.232, w * 0.391)
	width = roundf(width)
	var left := roundf(area.position.x + (w - width) * 0.5 if portrait else maxf(area.position.x + 8.0*u, root.size.x * 0.077))
	var inset := roundf(minf(19*u, h * (0.023 if tight else 0.044)))
	var footer_h := (39.0 if portrait else (0.0 if tight else 15.0)) * u if compact else 47.0 * u
	var button_h := ceilf(maxf(44.0*px, (44.0 if compact else 49.0)*u))
	var play_h := ceilf(maxf(button_h, (50.0 if compact else 61.0)*u))
	var gap := roundf((5.0 if tight else (6.0 if compact else 9.0)) * u)
	var total := play_h + (count - 1) * (button_h + gap)
	var space := (8.0 if tight else (16.0 if compact else 35.0)) * u
	var extra := (24.0 if tight else 29.0) * u if Save.survey_mode() else 0.0
	var title_before := (28.0 if compact else 38.0) * u
	var title_after := (27.0 if compact else 38.0) * u
	var mark_h := roundf(width * 294.0 / 818.0)
	var max_logo := h - total - space - extra - footer_h - inset*2.0
	if portrait: max_logo -= 0.361 * h
	if max_logo < mark_h + title_before + title_after: title_before = 0.0
	if max_logo < mark_h * 0.76 + title_after: title_after = 0.0
	mark_h = roundf(clampf(max_logo - title_before - title_after, mark_h * (0.5 if compact else 0.68), mark_h))
	var title_h := title_before + mark_h + title_after + extra
	var start := (h - footer_h - title_h - space - total) * 0.5
	if portrait: start += h * 0.195
	start = roundf(area.position.y + maxf(inset, minf(start, h - inset - footer_h - title_h - space - total)))
	var identity: Control = root.get_node("Identity")
	identity.position = Vector2(left, start)
	identity.size = Vector2(width, title_h)
	var address: Label = identity.get_node("Address")
	address.visible = title_before > 0
	_size_label(address, Rect2(0,0,width,21*u), 12.0*u, 2.8*u)
	var sign: TextureRect = identity.get_node("Mark")
	sign.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sign.position = Vector2(0,roundf(title_before))
	sign.size = Vector2(width,mark_h)
	if not sign.texture:
		_size_label(sign.get_node("Wordmark"), Rect2(Vector2.ZERO,sign.size), 35*u, 2*u)
	var tagline: Label = identity.get_node("Tagline")
	tagline.visible = title_after > 0
	_size_label(tagline, Rect2(0,title_before+mark_h+title_after-23*u,width,23*u), 13.0*u, 2.0*u)
	if extra > 0:
		var survey: Label = identity.get_node("Survey")
		survey.text = "Осмотр · Все 10 миров открыты" if width < 279*u else "Режим осмотра   ·   Все 10 миров открыты"
		_size_label(survey, Rect2(0,title_h-23*u,width,23*u), 15*u, 0)
	ui.list.add_theme_constant_override("separation", int(gap))
	for i in count:
		_dress(ui.list.get_child(i), i == 0, play_h if i == 0 else button_h, width, u)
	var actions_top := roundf(start + title_h + space)
	ui.scroll.position = Vector2(left, actions_top)
	ui.scroll.size = Vector2(width, minf(total, area.end.y - actions_top - inset - footer_h*0.5))
	var footer: Control = root.get_node("Footer")
	footer.position = Vector2(left, area.position.y)
	footer.size = Vector2(width if portrait else minf(root.size.x-left,area.end.x-8*u)-left, h)
	var version: Label = footer.get_node("Version")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_RIGHT
	var version_y := (inset*0.60) if compact and not portrait else h - (37.0 if compact else 46.0)*u
	_size_label(version, Rect2(0,version_y,footer.size.x,23*u), 13*u, 0)
	var keys: Control = footer.get_node("Keys")
	keys.visible = not touch and not compact and not portrait
	keys.position = Vector2(0, h - 47.0*u)
	keys.size = Vector2(width,25*u)
	keys.queue_redraw()
	var shade: TextureRect = root.get_node("Shade")
	if portrait:
		var threshold := clampf(start/root.size.y, 0.16, 0.72)
		shade.texture = _gradient(true, [0.0, threshold-0.15, threshold+0.02, 0.99], [Color("090e1208"), Color("090e1204"), Color("090e12bd"), Color("090e12f0")])
	else:
		var edge := (left + width) / root.size.x
		shade.texture = _gradient(false, [0.0, edge*0.68, edge+0.01, edge+0.21, 1.0], [Color("090e12ec"),Color("090e12d9"),Color("090e12ba"),Color("090e1200"),Color("090e1200")])
	root.get_node("FloorFade").texture = _gradient(true, [0.0, 0.15, 0.76, 1.0], [Color("060d1248"), Color("060d1200"), Color("060d1200"), Color("060d12a0")])

static func _box(fill: Color, edge: Color, u: float, pad: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(maxi(3,roundi(5*u)))
	box.set_border_width_all(maxi(1, roundi(u)))
	box.border_color = edge
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	box.content_margin_left = pad
	box.content_margin_right = pad*2.0
	return box

static func _dress(b: Button, primary: bool, height: float, width: float, u: float) -> void:
	var original: String = b.get_meta("title_text")
	b.text = original
	if width < 273*u:
		b.text = {"Продолжить осмотр": "Продолжить", "Начать осмотр заново": "Начать заново", "Загрузить сохранение": "Загрузить"}.get(original, original)
	var glyph := "play" if primary else "star"
	if original.begins_with("Загрузить"): glyph = "open"
	elif b.text == "Настройки": glyph = "tune"
	elif b.text == "Выход": glyph = "exit"
	b.icon = Glyph.icon(glyph, "24190e" if primary else "f1ce97")
	b.expand_icon = true
	var base_icon := roundi(minf((23.0 if primary else 21.0)*u,width*0.075))
	b.add_theme_constant_override("icon_max_width", base_icon)
	var sep := roundi(minf(15*u, width*0.044))
	b.add_theme_constant_override("h_separation", sep)
	b.custom_minimum_size = Vector2(0,height)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var pad := roundf(minf(19*u, width*0.058))
	var font := b.get_theme_font("font")
	var point := roundi((21 if primary else 18)*u)
	var reserve := maxf(pad*2.0, (48.0 if primary else 34.0)*u)
	while point > 10 and font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x > width-pad-reserve-base_icon-sep:
		point -= 1
	b.add_theme_font_size_override("font_size", point)
	b.add_theme_color_override("font_color", INK if primary else IVORY)
	b.add_theme_color_override("font_hover_color", INK if primary else Color.WHITE)
	b.add_theme_color_override("font_focus_color", INK if primary else IVORY)
	b.add_theme_color_override("font_pressed_color", INK if primary else BRASS)
	b.add_theme_stylebox_override("normal", _box(Color("f0c083") if primary else Color("131b20b6"), Color("ffe6bb") if primary else Color("e8cc9c51"),u,pad))
	b.add_theme_stylebox_override("hover", _box(Color("ffdaa2") if primary else Color("322d27ee"), Color("fff3d3") if primary else Color("e6bc84af"),u,pad))
	b.add_theme_stylebox_override("pressed", _box(Color("d9a061") if primary else Color("0d161cfa"), Color("e6bc84"),u,pad))
	var focus := _box(Color.TRANSPARENT,Color("fff2ccba") if primary else CYAN,u,0)
	focus.draw_center = false
	focus.set_expand_margin_all(-roundf(4*u))
	b.add_theme_stylebox_override("focus", focus)

static func _etch(b: Button, primary: bool) -> void:
	var u := b.size.y / (61.0 if primary else 49.0)
	var end := Vector2(b.size.x-minf(22*u,b.size.x*.065), b.size.y*0.5)
	end.x += 4.0 * u * float(b.get_meta(&"title_nudge", 0.0))
	var tint := Color("463320") if primary else Color("efd6adb8")
	var d := Vector2(5,-5)*u
	b.draw_polyline(PackedVector2Array([end-d*Vector2(1,-1),end,end-d]),tint,1.55*u,true)
	if primary: b.draw_line(end-Vector2(19*u,0),end,tint,1.55*u,true)

static func _rule(label: Label) -> void:
	var u := label.size.y/21.0
	var span := label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
	var half := floorf((label.size.x-span)*0.5-18*u)
	if half < 12*u: return
	for direction in [-1,1]:
		var origin := Vector2(0 if direction == 1 else label.size.x, label.size.y*0.5)
		var pin := origin + Vector2(half * direction,0)
		label.draw_line(origin, pin, Color("e6bc847d"), u, true)
		label.draw_colored_polygon(PackedVector2Array([pin+Vector2(-3,0)*u,pin+Vector2(0,3)*u,pin+Vector2(3,0)*u,pin+Vector2(0,-3)*u]),BRASS)

static func _keys(box: Control) -> void:
	var u := box.size.y/25.0
	var font := box.get_theme_default_font()
	var key_style := _box(Color("09131670"),Color("ebdbbb61"),u,0)
	key_style.set_corner_radius_all(roundi(3*u))
	for key in [[0, -1.0], [27, 1.0]]:
		var rect := Rect2(key[0]*u,0,23*u,22*u)
		box.draw_style_box(key_style,rect)
		var center := rect.get_center()
		var direction := float(key[1])
		var point := center + Vector2(0, -direction * 4.0) * u
		var tip := center + Vector2(0, direction * 4.0) * u
		var thickness := maxf(1.0, 1.24*u)
		box.draw_line(point, tip, IVORY, thickness, true)
		box.draw_line(tip, center + Vector2(-3, direction)*u, IVORY, thickness, true)
		box.draw_line(tip, center + Vector2(3, direction)*u, IVORY, thickness, true)
	var enter := Rect2(122*u,0,49*u,22*u)
	box.draw_style_box(key_style,enter)
	box.draw_string(font, Vector2(enter.position.x,15.7*u),"Enter", HORIZONTAL_ALIGNMENT_CENTER, enter.size.x,roundi(13*u),IVORY)
	for text in [[58,"Выбор"],[179,"Открыть"]]:
		box.draw_string(font,Vector2(text[0]*u,15.7*u),text[1], HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(13*u),Color("eae2d4d8"))
