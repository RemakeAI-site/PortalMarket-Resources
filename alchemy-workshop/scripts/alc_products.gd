extends RefCounted

## Core pack: a saved shelf and the field guide must work BEFORE visiting Lumoria.
## Never preload the laboratory, a scene, or an asset here. Indices persist in saves.
const GRADES := ["Мутное", "Обычное", "Чистое", "Отборное", "Безупречное"]
const QUALITY_RATES := [0.56, 0.82, 1.0, 1.18, 1.42]

## Secondary finds. The same records supply the field labels and sale inventory.
const EXTRA := {
	"li0": {"name":"Росинка ветра", "description":"Висит над листом, даже когда тот шелохнётся.",
		"rarity":1, "price":43, "color":"#9cecef", "shape":"flask"},
	"li1": {"name":"Шёпот коры", "description":"Внутри завитка шуршат ещё не выросшие листья.",
		"rarity":1, "price":51, "color":"#e0af72", "shape":"plant"},
	"li2": {"name":"Зеркальный папоротник", "description":"Каждый лист отражает соседнюю поляну.",
		"rarity":2, "price":73, "color":"#56deb0", "shape":"plant"},
	"li3": {"name":"Звёздная нить", "description":"Ночью тянется от ветки к ближайшей звезде.",
		"rarity":2, "price":85, "color":"#af9aff", "shape":"coil"},
	"li4": {"name":"Нектар колокольцев", "description":"Каждая капля звенит на своей ноте.",
		"rarity":3, "price":119, "color":"#ff9e7b", "shape":"flower"},
	"li5": {"name":"Эхо водопада", "description":"Ночью гул воды застывает в голубых бусинах.",
		"rarity":3, "price":131, "color":"#64bcff", "shape":"orb"},
	"li6": {"name":"Тень мотылька", "description":"По ночам покидает крылья и прячется в траве.",
		"rarity":4, "price":191, "color":"#cb80ee", "shape":"flower"},
	"li7": {"name":"Искра равноденствия", "description":"Половину грани греет день, другую остужает ночь.",
		"rarity":5, "price":271, "color":"#ffd66d", "shape":"crystal"}
}

## The base price is the grade-3 retail price of a single bottle.
## Form: 0 round flask, 1 pear flask, 2 tall vial, 3 faceted vial, 4 ampoule.
const PRODUCTS := [
	# I · Колбы для первых проб из ближней рощи
	{"name":"Светлячок", "description":"Золотой огонёк перепрыгивает с пробки на ладонь.",
		"rarity":1, "price":149, "color":"#ffd871", "form":0},
	{"name":"Летучая спора", "description":"Капля взлетает и держит над собой целый лист.",
		"rarity":1, "price":155, "color":"#84e7fc", "form":1},
	{"name":"Лесная колыбель", "description":"Сухая ветка выпускает крохотную колыбель из почек.",
		"rarity":1, "price":159, "color":"#85e785", "form":0},
	{"name":"След невидимки", "description":"Прячет следы в траве до первого луча.",
		"rarity":1, "price":151, "color":"#ae95fc", "form":1},
	{"name":"Золотая осень", "description":"Зелёные листья становятся медными и звенят на ветру.",
		"rarity":2, "price":289, "color":"#f8a03c", "form":0},
	# II · Свет в отражении
	{"name":"Утренняя тропа", "description":"На тёмном мху вспыхивают следы тех, кто прошёл на заре.",
		"rarity":2, "price":245, "color":"#aeef69", "form":2},
	{"name":"Близнецы росы", "description":"Над зеркалом одна капля расходится на две одинаковые.",
		"rarity":2, "price":271, "color":"#72efcc", "form":3},
	{"name":"Забытый силуэт", "description":"Отражение растворяется, оставляя в зеркале одну улыбку.",
		"rarity":2, "price":265, "color":"#cb89ec", "form":2},
	{"name":"Моховой сад", "description":"Внутри стекла за ночь вырастает сад размером с монету.",
		"rarity":2, "price":369, "color":"#38db91", "form":1},
	{"name":"Крылатка клёна", "description":"Кленовые семена взлетают обратно на ветку.",
		"rarity":3, "price":339, "color":"#ffb498", "form":3},
	# III · Вода и голоса
	{"name":"Жидкий закат", "description":"В прозрачной капле полдень сменяется алым закатом.",
		"rarity":3, "price":389, "color":"#ff7657", "form":4},
	{"name":"Шагающий лес", "description":"Молодой росток встаёт на корешки и ищет свет.",
		"rarity":3, "price":511, "color":"#a2dc47", "form":0},
	{"name":"Двойное эхо", "description":"Короткий свист возвращается сразу с двух берегов.",
		"rarity":3, "price":455, "color":"#45cbfa", "form":4},
	{"name":"Солнце под водой", "description":"Зажигает на дне лужи маленькое полуденное солнце.",
		"rarity":3, "price":459, "color":"#ffbf35", "form":2},
	{"name":"Тихая заводь", "description":"Стирает с воды рябь вместе с отражением луны.",
		"rarity":3, "price":555, "color":"#779cfb", "form":3},
	# IV · Ночная роща
	{"name":"Крылья зари", "description":"Лепестки плывут вверх стаей розовых птиц.",
		"rarity":4, "price":609, "color":"#ff8baf", "form":3},
	{"name":"Маска мотылька", "description":"Узор крыльев принимает черты последнего встречного.",
		"rarity":4, "price":635, "color":"#d070dc", "form":4},
	{"name":"Двойная крона", "description":"Над деревом раскрывается вторая крона из мерцающих листьев.",
		"rarity":4, "price":585, "color":"#967bfa", "form":2},
	{"name":"Лунное затмение", "description":"На миг прячет луну в тени мотылька.",
		"rarity":4, "price":669, "color":"#775cd7", "form":1},
	{"name":"Хоровод светляков", "description":"Бирюзовые огоньки кружат над травой в такт водопаду.",
		"rarity":4, "price":699, "color":"#29edc6", "form":4},
	# V · Древний лес
	{"name":"Первое дерево", "description":"На пустой скале прорастает саженец первого леса.",
		"rarity":5, "price":815, "color":"#4feb72", "form":0},
	{"name":"Парящая поляна", "description":"Кусочек земли отрывается от тропы вместе с цветами.",
		"rarity":5, "price":855, "color":"#76f8eb", "form":4},
	{"name":"Живая тень", "description":"Тень от ветки превращается в силуэт лесного зверя.",
		"rarity":5, "price":1019, "color":"#fb6fce", "form":3},
	{"name":"Вторая весна", "description":"Рядом с цветущим деревом раскрывается его весенний двойник.",
		"rarity":5, "price":835, "color":"#f997c2", "form":2},
	{"name":"Сердце Люмории", "description":"Каждый удар сердца леса зажигает на стекле новое созвездие.",
		"rarity":5, "price":979, "color":"#ffe792", "form":4}
]

static func sku(id: int, quality: int) -> String:
	if id < 0 or id >= PRODUCTS.size() or quality < 1 or quality > GRADES.size(): return ""
	return "al%02dq%d" % [id, quality]

static func price(id: int, quality: int) -> int:
	if id < 0 or id >= PRODUCTS.size(): return 0
	return maxi(1, roundi(float(PRODUCTS[id].price) * QUALITY_RATES[clampi(quality, 1, GRADES.size()) - 1]))
