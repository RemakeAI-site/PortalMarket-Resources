extends "res://scripts/world_relics.gd"


func node_name() -> String:
	return "FrontierFind"

func finish_for(c: Color) -> Vector4:
	if c.v > 0.87 and c.s > 0.23 and (c.b > 0.87 or c.g > 0.82):
		return FINISH.LUMEN
	if c.s > 0.26 and c.r > c.g * 1.17:
		return FINISH.BRASS
	if c.s > 0.22 and (c.b > c.r * 1.12 or c.g > c.r * 1.24):
		return FINISH.CRYSTAL
	return FINISH.STEEL if c.v > 0.3 else FINISH.STONE

func design(sku: int) -> void :
	match sku:
		50: cryolens()
		51: snow_skein()
		52: ice_seal()
		60: catalyst()
		61: slag()
		62: ingot()
		64: copper_dusk()
		65: copper_trace()
		66: copper_coupler()
		67: copper_twin()
		70: pearl()
		71: reef_lamp()
		72: hull_plate()
		80: lightning_glass()
		81: induction()
		82: phosphor()
		90: amber_drop()
		91: warm_mushroom()
		92: sun_seeds()
		100: alloy()
		101: coil()
		102: thermal_panel()
		110: star_sand()
		111: scope_caliber()
		112: observer_ring()

func ticks(p: Vector3, r: float, n: int, tint: String) -> void :
	for i in n:
		var t: = TAU * i / n
		var d: = Vector3(cos(t), sin(t), 0)
		spoke(p + d * (r - 0.65), p + d * r, 0.29, 0.26, tint)

func cryolens() -> void :
	var p: = Vector3(0, 11.3, 0)
	foot(6, 4.2, "384c63", "91bed4")
	pebble(p, Vector3(8.65, 8.65, 3.8), "57a3c6", 13)
	pebble(p + Vector3.BACK * 2.7, Vector3(6.6, 6.6, 1.9), "89d9f8", 12)
	hoop(p + Vector3.BACK * 1.9, 8.6, 8.6, 1.12, "96aebc")
	for i in 4:
		var t: = TAU * i / 4 + 0.48
		var d: = Vector3(cos(t), sin(t), 0)
		block(p + d * 9.1, Vector3(3.2, 2.4, 5.5), "455a70", Vector3(0, 0, t))
	if enhanced:
		hoop(p + Vector3.BACK * 4.25, 4.05, 4.05, 0.27, WHITE_ICE)
		ticks(p + Vector3.BACK * 4, 7.88, 12, WHITE_ICE)

func snow_skein() -> void :
	lathe(Vector3.ZERO, [[0.2, 6.3, 5.1, "445a75"], [1.9, 7.0, 5.6, SILVER], [2.65, 6.1, 4.8, "485d73"]], 8)
	for s in [-1, 1]:
		var f: = float(s)
		cord([Vector3(f * 2, 2.2, 0), Vector3(f * 5.7, 5.7, 2), Vector3(f * 6.2, 11.3, 1), Vector3(f * 4.5, 17, -2), Vector3(f * 1.35, 22.3, 0.6)], 1.2, "83b9e2", 0.12)
		for j in (5 if enhanced else 3):
			var p: = Vector3(f * (5.2 - j * 0.19), 7 + j * 2.65, 1.83 - j * 0.55)
			leaf(p, p + Vector3(f * (3.75 - j * 0.46), 3.7, 0.45), 0.61, ["99ccef", "bcecff", "e3f7ff"][j % 3], 0.65)
	cord([Vector3(0, 2, 2), Vector3(0.88, 8, 2.7), Vector3(-1, 15, 2.3), Vector3(0.12, 24, - 0.6)], 0.83, "c3eaff", 0.18)
	if enhanced: hoop(Vector3(0, 7.3, 0.45), 6.1, 2.0, 0.29, "a4b9d1", Vector3(0.85, 0.17, 0.1))

func ice_seal() -> void :
	foot(7.5, 5.3, "344d63", SILVER)
	var p: = Vector3(0, 12.2, 1.15)
	pebble(p, Vector3(8, 9.3, 2.8), "83acc6", 9)
	hoop(p + Vector3.BACK * 2.7, 7.2, 8.3, 0.75, "c8e8f4")
	diamond(p + Vector3.BACK * 3.1, 3.55, 5.28, "ceeffb")
	for i in 6:
		var t: = i * TAU / 6
		var d: = Vector3(cos(t), sin(t), 0)
		spoke(p + Vector3.BACK * 3.75 + d * 1.32, p + Vector3.BACK * 3.71 + d * 5.87, 0.49, 0.5, "5e9dbd")
		if enhanced: diamond(p + Vector3.BACK * 3.9 + d * 6.6, 0.51, 0.7, WHITE_ICE)

