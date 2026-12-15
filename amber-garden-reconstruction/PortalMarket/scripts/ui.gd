extends "res://scripts/ui_previous.gd"

var pc_quality_poll: = 0.0
var pc_runtime_low: = false

func live_shop_page() -> bool:
	if page in ["amber","amber_catalogue"] and is_instance_valid(app.amber_activity):return true
	if page == "storm" and is_instance_valid(app.storm_activity): return true
	if page == "sunken" and is_instance_valid(app.sunken_activity): return true
	if page == "alchemy": return true


	if page == "bag":
		for entry in previous:
			if entry[0] in ["pause", "title"]:
				return false
		return true
	return super.live_shop_page()

func _process(dt):
	super._process(dt)
	if not OS.has_feature("web") or not is_instance_valid(app):
		return
	pc_quality_poll -= dt
	if pc_quality_poll > 0.0:
		return
	pc_quality_poll = 0.8
	var low: bool = JavaScriptBridge.eval("Boolean(window.portalPC?.lowDetail())")
	if low:
		app.sun.shadow_enabled = false
		if app.get_viewport().scaling_3d_scale > 0.74:
			app.get_viewport().scaling_3d_scale = 0.74
	elif pc_runtime_low:
		app.apply_settings()
	pc_runtime_low = low

# Presentation only. Retain all original controls, hit areas, bindings and layout.
const INK := "0b2923"
const PAPER := "fff8e9"
const WOVEN := {
	"0b1c27fa": "0a2421fb", "0d1d28fa": "0b2422fc", "162c38f7": "183631fb",
	"223f4c": "265145", "11252f": "0e2823", "17242c": "172824", "263944": "2e4d44",
	"172d37": "153930", "192c37": "263e32", "113244f5": "0f342df9",
	"172b37": "13352e", "18252ed9": "102e29dc", "302a23e3": "352e20ea"
}
const ORIGIN_PLACES := ["Портовая, 7", "Светящийся лес", "Кристальные шахты", "Город часов"]
const JOURNEY_ICONS := ["shop","leaf","rock","clock","","ice","forge","port","storm","garden","orbit","star"]

func style(color, r = 12, pad = 12):
	var box: StyleBoxFlat = super.style(WOVEN.get(color, color), r, pad)
	if pad > 0 and WOVEN.has(color):
		box.border_color = Color("98c4ad42")
		box.shadow_color = Color("02100e45")
		box.set_corner_radius_all(mini(r, 8))
		if color in ["0b1c27fa", "0d1d28fa"]:
			box.border_color = Color("deb974a3")
			box.set_corner_radius_all(15)
			box.shadow_color = Color("020e0c80")
			box.shadow_size = 12
			box.shadow_offset = Vector2(1,5)
	return box

func init(main):
	super.init(main)
	# Keep longer notices within the HUD shell, even on narrow viewports.
	for label: Label in [event, quick, prompt, guide_title]:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for label: Label in [status, goal, quick]:
		label.add_theme_color_override("font_color", Color(PAPER))
	balance.add_theme_color_override("font_color", Color(HudSkin.GOLD))
	guide_button.add_theme_color_override("font_color", Color(HudSkin.MINT))

func button(parent, t, cb, main = false, h = 52):
	var b: Button = super.button(parent, t, cb, main, h)
	var box: StyleBoxFlat = b.get_theme_stylebox("normal")
	box.set_corner_radius_all(8)
	box.border_color = Color("cbffe5c5" if main else "80ae995f")
	b.add_theme_color_override("font_color", Color(INK if main else PAPER))
	b.add_theme_color_override("font_hover_color", Color(INK if main else "fbfff9"))
	b.add_theme_color_override("font_pressed_color", Color(INK if main else HudSkin.MINT))
	b.add_theme_color_override("font_disabled_color", Color("9ab7ae"))
	if parent == list and page in ["title", "pause", "survey"]:
		var glyph := ""
		var tint := HudSkin.GOLD
		if page == "survey":
			for id in [0] + EXP.ALL:
				if (id == 0 and t == "Магазин") or t == g.worlds[id].name:
					glyph = JOURNEY_ICONS[id]
					tint = Color(g.worlds[id].accent).lightened(0.13).to_html(false)
					var note: String = ORIGIN_PLACES[id] if id < ORIGIN_PLACES.size() else g.worlds[id].get("biome", "")
					if s.world == id: note = "Вы здесь"
					if not note.is_empty():
						b.draw.connect(_route_note.bind(b, note, Color(tint)))
					break
		elif main:
			glyph = "play"
			tint = INK
		elif t.begins_with("Настройки"): glyph = "tune"
		elif t.begins_with("Загрузить"): glyph = "open"
		elif t.begins_with("Карта осмотра"):
			glyph = "map"
			tint = HudSkin.MINT
			box.border_color = Color("87d9b795")
			box.bg_color = Color("19453b")
		elif t == "Сохранить вручную": glyph = "save"
		elif t in ["Сохранить и выйти в меню", "Выход"]: glyph = "exit"
		else: glyph = "star"
		if not glyph.is_empty():
			b.icon = HudSkin.icon(glyph, tint)
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 22)
			b.add_theme_constant_override("h_separation", 13)
	return b

