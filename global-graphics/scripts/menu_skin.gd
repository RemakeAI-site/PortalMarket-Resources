extends RefCounted

const GROUPS = {
	"survey": "ЭКСПЕДИЦИИ", "pause": "СЕАНС", "load": "СЕАНС", "new": "СЕАНС", "options": "НАСТРОЙКИ", "credits": "СПРАВКА", 
	"bag": "СНАРЯЖЕНИЕ", "item": "СНАРЯЖЕНИЕ", "tools": "СНАРЯЖЕНИЕ", 
	"manage": "УПРАВЛЕНИЕ", "depot": "ТОРГОВЛЯ", "supply": "ТОРГОВЛЯ", "rack": "ТОРГОВЛЯ", "price": "ТОРГОВЛЯ", "orders": "ТОРГОВЛЯ", "stats": "ТОРГОВЛЯ", "ads": "ТОРГОВЛЯ", 
	"build": "ПЛАНИРОВКА", "expand": "ПЛАНИРОВКА", "gate": "ЭКСПЕДИЦИИ", "portals": "ЭКСПЕДИЦИИ", "book": "ЭКСПЕДИЦИИ", "quest": "ЭКСПЕДИЦИИ", "note": "АРХИВ", 
	"meet": "ЗНАКОМСТВО", "staff": "КОМАНДА", "team": "КОМАНДА", "lab": "ПРОИЗВОДСТВО", "craft": "ПРОИЗВОДСТВО", "garden": "ПРОИЗВОДСТВО", "museum": "КОЛЛЕКЦИЯ", "cookbook": "ПРОИЗВОДСТВО"
}

static func accent(page: String) -> Color:
	var section: String = GROUPS.get(page, "УПРАВЛЕНИЕ")
	match section:
		"ТОРГОВЛЯ", "ПЛАНИРОВКА": return Color("e6c18a")
		"ЭКСПЕДИЦИИ", "АРХИВ": return Color("a6e9de")
		"ЗНАКОМСТВО", "КОМАНДА": return Color("94d9ff")
		"ПРОИЗВОДСТВО", "КОЛЛЕКЦИЯ": return Color("88dbc8")
		_: return Color("82ebc8")

static func vignette(is_title: bool) -> GradientTexture2D:
	var ramp: = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.37, 1.0])
	ramp.colors = PackedColorArray([Color("071f1d21"), Color("06191845"), Color("051615cd")]) if is_title else PackedColorArray([Color("061a19c9"), Color("0b211f97"), Color("071514df")])
	var texture: = GradientTexture2D.new()
	texture.gradient = ramp
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.68, 0.40) if is_title else Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	return texture

# Original shop window mark, drawn only when the title is redrawn.
static func draw_seal(label: Label) -> void:
	if label.size.x < 343: return
	var gold := Color("efc884")
	var mint := Color("91f3d0")
	var shade := Color("36645a")
	var center := Vector2(label.size.x - 72, floorf(label.size.y * 0.5) - 6)
	var end := center.y + 48
	for radius in [43, 36, 31]:
		var pen := gold if radius == 36 else shade
		var thick := 2.0 if radius == 36 else 1.25
		label.draw_arc(center, radius, PI, TAU, 48, pen, thick, true)
		for side in [-1, 1]:
			var start := center + Vector2(radius * side, 0)
			label.draw_line(start, Vector2(start.x, end), pen, thick, true)
	for x in [-1,1]:
		label.draw_line(center + Vector2(x*19,-18),center + Vector2(x*13,-12),shade,1.5,true)
		label.draw_line(center + Vector2(x*27,1),center + Vector2(x*17,1),shade,1.5,true)
		label.draw_line(center + Vector2(x*51,2),center + Vector2(x*51,27),gold,1.0,true)
	var star := PackedVector2Array()
	for i in 8:
		star.append(center + Vector2.from_angle(PI*i/4) * ([12,4,19,4][i%4]) + Vector2(0,1))
	label.draw_colored_polygon(star,mint)
	for i in 4:
		var half := 6.0 + 5.2 * i
		var y := center.y + 25 + i * 6
		label.draw_line(Vector2(center.x-half,y),Vector2(center.x+half,y),gold,1.8,true)
	label.draw_line(Vector2(center.x-48,end),Vector2(center.x+48,end),gold,2.1,true)