func catalyst() -> void :
	foot(7.1, 5.25, "4b3932", BRASS)
	lathe(Vector3.ZERO, [[2.9, 4.6, 4.6, "795749"], [6, 5.7, 5.7, COPPER], [13, 5.7, 5.7, EMBER], [17.4, 2.7, 2.7, BRASS], [21, 2.7, 2.7, "583b33"], [22.5, 3.7, 3.7, BRASS]], 10, 0.0)
	for i in 4:
		var d: = Vector3(cos(i * TAU / 4 + 0.35), 0, sin(i * TAU / 4 + 0.35))
		cord([d * 4.6 + Vector3.UP * 3.3, d * 7 + Vector3.UP * 6, d * 7 + Vector3.UP * 14.5, d * 3.2 + Vector3.UP * 18.6], 0.79, "a97a53", 1)
	if enhanced:
		for i in 3:
			block(Vector3(0, 7.9 + 2.55 * i, 6.34), Vector3(4.5, 0.48, 0.67), "ffd286")

func slag() -> void :
	pebble(Vector3(0, 9.1, 0), Vector3(10, 9.4, 7.5), "544048", 9)
	for i in 4:
		var z: = 4.75 + cos(float(i)) * 2.1
		crystal(Vector3(-7.3 + i * 4.45, 3.2 + float(i % 2) * 2.1, z), Vector3(-2.2 + i * 0.93, 7 + i % 3 * 3, 1.66), 1.8, "9c543e", "ff9e59")
		if enhanced: cord([Vector3(-8 + i * 4, 4.9, z), Vector3(-6 + i * 4, 8, z + 1.65), Vector3(-7.4 + i * 4, 10.6, z + 0.85)], 0.26, "f5a168", 0.67, 4)

func ingot() -> void :
	var rot: = Vector3(0, - 0.29, - 0.13)
	block(Vector3(0, 4.9, 0), Vector3(23, 7.8, 12.5), "96523b", rot)
	block(Vector3(0, 9.02, 0.1), Vector3(20.1, 1.6, 10.45), "d29866", rot)
	for i in 3:
		block(Vector3(i * 4.5 - 4.5, 9.93, 0.34), Vector3(1.67, 0.42, 7.8), "534044", Vector3(0, 0.35, - 0.1))
	if enhanced:
		for i in 4:
			diamond(Vector3(i * 4.55 - 6.75, 5.65, 6.4 - (i - 1) * 0.86), 0.92, 0.76, BRASS)

func pearl() -> void :
	var p: = Vector3(0.15, 8.8, 0.85)
	pebble(p, Vector3(6.55, 6.4, 6.32), "b8e4de", 13)
	for i in 6:
		var t: = TAU * i / 6.0 + 0.25
		var d: = Vector3(cos(t), 0, sin(t))
		leaf(d * 0.8 + Vector3.UP * 0.7, d * (8 + float(i % 2) * 1.3) + Vector3.UP * (8.8 + float(i % 3) * 1.21), 2.65, ["5f8d84", "42736e", "8ca697"][i % 3], 2.65, "9ac5b2" if enhanced else "")
	if enhanced: pebble(p + Vector3(0.8, 2.79, 4.1), Vector3(2.15, 1.9, 0.8), "e7f5de", 8)

func reef_lamp() -> void :
	foot(7, 5.4, "39585c", BRASS)
	lathe(Vector3.ZERO, [[3, 4.45, 4.45, "4b7f81"], [6, 5.8, 5.8, "4b7f81"], [15, 5.6, 5.6, "9af4ed"], [17, 4.4, 4.4, BRASS], [19, 6, 6, "517c76"], [21.6, 3.35, 3.35, BRASS]], 9)
	for i in 4:
		var d: = Vector3(cos(i * TAU / 4 + 0.63), 0, sin(i * TAU / 4 + 0.63))
		cord([d * 4.5 + Vector3.UP * 4.1, d * 6.37 + Vector3.UP * 7, d * 6.6 + Vector3.UP * 15, d * 5.2 + Vector3.UP * 18.8], 0.85, "567a71", 0.83)
	if enhanced: hoop(Vector3(0, 22.2, 0), 2.9, 3.1, 0.79, BRASS)

