extends "res://scripts/portal_goods_mesh.gd"


const WORLDS: = {"l11": 1, "k11": 2, "h11": 3, "x5_3": 5, "x6_3": 6, "x7_3": 7, "x8_3": 8, "x9_3": 9, "x10_3": 10, "x11_3": 11}
const BRASS: = "c89c58"
const GOLD: = "f3cf86"
const DARK: = "293946"
const SILVER: = "a9bcc8"
const SAGE: = "72b585"
const JADE: = "31a779"
const ICE: = "58b3dc"
const WHITE_ICE: = "d3f6ff"
const COPPER: = "ac6139"
const EMBER: = "ff9455"
const SEA: = "39867d"
const VIOLET: = "9d89db"
const SPARK: = "c4c7ff"
const AMBER: = "c58339"
const HONEY: = "ffac44"

static func world_for(key: String) -> int:
	return WORLDS.get(key, 0)

func node_name() -> String:
	return "WorldRelic"

func finish_for(c: Color) -> Vector4:
	if c.v > 0.81 and (c.b > 0.84 or (c.r > 0.93 and c.g < 0.76) or (active_sku == 1 and c.g > 0.89 and c.r < 0.7)):
		return FINISH.LUMEN
	if c.r > c.g * 1.1 and c.g > c.b * 1.25:
		return FINISH.BRASS if active_sku != 9 or c.g < 0.45 else FINISH.CRYSTAL
	if active_sku == 1 and c.r > c.b * 1.45 and c.g < c.r * 0.86:
		return FINISH.WOOD
	if c.s > 0.28 and (c.b > c.r * 1.12 or c.g > c.r * 1.2):
		return FINISH.CRYSTAL
	return FINISH.STEEL if c.v > 0.36 else FINISH.STONE

func design(w: int) -> void :
	match w:
		1: forest_heart()
		2: titan_core()
		3: paradox()
		5: frost_prism()
		6: heat_flywheel()
		7: tide_gauge()
		8: spark_core()
		9: fossil_bloom()
		10: station_gyro()
		11: observatory_key()


func hoop(p: Vector3, rx: float, ry: float, wire: float, paint: String, rot: = Vector3.ZERO, from: = 0.0, span: = TAU) -> void :
	var basis: = Basis.from_euler(rot)
	var n: = 22 if enhanced else 10
	var path: Array = []
	for i in range(n + 1):
		var th: = from + span * i / n
		path.append(p + basis * Vector3(cos(th) * rx, sin(th) * ry, 0))
	cord(path, wire, paint, 1.0, 5 if enhanced else 4)

func spoke(a: Vector3, b: Vector3, th: float, depth: float, paint: String) -> void :
	var u: = b - a
	block((a + b) * 0.5, Vector3(u.length() + 0.28, th, depth), paint, Vector3(0, - atan2(u.z, Vector2(u.x, u.y).length()), atan2(u.y, u.x)))

func foot(rx: float, rz: float, tint: String, line: String) -> void :
	lathe(Vector3.ZERO, [[0, rx * 0.83, rz * 0.83, tint], [0.82, rx, rz, line], [1.5, rx, rz, tint], [2.5, rx * 0.76, rz * 0.76, line], [3.1, rx * 0.67, rz * 0.67, tint]], 10, 0.16)

