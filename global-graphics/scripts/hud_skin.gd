extends RefCounted

const MINT = "91f3d0"
const GOLD = "ffda96"
const WASH = "d4e5e0"
static var cache: = {}

static func icon(id: String, tint: String = MINT) -> Texture2D:
	var key: = id + tint
	if cache.has(key): return cache[key]
	var path: String = {
		"play": "<path d='M6 4l13 8L6 20z'/>",
		"save": "<path d='M4 20V4h12l4 4v12zM8 4v6h7V4M8 20v-6h8v6'/>",
		"open": "<path d='M3 17V5h7l3 3h7v3M3 19l3-8h16l-3 8z'/>",
		"tune": "<path d='M3 7h3m5 0h10M3 17h10m5 0h3'/><circle cx='8.5' cy='7' r='2.5'/><circle cx='15.5' cy='17' r='2.5'/>",
		"exit": "<path d='M10 4H4v16h6M9 12h12m-5-5 5 5-5 5'/>",
		"map": "<path d='M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3zM9 3v15m6-12v15'/>",
		"leaf": "<path d='M20 3C11 4 3 6 5 15c2 6 10 5 13-1 2-4 2-8 2-11ZM3 21l12-12M10 14v-3'/>",
		"rock": "<path d='M4 14 9 3l9 1 3 11-9 6zM9 3l4 10 5-9M4 14l9-1 8 2m-8-2-1 8'/>",
		"ice": "<path d='M12 2v20M3 7l18 10M3 17 21 7M9 4l3 3 3-3M9 20l3-3 3 3M3 11l4-2-1-4m15 8-4 2 1 4M6 19l1-4-4-2M18 5l-1 4 4 2'/>",
		"forge": "<path d='M4 19l3-6h10l3 6zM7 13l3-7h4l3 7M3 9h3m12 0h3'/>",
		"port": "<path d='M3 18q3-3 6 0t6 0 6 0M5 12h14l-2 4H8zM11 12V3l6 6h-6'/>",
		"storm": "<path d='M14 2 4 14h7l-1 8 10-13h-7z'/>",
		"garden": "<path d='M12 21v-8M12 13C5 13 3 8 3 4c6 0 9 3 9 9Zm0 4c0-6 5-9 9-9 0 6-4 9-9 9Z'/>",
		"orbit": "<circle cx='12' cy='12' r='7'/><ellipse cx='12' cy='12' rx='11' ry='3' transform='rotate(-25 12 12)'/>",
		"star": "<path d='M12 2l2.5 7.5L22 12l-7.5 2.5L12 22l-2.5-7.5L2 12l7.5-2.5z'/>",

		"bag": "<rect x=\"5\" y=\"6.8\" width=\"14\" height=\"14\" rx=\"3\"/><path d=\"M9 7V5a3 3 0 0 1 6 0v2M5.5 13h13M9 16.4h6v4\"/>", 
		"shop": "<path d=\"M4.6 9.5h14.8l-1.6-5H6.1zM5.7 12.7V20h12.6v-7.3M9 20v-6h5.8v6M4.6 9.5v1.4a2.1 2.1 0 0 0 4.2 0 2.1 2.1 0 0 0 4.2 0 2.1 2.1 0 0 0 4.2 0 2.1 2.1 0 0 0 2.2 1.8v-3.2\"/>", 
		"pause": "<rect x=\"7.5\" y=\"6\" width=\"2.5\" height=\"12\" rx=\"1\"/><rect x=\"14\" y=\"6\" width=\"2.5\" height=\"12\" rx=\"1\"/>", 
		"hand": "<path d=\"M8.2 12.2V8a1.5 1.5 0 0 1 3 0v3.8-6a1.5 1.5 0 0 1 3 0v6.2-4a1.45 1.45 0 0 1 2.9 0v4.4-2a1.45 1.45 0 0 1 2.9 0v4.4c0 3.4-2.1 5.2-5.3 5.2h-1.9c-1.6 0-2.8-.6-3.9-2L5.1 14a1.6 1.6 0 0 1 2.2-2.2l2 1.9\"/>", 
		"pin": "<circle cx=\"12\" cy=\"12\" r=\"6\"/><path d=\"M12 3v3m0 12v3M3 12h3m12 0h3\"/><circle cx=\"12\" cy=\"12\" r=\"1\"/>", 
		"coin": "<circle cx=\"12\" cy=\"12\" r=\"8\"/><path d=\"m12 7 3 5-3 5-3-5Z\"/>", 
		"clock": "<circle cx=\"12\" cy=\"12\" r=\"8\"/><path d=\"M12 7.5v5l3 2\"/>"
	}.get(id, "")
	var svg: = "<svg width='48' height='48' viewBox='0 0 24 24' xmlns='http://www.w3.org/2000/svg'><g fill='none' stroke='#" + tint + "' stroke-width='1.85' stroke-linecap='round' stroke-linejoin='round'>" + path + "</g></svg>"
	var image: = Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	var tex: = ImageTexture.create_from_image(image)
	cache[key] = tex
	return tex