func hull_plate() -> void :
	var t: = Vector3( - 0.25, 0.25, - 0.16)
	block(Vector3(0, 10.35, 0), Vector3(19, 17.4, 3.2), "39726f", t)
	block(Vector3(0.5, 11.0, 1.6), Vector3(15.7, 13.8, 1.4), "568a7c", t)
	for i in 3:
		var p: = Vector3(-3.7, 6.15 + 4.05 * i, 3.1 - i * 0.66)
		spoke(p, p + Vector3(10.3, -1.69, -2.14), 0.94, 0.76, "9aab93")
	if enhanced:
		for x in [-1, 1]:
			for y in [-1, 1]: diamond(Vector3(x * 7.9 + y * 1.3, 10.4 + y * 6.7 - x * 1.2, 2.7 - y * 1.2 - x * 1.8), 0.64, 0.77, BRASS)

func lightning_glass() -> void :
	pebble(Vector3(0, 2.95, 0), Vector3(8.1, 2.7, 5.6), "454364", 8)
	for i in 3:
		crystal(Vector3((i - 1) * 4.7, 3, - i * 0.7), Vector3((i - 1) * 4.4, 13 + float(i % 2) * 9, 1.8), 3.0, "7866bd", "bdb1f0")
	cord([Vector3(-3.9, 5.1, 3.45), Vector3(2.4, 9.5, 4.15), Vector3(-1.3, 10.7, 4.43), Vector3(3.2, 16.9, 4.52)], 0.53, "dce0ff", 0.52)
	if enhanced: cord([Vector3(2.4, 9.5, 4.15), Vector3(6.4, 11.2, 3.71), Vector3(7.1, 14.4, 3.48)], 0.26, "c6b5fb", 0.35, 4)

func induction() -> void :
	block(Vector3(0, 3.12, 0), Vector3(18, 5.8, 11.1), "373950")
	for s in [-1, 1]:
		var x: = float(s) * 5.3
		lathe(Vector3(x, 0, 0), [[5.9, 2.84, 3.29, "6f607f"], [8, 3.8, 3.7, SILVER], [16.65, 3.77, 3.7, "8178a6"], [19, 2.8, 3.28, "494763"]], 8)
		for j in (5 if enhanced else 3):
			lathe(Vector3(x, 0, 0), [[8.8 + 1.35 * j, 4.16, 4.16, "c0966d"], [9.5 + 1.35 * j, 4.12, 4.15, "ac7858"]], 8)
	cord([Vector3(-4.9, 18.55, 0), Vector3(-2.5, 22.6, 1.55), Vector3(0.4, 22, 1.25), Vector3(4.9, 18.55, 0)], 0.79, "bcb8e6", 0.93)

func phosphor() -> void :
	foot(6.7, 5.2, "424065", SILVER)
	pebble(Vector3(0, 11.1, 0), Vector3(5.4, 7.5, 5.35), "a38ecc", 10)
	for i in 3:
		var t: = i * TAU / 3 + 0.7
		var d: = Vector3(cos(t), 0, sin(t))
		cord([d * 4.52 + Vector3.UP * 3, d * 7.93 + Vector3.UP * 10.4, d * 5.4 + Vector3.UP * 17.84], 0.95, "676084", 0.67)
	for i in (5 if enhanced else 3):
		diamond(Vector3(sin(i * 2.7) * 3.9, 7.7 + i * 2.0, 4.75 + cos(i) * 1.1), 0.6, 0.92, "dfd7ff")
	lathe(Vector3.ZERO, [[18, 3.1, 3.1, SILVER], [18.9, 4.4, 4.4, "665d91"], [21, 2.9, 2.9, SILVER]], 9)

func amber_drop() -> void :
	lathe(Vector3.ZERO, [[0.2, 2.1, 2.1, "8a4729"], [2, 5.4, 4.2, "bc732d"], [5.7, 8.7, 6.9, "df8d38"], [9.75, 9.2, 7.3, "e9a142"], [14.9, 6.2, 5.7, "edb45c"], [22.8, 0.68, 0.67, "ffc87d"]], 12, 0.27, true)
	for j in 3:
		var p: = Vector3(-4.65 + j * 3.3, 6.2 + j * 2.76, 6.54 - j * 0.14)
		leaf(p, p + Vector3(2.34, 2.96, 0.28), 0.72, "aa5f38", 0.44, "f1c47b" if enhanced else "")