func forest_heart() -> void :
	foot(6.7, 5.6, "4a3830", "91684d")
	crystal(Vector3(-2, 4, 0), Vector3(3.75, 18.3, 0.7), 5.5, JADE, "a9ffce")
	crystal(Vector3(2, 7, - 0.7), Vector3(-3.3, 9, - 0.9), 3.7, "3c8265", SAGE)
	for s in [-1, 1]:
		var f: = float(s)
		cord([Vector3(f * 2, 2.1, 3.8), Vector3(f * 8, 6.8, 4.4), Vector3(f * 10.4, 14, 2), Vector3(f * 8.15, 20.7, -1.7), Vector3(f * 3.0, 24, 1.4)], 1.9, "876449", 0.35, 6)
		cord([Vector3(f * 3.6, 4.7, - 0.8), Vector3(f * 7, 11, -4.5), Vector3(f * 5, 18.4, -5.7), Vector3(f * 0.4, 24, -1.7)], 1.25, "544535", 0.37)
		if enhanced:
			cord([Vector3(f * 3.5, 4.4, 5.2), Vector3(f * 7.7, 8.3, 5.65), Vector3(f * 9.15, 14.4, 3.25), Vector3(f * 7, 20.1, - 0.38)], 0.27, SAGE, 0.6, 4)
			for j in 3:
				var p: = Vector3(f * (8.4 - j * 0.33), 10.4 + j * 4.5, 3.9 - j * 1.18)
				leaf(p, p + Vector3(f * (2.5 - j * 0.13), 1.85 + 1.05 * j, 0.47), 1.28 - j * 0.2, ["45946b", "70b779", "9bd686"][j], 0.72)
				var q: = Vector3(f * (3.25 + j * 0.7), 8.4 + j * 4, 4.2 - j * 0.11)
				diamond(q, 0.46, 0.91, "acffd0")

func titan_core() -> void :
	foot(7.5, 5.3, "3e3940", COPPER)
	pebble(Vector3(0, 12, -2.5), Vector3(9.3, 9.3, 5.8), "414251", 9)
	var center: = Vector3(0, 12.2, 2.0)
	crystal(center + Vector3(0, -6, 0), Vector3(0, 12.5, 0.4), 4.4, "b7452e", "ff9d59")
	for i in 6:
		var t: = TAU * i / 6.0 + 0.1
		var d: = Vector3(cos(t), sin(t), 0)
		var p: = center + d * 8.05
		block(p, Vector3(4.9, 6.15, 5.3), ["4e4753", "57515a", "77615b"][i % 3], Vector3(0, 0.15, t))
		if enhanced:
			spoke(p - d * 1.8 + Vector3.BACK * 2.7, p + d * 0.9 + Vector3.BACK * 2.8, 0.65, 0.58, COPPER)
			diamond(p + d * 0.84 + Vector3.BACK * 3.15, 0.42, 0.8, EMBER)
	if enhanced: hoop(center + Vector3.BACK * 2.2, 5.65, 5.65, 0.29, GOLD, Vector3.ZERO, 0.21, TAU - 0.4)

func paradox() -> void :
	foot(6.0, 4.3, "443847", BRASS)
	var points: = [
		[Vector3(-10, 6, 1), Vector3(1, 25, 4.5), Vector3(10, 6, -3)], 
		[Vector3(-10, 20, -3.15), Vector3(1, 2.8, 3), Vector3(10, 20, 3.2)]
	]
	for j in 2:
		var corners: Array = points[j]
		for i in 3:
			var a: Vector3 = corners[i]
			var b: Vector3 = corners[(i + 1) % 3]
			if i == j:
				spoke(a, a.lerp(b, 0.4), 1.75, 1.96, BRASS if j == 0 else SILVER)
				spoke(a.lerp(b, 0.54), b, 1.75, 1.96, BRASS if j == 0 else SILVER)
			else: spoke(a, b, 1.75, 1.96, BRASS if j == 0 else SILVER)
			if enhanced:
				spoke(a.lerp(b, 0.1) + Vector3.BACK * 1.32, a.lerp(b, 0.37) + Vector3.BACK * 1.32, 0.37, 0.31, GOLD if j == 0 else VIOLET)
				diamond(a + Vector3.BACK * 1.45, 0.75, 1.05, GOLD if j == 0 else SPARK)
	crystal(Vector3(-3, 6.9, -1.6), Vector3(5.7, 12.9, 4.5), 3.2, "5e4d99", SPARK)
	crystal(Vector3(2.4, 8, -2.7), Vector3(-5, 9, 5.5), 2.2, VIOLET, "e1bdff")