func _route_note(b: Button, note: String, tint: Color):
	var font := b.get_theme_font("font")
	var width := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var title_width := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	if b.size.x < width + title_width + 108: return
	b.draw_string(font, Vector2(b.size.x-width-21, b.size.y*0.5+5),note,HORIZONTAL_ALIGNMENT_LEFT,-1,15,tint)

func menu_outline(target: PanelContainer) -> void:
	var w := target.size.x
	var brass := Color("ebc27d")
	var start := w * 0.5
	for point in [start-10, start+10]:
		var end := 21.0 if point < start else w-21
		target.draw_line(Vector2(end,1.0), Vector2(point,1.0), Color("dfb9747f"), 1.25,true)
	var mid := Vector2(start,3.8)
	target.draw_colored_polygon(PackedVector2Array([mid+Vector2(-6,0),mid+Vector2(0,-3),mid+Vector2(6,0),mid+Vector2(0,3)]),brass)

func update_hud():
	super.update_hud()
	if int(s.world) > 0 and Save.survey_mode():
		goal.text = "Осмотр: Пауза / Карта осмотра" if int(s.world) in [2,3] else "Осмотр • Пауза → Карта осмотра"

func toggle_guide() -> void:
	if app.active() and Save.survey_mode() and is_instance_valid(app.recon_activity):
		show_page("recon_guide")
	else:
		super.toggle_guide()

func draw_page():
	if page=="amber" and is_instance_valid(app.amber_activity):
		app.amber_activity.draw_panel(self)
		return
	if page=="amber_catalogue" and is_instance_valid(app.amber_activity) and app.amber_activity.has_method("draw_catalogue"):
		app.amber_activity.draw_catalogue(self)
		return
	if page=="storm" and is_instance_valid(app.storm_activity):
		app.storm_activity.draw_panel(self)
		return
	if page=="storm_field_guide" and is_instance_valid(app.storm_activity) and app.storm_activity.has_method("draw_guide"):
		app.storm_activity.draw_guide(self)
		return
	if page == "sunken" and is_instance_valid(app.sunken_activity):
		app.sunken_activity.draw_panel(self)
		return
	if page == "sunken_journal" and is_instance_valid(app.sunken_activity) and app.sunken_activity.has_method("draw_journal"):
		app.sunken_activity.draw_journal(self)
		return
	if page == "copper" and is_instance_valid(app.copper_activity):
		app.copper_activity.draw_panel(self)
		return
	if page == "recon_guide" and is_instance_valid(app.recon_activity):
		heading("Полевой журнал · " + str(g.worlds[s.world].name))
		info(app.recon_activity.guide())
		return
	super.draw_page()
	if page == "title":
		for n in list.get_children():
			if n is Label and n.text == "PORTAL\nMARKET":
				n.add_theme_color_override("font_color",Color(PAPER))
				n.add_theme_color_override("font_shadow_color",Color("44897799"))
				n.add_theme_constant_override("shadow_offset_y",2)
				n.draw.connect(MenuSkin.draw_seal.bind(n))
			elif n is Label:
				n.add_theme_color_override("font_color",Color(HudSkin.GOLD))
			elif n is PanelContainer and n.get_child_count() and n.get_child(0) is Label:
				var caption: Label = n.get_child(0)
				var skin: StyleBoxFlat = n.get_theme_stylebox("panel")
				if caption.text.begins_with("Режим осмотра"):
					skin.bg_color = Color("164438")
					skin.border_color = Color("76dab58c")
					skin.border_width_left = 3
					caption.add_theme_color_override("font_color", Color("adffdf"))
				else:
					skin.bg_color = Color.TRANSPARENT
					skin.border_color = Color.TRANSPARENT
					skin.shadow_size = 0
					skin.content_margin_left = 0
					caption.add_theme_color_override("font_color", Color("dcece3"))
	elif page == "pause" and g.settings.touch:
		var hint: Node = list.get_child(-1)
		if hint is PanelContainer and hint.get_child_count() and hint.get_child(0) is Label:
			var text: Label = hint.get_child(0)
			if text.text.begins_with("WASD"):
				text.text = "Слева передвигайтесь, справа поворачивайте камеру. Чтобы взаимодействовать с предметом, коснитесь подсказки рядом с ним или нажмите «Действие»."
				text.add_theme_color_override("font_color", Color("d7e9dd"))
	elif page == "survey":
		var head: Node = list.get_child(0)
		if head is VBoxContainer and head.get_child_count() == 2 and head.get_child(1) is Label:
			head.get_child(1).text = "Сейчас: " + str(g.worlds[s.world].name)