func warm_mushroom() -> void :
	for i in 2:
		var p: = Vector3(-4.3 + i * 8.6, 0, i * 1.1)
		var h: = 12.5 - 4.75 * i
		lathe(p, [[0, 2.35, 2.4, "936140"], [3, 2.75, 2.36, "bc956a"], [h, 2.05, 2.1, "d9af72"]], 9)
		var r: = 8.2 - 2.25 * i
		lathe(p + Vector3.UP * h, [[0, r * 0.58, r * 0.57, "c3895e"], [1.8, r, r * 0.93, "d5773a"], [3.0, r * 0.95, r * 0.86, "df8e3f"], [5.4, r * 0.61, r * 0.59, "dc9755"], [6.5, r * 0.14, r * 0.15, "f3b46b"]], 12, 0.0, true)
		if enhanced:
			for j in 5:
				var az: = j * TAU / 5 + 0.3
				pebble(p + Vector3(cos(az) * r * 0.53, h + 4.74, sin(az) * r * 0.46), Vector3(0.7, 0.3, 0.67), "ffdd9b", 6)

func sun_seeds() -> void :
	for i in 3:
		var p: = Vector3(-6.1 + i * 6.15, 5.25 + i % 2 * 4.9, 0)
		pebble(p, Vector3(4.35, 5.6, 3.65), ["bc8044", "cf963f", "dda658"][i], 9)
		leaf(p + Vector3( - 0.8, -2.4, 3.9), p + Vector3(2, 3.3, 2.8), 1.8, "f1cb83", 0.72, "97653e" if enhanced else "")
		var tip: = p + Vector3(1.25, 4.5, 0)
		leaf(tip, tip + Vector3(i - 1, 4.1 - i % 2, 1.7), 1.15, "9b8c56", 1.14)

func alloy() -> void :
	for i in 3:
		var p: = Vector3( - 0.6 + i * 0.83, 2.32 + i * 3.15, -1.7 + i * 1.53)
		block(p, Vector3(20.7 - i * 0.8, 3.1, 12.2 - i * 0.75), ["3f6875", "9ab6be", "5b8f91"][i], Vector3(0, - 0.16 + i * 0.18, 0))
		block(p + Vector3(0, 1.0, 6.05 - i * 0.38), Vector3(14.5, 0.72, 0.44), "9cdfd8")
	if enhanced:
		for i in 4: diamond(Vector3(-6.2 + i * 4.1, 10.4, 2.74), 0.61, 0.62, SILVER)

func coil() -> void :
	foot(7.6, 5.2, "3b535a", SILVER)
	lathe(Vector3.ZERO, [[3, 3.34, 3.34, SILVER], [5, 4.85, 4.85, "4a6b75"], [16.1, 4.85, 4.85, "4c7782"], [17.0, 6, 6, "a9c5c6"], [20.55, 5.05, 5.05, "789fa7"]], 10)
	var path: Array = []
	var n: = 45 if enhanced else 16
	for i in range(n + 1):
		var t: = float(i) / n
		path.append(Vector3(cos(t * TAU * 3.5) * 5.3, 5.45 + t * 10.86, sin(t * TAU * 3.5) * 5.3))
	cord(path, 0.76, "a5d6d3", 0.94, 5)
	if enhanced: diamond(Vector3(0, 12.45, 6.05), 1.15, 1.64, "ffca8d")

func thermal_panel() -> void :
	var t: = Vector3( - 0.15, 0.22, - 0.11)
	foot(5.8, 4.6, "3b5662", "6d929c")
	block(Vector3(0, 11.7, 0), Vector3(23.1, 16.8, 2.55), "3e596b", t)
	for i in 3:
		var p: = Vector3(-7.1 + i * 7.05, 12.1 - i * 0.69, 3.05 - i * 1.5)
		block(p, Vector3(6.25, 13.45, 1.24), ["7aa2aa", "89afb3", "91b7bb"][i], t)
		for j in (4 if enhanced else 2):
			block(p + Vector3(0, -4.75 + j * (3.12 if enhanced else 8), 0.74), Vector3(4.77, 0.55, 0.49), "486d77", t)
	if enhanced: spoke(Vector3(-8.2, 17.4, 2.7), Vector3(7.95, 15.7, 0.45), 0.6, 0.53, "ead4a6")