func frost_prism() -> void :
	foot(6.6, 5.35, "33485b", SILVER)
	crystal(Vector3(-1.6, 3, 0), Vector3(1.7, 22.0, 0.62), 4.6, ICE, WHITE_ICE)
	crystal(Vector3(2.3, 4.4, -1.0), Vector3(6, 12.65, -2.6), 2.1, "357ca8", "86d9f5")
	crystal(Vector3(-3.6, 3.2, 0.3), Vector3(-3.6, 9.2, 1.6), 2.3, "729db9", "c4ebfc")
	var p: = Vector3( - 0.25, 12.4, 4.9)
	for i in 6:
		var th: = TAU * i / 6.0
		var dir: = Vector3(cos(th), sin(th), 0)
		var wing: = Vector3( - dir.y, dir.x, 0)
		spoke(p + dir * 0.6, p + dir * 6.2, 0.47, 0.44, SILVER)
		if enhanced:
			for s in [-1, 1]:
				spoke(p + dir * 4.7, p + dir * 3.2 + wing * float(s) * 2.1, 0.35, 0.34, WHITE_ICE)
			diamond(p + dir * 6.25, 0.4, 0.79, WHITE_ICE)
	diamond(p + Vector3.BACK * 0.52, 1.35, 1.55, WHITE_ICE)

func heat_flywheel() -> void :
	foot(8.7, 5.6, "423138", COPPER)
	var p: = Vector3(0, 12.15, 0)
	hoop(p, 8.2, 8.2, 1.63, COPPER)
	hoop(p + Vector3.BACK * 1.49, 7.68, 7.68, 0.56, BRASS)
	for i in 8:
		var th: = TAU * i / 8.0 + 0.23
		var d: = Vector3(cos(th), sin(th), 0)
		var side: = Vector3( - d.y, d.x, 0)
		spoke(p + d * 2.1 - side * 0.8, p + d * 7.3 + side * 0.5, 1.83, 1.4, "9a6745")
		if enhanced:
			block(p + d * 8.8, Vector3(3.1, 2.35, 4.6), "66443c", Vector3(0, 0, th))
			block(p + d * 7.7 + Vector3.BACK * 1.82, Vector3(1.5, 0.53, 0.42), GOLD, Vector3(0, 0, th))
	pebble(p + Vector3.BACK * 2.3, Vector3(3.05, 3.05, 1.8), EMBER, 9)
	if enhanced: hoop(p + Vector3.BACK * 3.0, 3.32, 3.32, 0.43, GOLD)

func tide_gauge() -> void :
	foot(6.95, 5.0, "335051", SEA)
	var p: = Vector3(0, 14.1, 0.1)
	block(Vector3(0, 8.2, 0), Vector3(4.3, 13.4, 3.67), SEA)
	pebble(p, Vector3(7.9, 7.9, 3.5), SEA, 14)
	hoop(p + Vector3.BACK * 2.75, 7.6, 7.6, 1.24, BRASS)
	pebble(p + Vector3.BACK * 2.95, Vector3(6.48, 6.38, 1.4), "325c64", 12)
	hoop(p + Vector3.BACK * 4.26, 5.47, 5.39, 0.38, "7dc4ae", Vector3.ZERO, 0.26, PI * 1.61)
	for i in (15 if enhanced else 7):
		var th: = 0.25 + TAU * i / (15.0 if enhanced else 7.0)
		var d: = Vector3(cos(th), sin(th), 0)
		spoke(p + Vector3.BACK * 4.28 + d * (4.45 if i % 3 == 0 else 4.93), p + Vector3.BACK * 4.28 + d * 5.38, 0.36, 0.25, "c8d8ae")
	spoke(p + Vector3(-1, -1, 4.45), p + Vector3(3.73, 3.9, 4.52), 0.72, 0.38, GOLD)
	diamond(p + Vector3.BACK * 4.97, 1.1, 1.13, BRASS)
	if enhanced:
		hoop(p + Vector3.BACK * 3.1, 8.03, 8.03, 0.32, SEA)
		for s in [-1, 1]:
			cord([Vector3(s * 2.9, 3.2, 2.6), Vector3(s * 6.6, 3.7, 2), Vector3(s * 9.3, 7, - 0.7)], 0.83, "589487", 0.65, 5)

