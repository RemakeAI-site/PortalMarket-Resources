extends RefCounted
## Living Genesis is a puzzle of coloured lenses, resonance and light, not a
## simulation. Indices are the 12 fittings on the existing amg_botany atlas.
const NAMES:=["Заря","Копал","Лунник","Искра","Смолка","Мирра",
	"Солнечный лотос","Янтарная орхидея","Изумрудная спираль","Лунная лилия","Медовый колокольчик","Кристальный папоротник"]
const TINT:=["f58b68","efb957","b5c3f6","ec7886","9fce80","dfa6df","ffd45f","ffad64","75d79f","aecbf8","ffbf67","a9eee0"]
const FORM:=["Коралловый веер","Медовая чаша","Бледная звезда","Розовая кисть","Зелёный подвес","Лиловый цветок",
	"Золотая звезда","Двойной венец","Винтовой лист","Синяя лира","Звонкая чаша","Хрустальное перо"]
const SIGNS:=["Луна","Солнце"]
const LENS:=["Лунная линза","Солнечная линза"]
const LIGHT:=[1,1,0,1,1,0,1,1,0,0,1,0]
const KNOT:=[false,false,true,false,false,true,false,true,false,true,false,true]
const TOOL:=[false,false,false,false,false,false,false,false,false,false,false,true]
const RATE:=[1.,1.22,1.14,.86,1.04,1.27,1.11,1.24,1.14,1.42,.97,1.51]
const RESIN:=[-1,0,-1,-1,0,-1,-1,1,-1,-1,-1,1]
const SKU:=["x9_4","x9_5","x9_4","x9_4","x9_5","x9_5","x9_6","x9_6","x9_7","x9_7","x9_6","x9_7"]
const WILD:=[0,1,2,3,4,5,8,11]
const PLACES:=["I","II","III","Купол"]
const STAGE:=["Семя","Росток","Бутон","Цветение","Урожай"]
const PARENTS:={6:[0,1],7:[1,4],8:[2,3],9:[2,5],10:[0,5],11:[6,7]}
const TALE:=[
	"Первый луч проступает на складках веера.",
	"Хранит каплю тёплой смолы в золотой чаше.",
	"Светится под лунной линзой. На бутоне живёт узелок тени.",
	"Быстрый цветок. Огненные пряди собираются в венчик.",
	"Гроздь наливается смолой. На выбор плод или смола.",
	"Раскрывает крылья только под лунным знаком.",
	"От Зари — веер лучей, от Копала — сияющая чаша.",
	"Две медовые формы дают редкую звёздную смолу.",
	"Луч Искры обвивается вокруг лунного листа.",
	"Два цветка Луны ткут длинную мерцающую ленту.",
	"Золотой свет Зари заперт в перевёрнутой чаше Мирры.",
	"Осколки двух корон складываются под двойной призмой."
]
const RESIN_NAMES:=["Медовая смола","Звёздная смола"]
const DIES:=["Лепесток","Грань"]
const CAPS:=["x9_8","x9_9"]
const PRODUCTS:=["x9_4","x9_5","x9_6","x9_7","x9_8","x9_9"]
const LIMIT:=10
const LINK_TIME:=1.75
const CAST_TIME:=1.95
const TAP_TIME:=3.4

static func child(a:int,b:int)->int:
	if a==b:return -1
	for k:int in PARENTS:
		if a in PARENTS[k] and b in PARENTS[k]:return k
	return -1

static func matches(k:int)->Array:
	var result:=[]
	for pair:Array in PARENTS.values():
		if k in pair:result.append(pair[1] if pair[0]==k else pair[0])
	return result

static func partners(k:int)->String:
	var out:=PackedStringArray()
	for j:int in matches(k):out.append(NAMES[j])
	return " или ".join(out) if not out.is_empty() else "конечная форма"

static func pair_label(k:int)->String:
	return str(NAMES[PARENTS[k][0]])+" × "+str(NAMES[PARENTS[k][1]]) if PARENTS.has(k) else ""

static func rarity(k:int)->int:
	return [0,0,1,0,1,1,2,3,3,3,2,4][k]

static func source(k:int)->String:
	if k in [8,11]:return "За шлюзом в северо-восточной роще"
	if k>=6:return "Стол пары в Листовой станции"
	return "Справа от врат, под большим цветком" if k<4 else "Слева от врат, на пути к куполу"

static func duration(k:int,stage:int)->float:
	return float([.98,1.17,1.70,1.25][stage])*float(RATE[k])

static func detail(k:int)->String:
	var speed:float=RATE[k]
	var rate:="быстро" if speed<=1. else ("плавно" if speed<1.27 else "неспешно")
	return "%s · %s · %s"%[FORM[k],SIGNS[LIGHT[k]],rate]