static func block(color: String, edge: String, radius: int = 12) -> StyleBoxFlat:
	var skin: = StyleBoxFlat.new()
	# Optical hierarchy: objectives are mint, economy is brass, utilities stay dark.
	var backgrounds := {
		"11212df0": "0c2422f6", "142734ed": "0c302bf8", "142734f4": "0b2926fb",
		"132632df": "26271ff5", "112933ed": "103830f8", "10242fe4": "0a2321f2",
		"10242ff2": "0f322df8"
	}
	var borders := {
		"6a9c9b60": "c0b27d90", "dab48768": "ebbc70bc", "8cc8bb58": "84dfbf9a",
		"8cc8bb80": "9bdebf89", "d3b88a72": "f7cc85bc", "7fc7bb68": "72f4cba5",
		"6ba49e5c": "b9ac7e8d", "80b6aa80": "7ff9cdad"
	}
	skin.bg_color = Color(backgrounds.get(color, color))
	skin.border_color = Color(borders.get(edge, edge))
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(8 if radius == 12 else radius)
	if color in ["142734ed", "142734f4", "112933ed"]:
		skin.border_width_left = 3
	elif edge == "dab48768":
		skin.border_width_right = 3
	skin.set_expand_margin_all(0)
	skin.content_margin_left = 12
	skin.content_margin_right = 12
	skin.content_margin_top = 5
	skin.content_margin_bottom = 5
	skin.shadow_color = Color("020e0c65")
	skin.shadow_size = 5
	skin.shadow_offset = Vector2(0, 2)
	return skin

static func button_skin(button: Button, id: String, tint: String, primary: = false) -> void :
	button.icon = icon(id, "0d3028" if primary else tint)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 21)
	button.add_theme_constant_override("h_separation", 9)
	button.add_theme_font_size_override("font_size", 17)
	button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var normal = block("88edcbfa" if primary else "0e2421f5", "c0fff0a8" if primary else tint + "70", 12)
	var hover = block("c0ffe8fa" if primary else "234d43ff", tint + "99", 12)
	var pushed = block("78c5b5fa" if primary else "142e28ff", tint + "99", 12)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pushed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for role in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(role, Color("0a3027" if primary else "fff9ec"))

static func glyph(parent: Control, id: String, tint: String, size: float = 22.0) -> TextureRect:
	var rect: = TextureRect.new()
	parent.add_child(rect)
	rect.texture = icon(id, tint)
	rect.custom_minimum_size = Vector2.ONE * size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

static func gyro(panel: PanelContainer, grip: bool) -> void :
	var style = block("88edcbbb" if grip else "0a272579", "c4ffeceb" if grip else "b4e9e15a", 42 if grip else 88)
	style.shadow_size = 1 if grip else 5
	style.set_border_width_all(2 if grip else 1)
	panel.add_theme_stylebox_override("panel", style)