func spark_core() -> void :
	# Vault artifact: a double-suspended manmade cage around a fractured
	# iridescent core. Its warm tines read clearly even in a dim cabinet.
	foot(7.9,5.45,"303e49","b88d5e")
	var centre:=Vector3(.28,11.6,.18)
	for i:int in 4:
		var az:float=TAU*i/4.+.39
		var d:=Vector3(cos(az),0,sin(az))
		var e:=Vector3(-d.z,0,d.x)
		spoke(d*6.45+Vector3.UP*2.8,d*8.15+Vector3.UP*9.85,1.43,1.83,"54636a")
		spoke(d*8.15+Vector3.UP*9.85,d*5.75+Vector3.UP*19.68,1.32,1.81,"a18d67")
		block_bevel(d*5.87+Vector3.UP*19.64,Vector3(3.36,1.15,3.36),"b7a577",Vector3.ZERO)
		for j:int in (4 if enhanced else 2):
			block_bevel(d*(7.95-.23*j)+Vector3.UP*(10.78+j*1.27),Vector3(2.08,.38,2.08),"d5d9c6",Vector3(0,az,0))
		if enhanced:
			var origin:=d*5.65+Vector3.UP*19.13
			var end:=centre+d*1.64+Vector3.UP*3.03
			cord([origin,origin.lerp(end,.39)+e*.63,origin.lerp(end,.69)-e*.79,end],.28,"a7dcf2",.66,5)
	hoop(centre,7.15,6.12,.53,"b4a078",Vector3(.41,.34,.86))
	hoop(centre,6.61,6.11,.36,"829d9f",Vector3(.13,1.26,-.44))
	crystal(Vector3(-.6,4.75,.12),Vector3(1.05,15.11,-.39),3.39,"3e6677","b2e4df")
	pebble(centre,Vector3(3.39,3.65,3.02),"87b6bd",11)
	for j:int in (7 if enhanced else 4):
		var p:=centre+Vector3(2.49*sin(j*1.85),-.6+j*.61,3.02+cos(j*2.2)*.75)
		diamond(p,.46,.69,"e9ca92" if j%3==0 else "b8e4ee")

func fossil_bloom() -> void :
	# Arched fossil bloom set inside an asymmetric striated slate specimen.
	foot(8.77,5.59,"453f30","a98a52")
	var body:=Vector3(-.15,12.6,-1.5)
	pebble(body,Vector3(8.98,10.1,4.35),"735343",14 if enhanced else 10)
	pebble(body+Vector3(.36,-.30,2.63),Vector3(7.7,8.43,2.01),"b78452",16 if enhanced else 10)
	cord([Vector3(-2.70,5.86,2.95),Vector3(-2.05,8.74,3.38),Vector3(-.74,10.90,3.85),Vector3(.23,14.18,4.28)],.46,"7a6a4e",.75,5)
	var heart:=Vector3(.15,14.16,4.19)
	for i:int in 8:
		var th:=i*TAU/8+.17
		var d:=Vector3(cos(th),sin(th),0)
		var spread:=Vector3(-d.y,d.x,.0)
		var tip:=heart+d*(3.92+.83*sin(i*2.71))+spread*.72+Vector3(0,0,.61)
		leaf(heart+d*.57,tip,1.24+.17*cos(th*2.),["ca823c","e9b05d","de9b45"][i%3],.73,"e2bb79" if enhanced else "")
		if enhanced:
			cord([heart+d*.8,heart.lerp(tip,.60)+spread*.19,tip-spread*.13],.13,"b17639",.62,4)
	pebble(heart+Vector3(.06,.03,.69),Vector3(1.72,1.61,.64),"f1c477",11)
	for j:int in (8 if enhanced else 4):
		var angle:=j*TAU/(8.0 if enhanced else 4.0)
		pebble(heart+Vector3(cos(angle)*1.01,sin(angle)*.99,1.21),Vector3(.16,.18,.13),"866434",6)
	if enhanced:hoop(body+Vector3(0,0,3.17),7.50,8.61,.24,"e5c688",Vector3(-.09,.07,.17),-1.11,2.72)