func star_sand() -> void :
	lathe(Vector3.ZERO, [[0, 5.1, 4.8, "443a53"], [2.2, 6.6, 5.9, BRASS], [3.3, 5.5, 4.8, "636280"], [7.35, 6.9, 6.4, "a995c4"], [12.6, 6.56, 6.19, "8b79ae"], [17.8, 3.7, 3.5, "626080"], [21.9, 3.7, 3.5, BRASS], [23.25, 4.35, 4.1, "90765a"]], 11, 0.15, true)
	for i in (7 if enhanced else 4):
		diamond(Vector3(sin(i * 2.4) * 4.5, 6.3 + (i % 5) * 2.04, 5.3 + cos(i) * 0.78), 0.54 + float(i % 3) * 0.14, 0.91, "ecd5ec")

func scope_caliber() -> void :
	foot(7.25, 5.1, "43445c", BRASS)
	var p: = Vector3(0, 12.0, 0)
	block(Vector3(0, 8.85, -1.1), Vector3(4.48, 14.4, 4.1), "606080")
	hoop(p, 8.12, 7.65, 1.23, "b69368", Vector3(0, 0.32, 0), 0.32, PI * 1.72)
	hoop(p + Vector3.BACK * 1.0, 6.77, 6.15, 0.47, "e2bb8b", Vector3(0, 0.32, 0), 0.32, PI * 1.7)
	spoke(p + Vector3(-3.5, -4.45, 1), p + Vector3(8.1, 3.85, 2.2), 1.32, 1.53, "8d84a7")
	diamond(p + Vector3.BACK * 2.1, 2.4, 2.8, "cbb4e1")
	if enhanced: ticks(p + Vector3.BACK * 2.07, 5.5, 10, "d9ba94")

func observer_ring() -> void :
	var p: = Vector3(0, 11.45, 0.1)
	foot(6.35, 4.5, "46465b", BRASS)
	hoop(p, 8.35, 9.25, 1.36, "a48765", Vector3(0, - 0.29, 0))
	hoop(p + Vector3.BACK * 1.14, 8.0, 8.99, 0.43, "e7ca91", Vector3(0, - 0.29, 0))
	for i in 4:
		var th: = i * TAU / 4
		var d: = Vector3(cos(th) * 7.1, sin(th) * 8.0, cos(th) * 2.2)
		diamond(p + d + Vector3.BACK * 1.5, 1.12, 1.25, "b6a1e2")
	if enhanced: hoop(p + Vector3.BACK * 1.6, 6.66, 7.5, 0.29, "ab99d2", Vector3(0, - 0.29, 0), 0.09, TAU - 0.24)

# Great Copper Forge. One cached metal mesh with close and shelf-distance LOD
# per SKU. Physical casts are not artifacts: no link to the vault display.
func copper_dusk() -> void:
	lathe(Vector3.ZERO,[[0.,15.8,8.2,"774438"],[1.1,16.8,9.1,"c07848"],[5.8,14.1,7.1,"f3b870"],[6.36,13.6,6.7,"ed9f57"]],4,PI*.25)
	for s: float in [-1.,1.]:
		block(Vector3(s*6.22,6.21,0),Vector3(1.17,.55,9.65),"5f4241")
		spoke(Vector3(s*6.2,6.17,4.87),Vector3(s*6.2,1.36,6.48),.91,.73,"67423a")
		if enhanced:
			block(Vector3(s*6.22,6.53,0),Vector3(.37,.22,9.45),"e9bf81")
			block(Vector3(s*6.19,3.51,6.35),Vector3(1.46,1.19,.49),"564850")
	var axis:=Vector3(0,6.46,.05)
	hoop(axis,3.21,2.87,.36,"815047",Vector3(PI*.5,0,0))
	diamond(axis,.91,.44,"ffdc89")
	if enhanced:
		for i in 5:
			var dir:=Vector3(cos(i*.64+.27),0.,sin(i*.64+.27))
			spoke(axis+dir*1.43,axis+dir*2.38,.19,.34,"734239")
		spoke(Vector3(-4.35,3.61,5.91),Vector3(4.35,3.61,5.91),.69,.43,"ffde9e")