func station_gyro() -> void :
	foot(8.9, 6.4, "425364", SILVER)
	var p: = Vector3(0, 14.0, 0)
	for s in [-1, 1]:
		spoke(Vector3(s * 7.7, 3, 0), Vector3(s * 9.8, 14, 0), 2.85, 3.8, "506573")
		block(Vector3(s * 9.33, 14, 0), Vector3(3.9, 3.08, 4.46), BRASS)
	hoop(p, 8.35, 8.15, 1.22, "a9bcc8", Vector3(0.11, 0, 0))
	hoop(p, 6.45, 7.14, 0.86, "598c95", Vector3(0.8, 0.65, - 0.18))
	pebble(p, Vector3(3.92, 4.01, 3.92), "dfd6b1", 11)
	hoop(p, 4.15, 4.15, 0.5, "339e9d", Vector3(PI * 0.48, 0.18, - 0.34))
	if enhanced:
		for i in 10:
			var th: = TAU * i / 10.0
			var d: = Vector3(cos(th), sin(th), 0)
			block(p + d * 8.3 + Vector3.BACK, Vector3(0.55, 1.2, 0.61), GOLD if i % 5 == 0 else "4a6672", Vector3(0, 0, th))
		hoop(p + Vector3.BACK * 2.6, 2.87, 2.87, 0.28, GOLD, Vector3(0.3, - 0.25, 0), 0.37, PI * 1.64)

func observatory_key() -> void :
	foot(5.45, 3.95, "322f49", BRASS)
	var shaft: = Vector3(0, 10.1, 0.1)
	block(shaft, Vector3(2.43, 13.0, 2.15), BRASS, Vector3(0, 0.1, - 0.15))
	block(Vector3(2.02, 6.0, 0.1), Vector3(3.8, 2.24, 2.07), BRASS)
	block(Vector3(3.38, 8.51, 0.1), Vector3(4.65, 1.7, 2.07), GOLD)
	var p: = Vector3(1.05, 19.5, 0.02)
	hoop(p, 6.03, 6.3, 1.01, BRASS, Vector3(0.03, 0, 0))
	hoop(p, 5.05, 5.51, 0.54, VIOLET, Vector3(0.6, 0.63, 0.24))
	crystal(p - Vector3.UP * 3.75, Vector3(0.68, 7.75, 0.4), 2.7, "5d64ad", "d7ceff")
	if enhanced:
		hoop(p + Vector3.BACK * 0.82, 7.54, 7.71, 0.32, SILVER, Vector3(0, - 0.25, 0.1), - 0.27, PI * 0.7)
		hoop(p + Vector3.BACK * 0.82, 7.54, 7.71, 0.32, SILVER, Vector3(0, - 0.25, 0.1), PI - 0.27, PI * 0.7)
		for i in 4:
			var t: = i * TAU / 4
			diamond(p + Vector3(cos(t) * 6.19, sin(t) * 6.3, 1.1), 0.69, 1.15, GOLD)
		spoke(shaft - Vector3(1.1, 5.4, -1.12), shaft + Vector3(0.63, 5.0, 1.12), 0.3, 0.22, "835b4d")