func copper_trace() -> void:
	# Light guides sunk in a ceramic-faced standing plate.
	foot(7.3,4.7,"353e41","c77a49")
	var p:=Vector3(0,11.95,0)
	block(p,Vector3(15.95,19.24,2.72),"a56743")
	block(p+Vector3.BACK*1.37,Vector3(14.43,17.86,.82),"236563")
	for i in 3:
		var x:=float(i-1)*3.36
		var y:=float(i)*2.02-4.2
		var a:=p+Vector3(x-1.,-7.2,1.85)
		var b:=p+Vector3(x-1.,y,1.85)
		var c:=p+Vector3(x+1.,y+2.,1.85)
		var d:=p+Vector3(x+1.,6.57,1.85)
		cord([a,b,c,d],.39,"7deedb",1.,4)
		diamond(d,.86,.83,"ebbe74")
		if enhanced:
			for pt: Vector3 in [b,c]:
				block(pt,Vector3(.82,.86,.33),"d39857",Vector3(0,0,PI*.25))
	if enhanced:
		for s: float in [-1.,1.]:
			for y: float in [-8.04,8.04]:
				block(p+Vector3(s*6.50,y,1.95),Vector3(1.06,1.08,.52),"eec17b",Vector3(0.,0.,.78))

func copper_coupler() -> void:
	# Hollow axis: connect two annular profiles instead of capping the hub.
	var p:=Vector3(0,9.5,0)
	_copper_bore(p,9.05,4.7,10.4,"78493c","cc7444",8)
	_copper_bore(p+Vector3.BACK*5.25,6.75,4.19,1.45,"b77643","f4c482",12)
	for i in 8:
		var angle:=float(i)*PI*.25
		var axis:=Vector3(cos(angle),sin(angle),0.)
		block(p+axis*8.4,Vector3(2.18,3.32,7.66),"4e555a",Vector3(0,0,angle))
		if enhanced:
			block(p+axis*9.51,Vector3(.41,2.04,4.22),"e3b07e",Vector3(0,0,angle))
			block(p+axis*7.45+Vector3.BACK*5.21,Vector3(.94,.94,.62),"f4c886",Vector3(0,0,angle))
	if enhanced:
		hoop(p+Vector3.BACK*6.08,5.24,5.24,.25,"78d4c7")

func _copper_bore(p: Vector3, r: float, bore: float, depth: float, wall: String, rim: String, n: int) -> void:
	var z:=Vector3.BACK*depth*.5
	for i in n:
		var a:=Vector3(cos(TAU*i/n),sin(TAU*i/n),0.)
		var b:=Vector3(cos(TAU*(i+1)/n),sin(TAU*(i+1)/n),0.)
		quad(p+r*a+z,p+r*b+z,p+b*bore+z,p+a*bore+z,shade(Color(rim),i))
		quad(p+bore*a-z,p+bore*b-z,p+r*b-z,p+r*a-z,shade(Color(wall),i))
		quad(p+a*r-z,p+b*r-z,p+b*r+z,p+a*r+z,shade(Color(wall),i))
		quad(p+b*bore-z,p+a*bore-z,p+a*bore+z,p+b*bore+z,Color("3c3437"))

func copper_twin() -> void:
	foot(6.84,4.45,"464152","b07847")
	var p:=Vector3(0.,12.02,0.)
	_copper_bore(p,10.32,9.21,3.82,"654239","eda864",24 if enhanced else 12)
	_copper_bore(p,3.72,1.56,6.46,"317974","ecc073",12 if enhanced else 8)
	for i in 8:
		var angle:=float(i)*TAU/8.
		var d:=Vector3(cos(angle),sin(angle),0.)
		var side:=Vector3(-d.y,d.x,0.)
		var color:= "d47b43" if i%2==0 else "4baca3"
		var points: Array=[p+d*3.14,p+5.44*d+side*1.84+Vector3.BACK*1.12,p+8.83*d+side*3.76]
		cord(points,1.24,color,.83,5)
		if enhanced:
			diamond(p+d*9.77+Vector3.BACK*1.94,.48,.51,"e8c878")
			cord([points[0]+Vector3.BACK,points[1]+Vector3.BACK,points[2]+Vector3.BACK],.23,"ffdc9c" if i%2==0 else "92f4dc",.68,4)
	if enhanced:
		hoop(p+Vector3.BACK*3.28,2.73,2.73,.34,"ffe5b1")
