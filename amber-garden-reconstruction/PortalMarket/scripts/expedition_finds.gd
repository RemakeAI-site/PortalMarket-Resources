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
		74: hf_pearl()
		75: hf_sextant()
		76: hf_bell()
		77: hf_box()
		701: hf_silver()
		702: hf_perch()
		703: hf_needle()
		704: hf_wing()
		705: hf_tuna()
		706: hf_ray()
		707: hf_lantern()
		708: hf_horse()
		709: hf_pennant()
		710: hf_globe()
		711: hf_veil()
		712: hf_moon()
		80: lightning_glass()
		81: induction()
		82: phosphor()
		84: stf_tide_flask()
		85: stf_violet_print()
		86: stf_cloud_fan()
		87: stf_sky_ore()
		90: amber_drop()
		91: warm_mushroom()
		92: sun_seeds()
		94: amg_dawn_corolla()
		95: amg_copal_pod()
		96: amg_sun_rosette()
		97: amg_lily_silk()
		98: amg_amber_cameo()
		99: amg_cascade_heart()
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
	# A hollow fork formed in dark gravel, not a row of interchangeable gems.
	pebble(Vector3(0,2.1,0),Vector3(8.7,2.0,6.1),"363d45",11)
	var root:=Vector3(-3.9,3.8,-1.7)
	var node:=Vector3(.1,10.4,.4)
	var branches:Array=[
		[root,node,Vector3(2.7,14.4,-.1),Vector3(5.3,21.9,2.8)],
		[node,Vector3(-4.3,13.2,2.4),Vector3(-6.1,18.3,2.9)],
		[Vector3(2.4,14.1,.1),Vector3(5.6,16.3,-1.9),Vector3(8.4,18.4,-2.8)]
	]
	for i:int in branches.size():
		var flow:Array=branches[i]
		var radius:float=[2.92,1.94,1.37][i]
		_stf_hollow(flow,radius,10 if enhanced else 7,i)
		if enhanced:
			for j:int in range(1,flow.size()):
				var a:Vector3=flow[j-1]
				var b:Vector3=flow[j]
				var v:=Vector3(.65,-.13,1.).normalized()*radius*.87
				cord([a+v,a.lerp(b,.55)+v+Vector3(.62,-.3,0),b+v*.78],.18,"a3d8e6",.72,4)
	for j:int in (9 if enhanced else 5):
		var th:float=j*2.399963
		var p:=Vector3(7.23*cos(th),2.05+j%3*.45,4.7*sin(th))
		pebble(p,Vector3(1.+.21*(j%3),.65,.83),["66666d","899897","55666d"][j%3],7)

func _stf_hollow(path:Array,r:float,count:int,seed_id:int)->void:
	var outside:Array[PackedVector3Array]=[]
	var inside:Array[PackedVector3Array]=[]
	for j:int in path.size():
		var p:Vector3=path[j]
		var first:Vector3=path[maxi(0,j-1)]
		var last:Vector3=path[mini(path.size()-1,j+1)]
		var axis:Vector3=(last-first).normalized()
		var e1:=axis.cross(Vector3.BACK).normalized()
		var e2:=axis.cross(e1).normalized()
		var outside_ring:=PackedVector3Array()
		var inner_ring:=PackedVector3Array()
		for q:int in count:
			var a:float=TAU*q/count+.31*seed_id+.15*j
			var w:float=r*(1.-.33*float(j)/float(path.size()-1))*(1.+.14*sin(2.27*q+1.01*j+seed_id))
			var d:=e1*cos(a)+e2*sin(a)
			var edge:=axis*(.17+.28*float(j==path.size()-1))*sin(q*1.72+j)
			outside_ring.append(p+d*w+edge)
			inner_ring.append(p+d*w*.55+edge*.76)
		outside.append(outside_ring)
		inside.append(inner_ring)
	for j:int in range(path.size()-1):
		for q:int in count:
			var n:=posmod(q+1,count)
			var col:=Color(["596676","7f9898","46545e","9fb7bd"][posmod(q+j+seed_id,4)])
			quad(outside[j][q],outside[j][n],outside[j+1][n],outside[j+1][q],col)
			quad(inside[j][q],inside[j+1][q],inside[j+1][n],inside[j][n],Color("293542"))
	for k:int in [0,path.size()-1]:
		for q:int in count:
			var n:=posmod(q+1,count)
			quad(outside[k][q],inside[k][q],inside[k][n],outside[k][n],Color("c2d6d5") if q%3==0 else Color("8ba1a5"))

func induction() -> void :
	# Squat cast transport shoes, two rings and a copper filament round an
	# imagined central material, arranged as a compact horizontal object.
	block_bevel(Vector3(0,2.23,0),Vector3(23.4,4.42,13.5),"303d45",Vector3.ZERO)
	block_bevel(Vector3(0,4.54,0),Vector3(20.3,1.8,11.8),"a08361",Vector3.ZERO)
	spoke(Vector3(-7.3,10.2,0),Vector3(7.3,10.2,0),2.68,2.68,"536161")
	for side:float in [-1.,1.]:
		var x:=side*7.6
		block_bevel(Vector3(x,7.61,0),Vector3(2.8,7.46,9.3),"465862",Vector3.ZERO)
		hoop(Vector3(x,10.3,0),4.8,4.86,.97,"b1ae92",Vector3(0,PI*.5,0))
		hoop(Vector3(x+side*1.12,10.3,0),3.49,3.57,.52,"71878b",Vector3(0,PI*.5,0))
		for z:float in [-4.84,4.84]:
			pebble(Vector3(x,5.61,z),Vector3(.80,.41,.8),"cfb583",7)
	var helix:Array=[]
	var count:=48 if enhanced else 23
	for j:int in range(count+1):
		var s:=float(j)/count
		var t:=TAU*5.*s
		helix.append(Vector3(lerpf(-6.93,6.93,s),10.27+3.46*cos(t),3.47*sin(t)))
	cord(helix,.645,"b48152",1.0,5 if enhanced else 4)
	block_bevel(Vector3(0,7.22,5.1),Vector3(6.6,2.55,1.52),"36545c",Vector3.ZERO)
	for j:int in 3:
		block(Vector3(-1.97+1.97*j,7.27,5.92),Vector3(1.05,.46,.12),["8fcdd1","e5c080","648a8e"][j])

func phosphor() -> void :
	# A specimen prism captured between the brass base and its two sentinel
	# arms; the interior is stratified storm light, not another plain orb.
	foot(6.85,4.95,"33444c","ad9065")
	var oblique:=Vector3(.08,-.24,.26)
	block_bevel(Vector3(0,12.05,0),Vector3(9.7,14.13,6.75),"435d65",oblique)
	for j:int in (10 if enhanced else 5):
		var y:float=6.9+1.09*j
		var s:float=1.0+.066*sin(j*2.71)
		block_bevel(Vector3(.29*sin(j*.95),y,.53),Vector3(9.06*s,.86,6.36*s),["567a80","779d9e","90b5ad","b5c5a5"][j%4],oblique)
	for side:float in [-1.,1.]:
		spoke(Vector3(side*4.29,3.28,-2.22),Vector3(side*6.28,12.5,-2.22),.71,1.03,"9a825d")
		spoke(Vector3(side*6.28,12.5,-2.22),Vector3(side*3.4,20.05,-2.22),.69,.99,"6c8190")
		diamond(Vector3(side*5.7,12.17,3.1),.59,1.38,"cbb584")
	for j:int in (12 if enhanced else 6):
		var p:=Vector3(3.41*sin(j*2.3),7.4+j*.79,3.91+cos(j*1.72)*.32)
		diamond(p,.27+.1*sin(j+1.),.43+.15*cos(j*2.9),["b7d9ca","f1d8a1","7dccd5"][j%3])
	hoop(Vector3(0,20.3,0),4.95,3.19,.47,"948b74",Vector3(PI*.48,.18,-.21))

func amber_drop() -> void :
	# Natural crooked drop, with a folded leaf suspended in the honeyed face.
	pebble(Vector3(-.72,2.1,0),Vector3(8.15,2.04,5.4),"625038",10)
	var body:Vector3=Vector3(.34,2.5,-.4)
	lathe(body,[[.15,2.35,1.98,"8a4b2d"],[2.2,5.67,4.27,"9f6237"],[6.1,8.35,6.21,"bc752f"],[10.26,7.88,5.67,"d08b3f"],[14.30,6.28,4.84,"edac5a"],[17.45,3.54,2.85,"e3a15a"],[20.75,.57,.60,"f5c780"]],15 if enhanced else 10,.43,true)
	var main:=Vector3(-3.64,7.95,6.01)
	var tip:=Vector3(3.41,16.67,4.47)
	cord([main,Vector3(.41,11.4,6.21),tip],.35,"746046",.71,5)
	leaf(main,tip,2.1,"918154",1.20,"c19851" if enhanced else "")
	leaf(Vector3(.91,10.32,6.42),Vector3(-4.81,10.70,5.85),1.32,"885731",.58)
	for i:int in (9 if enhanced else 4):
		var h:=5.3+i*1.14
		var pos:=Vector3(4.80*cos(.41+i*2.39),h,5.84-.065*absf(h-8.))
		pebble(pos,Vector3(.29+i%3*.15,.22+i%4*.13,.09),["efbe68","f8daa1","aa6335"][i%3],6)
	if enhanced:
		hoop(Vector3(1.7,12.58,5.87),3.75,4.98,.16,"efb979",Vector3(.15,-.08,-.24),.83,1.71)

func warm_mushroom() -> void :
	pebble(Vector3(-.21,1.34,.0),Vector3(9.4,1.25,4.83),"746145",10)
	for i:int in 2:
		var low:=Vector3(-4.45+8.22*i,1.70,i*1.47-.43)
		var height:float=11.6-float(i)*4.1
		var top:=low+Vector3(-1.3+2.49*i,height,-1.2+1.25*i)
		var lean:=Vector3(-.95+1.91*i,0.,-.45+1.19*i)
		cord([low,low+Vector3(0.,2.05,0.),low.lerp(top,.72)+lean*.28,top],1.81-i*.27,"bf9f69",.86,7)
		var radius:float=6.9-i*2.01
		lathe(top,[[0,radius*.48,radius*.44,"9d7751"],[.63,radius*.82,radius*.81,"a75e3b"],[1.9,radius,radius*.91,"be6e4b"],[3.85,radius*.89,radius*.86,"d2865b"],[5.6,radius*.61,radius*.63,"da9a68"],[6.85,radius*.13,radius*.15,"f3c790"]],15 if enhanced else 10,.23,true)
		var count:=15 if enhanced else 8
		for j:int in count:
			var ang:=TAU*float(j)/count
			var f:=Vector3(cos(ang),0.,sin(ang))
			cord([top+Vector3.UP*.1+f*1.22,top+Vector3.UP*.37+f*radius*.55,top+Vector3.UP*.71+f*radius*.86],.14,["efd3a3","e2ae74","ab7d50"][j%3],.65,4)
			if enhanced and j%2==0:
				pebble(top+Vector3.UP*4.68+f*(radius*.47+.23*sin(j)),Vector3(.26+j%3*.13,.11,.26), "eaba84", 6)

func sun_seeds() -> void :
	# Bark cup and striped seeds, three different orientations.
	lathe(Vector3.ZERO,[[.35,5.40,4.10,"403b31"],[1.5,6.14,4.69,"795f47"],[2.89,6.83,4.96,"ad8a5e"],[3.65,7.26,5.25,"7b6348"]],13 if enhanced else 9)
	for i:int in 3:
		var p:=Vector3(-4.87+i*4.22,5.18+i%2*2.36,-.37+.88*sin(i*1.91))
		var m:=Vector3(2.46+i%2*.34,4.41-i*.25,1.72+i%2*.41)
		pebble(p,m,["d9a14e","efc16e","c99549"][i],13 if enhanced else 9)
		var cap:=p+Vector3(.95-i*.91,3.98,.5)
		cord([p-Vector3(.7,3.21,-1.44),p+Vector3(.51,-.88,1.95),p+Vector3(.37,2.22,1.37),cap],.23,"895d37",.87,5)
		leaf(cap,cap+Vector3(.55+i*.24,3.18,-.56+i*.46),.93,["749051","879259","a5a55f"][i],.74,"ddc477" if enhanced else "")
		if enhanced:
			for j:int in 3: diamond(p+Vector3(-.87+j*.75,.67*j-1.11,1.61-j*.21),.18+j*.03,.47,"f5d48d")
	for i:int in 6:
		var t:=TAU*i/6.0
		leaf(Vector3(cos(t)*3.94,3.42,sin(t)*3.3),Vector3(cos(t)*7.08,4.17,sin(t)*4.8),.75,"769273",.51)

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


# Original on-demand catch sculptures. X along the spine; profile stations are
# [x, rise, vertical radius, breadth]. No fish meshes/scene files at boot.
func _hf_body(stations:Array, flank:String, back:String, belly:String, bands:Array=[]) -> void:
	var n:=16 if enhanced else 8
	var strips:Array=[]
	var norms:Array=[]
	for i in stations.size():
		var row:=PackedVector3Array()
		var nr:=PackedVector3Array()
		var a:Array=stations[maxi(0,i-1)]
		var b:Array=stations[i]
		var c:Array=stations[mini(i+1,stations.size()-1)]
		for j in n:
			var angle:=TAU*j/n
			var v:=cos(angle)
			var w:=sin(angle)
			row.push_back(Vector3(b[0],b[1]+b[2]*v,b[3]*w))
			var p:=Vector3(c[0]-a[0],c[1]-a[1]+(c[2]-a[2])*v,(c[3]-a[3])*w)
			nr.push_back(Vector3(0,-b[2]*w,b[3]*v).cross(p).normalized())
		strips.append(row)
		norms.append(nr)
	for i in stations.size()-1:
		for j in n:
			var k:=(j+1)%n
			var v:=cos(TAU*(j+.5)/n)
			var skin:=Color(flank).lerp(Color(back),smoothstep(.05,.93,v)).lerp(Color(belly),smoothstep(.14,.80,-v))
			if i in bands and v>-.55: skin=skin.lerp(Color("193446"),.76)
			if enhanced and absf(v)<.29 and i>0 and i<stations.size()-2:
				skin=skin.lightened(.054 if (i+j)%3 else .015)
			tri(strips[i][j],strips[i][k],strips[i+1][k],skin,[norms[i][j],norms[i][k],norms[i+1][k]])
			tri(strips[i][j],strips[i+1][k],strips[i+1][j],skin,[norms[i][j],norms[i+1][k],norms[i+1][j]])

func _hf_fin(origin:Vector3,rim:Array,web:String,ray:String) -> void:
	for i in rim.size()-1:
		var a:Vector3=rim[i]
		var b:Vector3=rim[i+1]
		var mid:=origin.lerp((a+b)*.5,.67)+Vector3(0,0,.13 if i%2 else -.13)
		for pair in [[origin,a],[a,b],[b,origin]]:
			tri(pair[0],pair[1],mid,Color(web).lightened(.095*(i%2)))
			tri(pair[1],pair[0],mid,Color(web).darkened(.085*(i%2)))
	if enhanced:
		for i in range(0,rim.size(),2):
			cord([origin,rim[i]],.126,ray,.44,3)
		cord(rim,.119,ray,.76,3)

func _hf_fork(x:float,h:float,w:float,notch:float,web:String,vein:String) -> void:
	_hf_fin(Vector3(x-.8,0,0),[Vector3(x-.1,h*.26,0),Vector3(x+w*.61,h*.84,.16),Vector3(x+w,h,0),Vector3(x+w*notch,0,0),Vector3(x+w,-h*.94,0),Vector3(x+w*.63,-h*.75,-.22),Vector3(x,-h*.22,0)],web,vein)

func _hf_eye(x:float,y:float,breadth:float,r:=.88,iris:="ffd47b") -> void:
	for f:float in [-1.,1.]:
		var pos:=Vector3(x,y,breadth*f)
		pebble(pos,Vector3(r,r,.49*r),iris,5)
		pebble(pos+Vector3(-.14*r,.04*r,.28*r*f),Vector3(.68*r,.68*r,.35*r),"132939",5)
		if enhanced: pebble(pos+Vector3(-.35*r,.32*r,.57*r*f),Vector3(.20*r,.21*r,.12*r),"efffff",4)

func _hf_wings(x:float,d:float,dx:float,rise:float,wide:float,color:String,ray:String) -> void:
	for f:float in [-1.,1.]:
		var p:=Vector3(x,0,f*d)
		_hf_fin(p,[p+Vector3(.42,.57,.4*f),p+Vector3(dx*.59,rise+1.,f*wide*.83),p+Vector3(dx,rise,f*wide),p+Vector3(dx*.57,rise-1.4,f*wide*.80),p+Vector3(.21,-.72,.37*f)],color,ray)

func hf_silver() -> void:
	_hf_body([[-11,0,.04,.04],[-9,.22,1.9,1.18],[-6,.19,3.15,2.4],[-1,.26,3.40,2.55],[3,.24,2.64,2.1],[7,0,1.54,1.23],[9,0,.73,.68]],"b5d9ed","268898","fff4ce")
	_hf_fork(8.6,4.12,4.9,.32,"388c9b","bfecef")
	_hf_fin(Vector3(-1,2.74,0),[Vector3(-3,3.2,0),Vector3(.3,5.76,0),Vector3(2.9,3.0,0)],"3b8199","c1e5db")
	_hf_eye(-7.18,.68,1.99,.83)
	_hf_wings(-4,2.22,5.2,-1.88,1.4,"87bfcb","ecf6da")
	if enhanced:
		for f:float in [-1.,1.]:
			cord([Vector3(-5,1,2.4*f),Vector3(-1,.64,2.6*f),Vector3(3,.4,2.12*f),Vector3(8,.1,.97*f)],.22,"f6f2cd",.34,4)

func hf_perch() -> void:
	_hf_body([[-9.6,-.86,.09,.09],[-8,0,2.66,1.8],[-5,.53,4.46,3.29],[-4,.6,4.92,3.4],[-1,.44,5.41,3.78],[.3,.3,5.26,3.62],[2.8,.19,4.7,3.14],[4.3,.07,3.54,2.68],[6.,0,2.66,1.92],[8.,0,1.31,.93]],"f3b451","9e562e","ffe9b6",[3,5,7])
	for i in 5:
		var x:=-5.+i*1.94
		var h:=5.18-.19*absf(x)-.12*x
		_hf_fin(Vector3(x,h-.47,0),[Vector3(x-.6,h,.12),Vector3(x+.75,h+3.5-.23*i,0),Vector3(x+2.28,h-.61,0)],"df5532","ffc45b")
	_hf_wings(-4,3.15,4.6,-2.18,1.95,"cf492e","f4a540")
	_hf_fork(7.35,4.54,5.,.84,"c44a30","f5a44c")
	_hf_eye(-6.19,1.07,2.87,1.01)
	_hf_fin(Vector3(0,-4.1,0),[Vector3(-1,-4.35,0),Vector3(3,-7.09,0),Vector3(3.9,-3.42,0)],"c44a30","ffd583")

func hf_needle() -> void:
	_hf_body([[-15,.58,.05,.05],[-14,.46,.23,.19],[-8,.05,.65,.56],[-5,.22,1.61,1.21],[-2,.08,2.23,1.56],[5,-.17,1.78,1.44],[9,0,1.36,.77],[11,0,.57,.51]],"ef5e43","9f2939","ffcb82")
	_hf_eye(-5,.58,1.11,.58)
	_hf_wings(-1.5,1.25,6.5,-1.48,1.6,"d4483d","ffb25a")
	_hf_fork(10.54,3.54,3.8,.31,"b93148","ffb25a")
	_hf_fin(Vector3(3,1.2,0),[Vector3(1,1.84,0),Vector3(7.8,4.58,0),Vector3(7,1.29,0)],"b92937","ffb25a")
	if enhanced:
		cord([Vector3(-15,.61,.01),Vector3(-8,.4,0),Vector3(-5,1.7,0),Vector3(-2,2.29,0)],.14,"ffd27f",.82,4)

func hf_wing() -> void:
	_hf_body([[-10,0,.04,.04],[-8,.55,2.77,1.97],[-4,.3,3.48,2.43],[1,.19,2.95,2.12],[4,0,2.12,1.45],[8,0,.91,.71]],"bce9e1","457f98","fff4da")
	_hf_eye(-7.11,1.12,2.03)
	_hf_fork(7.4,4.32,4.5,.38,"65b0cd","e1f7d7")
	for f:float in [-1.,1.]:
		var p:=Vector3(-3,.32,2.06*f)
		_hf_fin(p,[p+Vector3(1.1,2.4,1.8*f),p+Vector3(4.5,8.5,5.8*f),p+Vector3(8.,10.1,6.7*f),p+Vector3(7.51,8.34,6.52*f),p+Vector3(11.,7.4,6.1*f),p+Vector3(9.6,6.3,5.1*f),p+Vector3(12.,4.52,4.91*f),p+Vector3(9.,2.32,4.1*f),p+Vector3(2.64,-.24,1.3*f)],"e1f2ec","64b1c9")
	_hf_wings(-1.72,1.84,8.,-4.55,3.7,"a2d8dc","f1ffdf")

func hf_tuna() -> void:
	_hf_body([[-12,0,.04,.04],[-9,.32,2.78,2.36],[-5,.19,4.18,3.64],[-1,.32,4.58,3.89],[2,.21,4.13,3.51],[6,.19,2.32,2.25],[9,0,1,1],[10,0,.74,.72]],"487eaa","1a3c72","bcebf0")
	_hf_eye(-8.23,.56,2.66,.9,"dcf2fc")
	_hf_fork(9.3,6.98,4.6,.34,"264779","80cadd")
	_hf_fin(Vector3(-2,3.29,0),[Vector3(-4,4,0),Vector3(.6,7.62,.12),Vector3(3,3.4,0)],"305076","a7ddec")
	_hf_wings(-4.8,3.28,8.6,-2.28,2.98,"27568a","a3c6eb")
	for f:float in [-1.,1.]:
		for i in 4:
			var p:=Vector3(3.85+i*1.19,f*(3.1-.56*i),0)
			_hf_fin(p,[p+Vector3(-.72,-.22*f,0),p+Vector3(1.,1.28*f,0),p+Vector3(.73,-.51*f,0)],"efa23e","ffe89c")

func hf_ray() -> void:
	_hf_body([[-8.93,0,.08,.08],[-6.65,.25,1.73,2.75],[-3,.17,2.11,3.76],[1,.29,1.48,2.8],[4,.2,.71,1.26],[6,0,.26,.26]],"384966","3d4e63","d7d1ae")
	cord([Vector3(3,.15,0),Vector3(7,-.51,.18),Vector3(11,-2,.31),Vector3(15,-1.74,1.6),Vector3(17.23,.02,1.91)],.57,"354a5c",.18,5)
	for f:float in [-1.,1.]:
		var p:=Vector3(-2,.02,1.3*f)
		_hf_fin(p,[Vector3(-8.35,0,.31*f),Vector3(-6,.9,4*f),Vector3(-3.1,2.37,8.74*f),Vector3(.31,4.8,11.62*f),Vector3(1.53,3.51,9.79*f),Vector3(3.26,1.33,6.5*f),Vector3(5.12,.1,2.6*f),Vector3(5.8,0,.1*f)],"384966","8ab9c7")
		cord([Vector3(-6,0,1.81*f),Vector3(-9,.97,2.71*f),Vector3(-10.21,1.51,2.21*f)],.61,"5791a2",.24,5)
		pebble(Vector3(-6.29,1.65,1.73*f),Vector3(.49,.51,.53),"f7e997",5)
		if enhanced:
			for i in 5:
				pebble(Vector3(-4.3+1.37*i,2.22-.105*i*i,1.3*f),Vector3(.31,.17,.31),"eeeead",4)
			for i in 3:
				pebble(Vector3(-4.+1.25*i,.96+.16*i,4.16*f),Vector3(.29,.34,.3),"f6ebb8",4)

func hf_lantern() -> void:
	_hf_body([[-10,-1.3,.06,.06],[-8,.01,4.16,3.25],[-4,0,6.47,5.34],[0,-.13,6.06,5.3],[4,-.31,4.62,3.75],[7,0,1.87,1.52],[9,0,.98,.76]],"644483","352456","42718c")
	_hf_eye(-6.71,1.14,4.08,1.41,"60f6db")
	_hf_wings(-.12,4.75,5.46,-2.29,2.47,"393463","74e6dc")
	_hf_fork(8.13,4.34,4.74,.75,"543775","b897fc")
	cord([Vector3(-2,5,0),Vector3(-2,9.38,.05),Vector3(-5.9,11.41,0),Vector3(-10.7,10.36,.17),Vector3(-11.64,6.23,.12)],.34,"6ea7cb",.66,5)
	pebble(Vector3(-11.64,5.76,.12),Vector3(1.22,1.42,1.22),"43ffe7",7)
	if enhanced:
		for f:float in [-1.,1.]:
			for i in 5:
				pebble(Vector3(-3.33+i*1.94,-1.38+.08*i,(5.33-.138*i*i)*f),Vector3(.28,.28,.28),"4bfde3",4)

func hf_horse() -> void:
	cord([Vector3(1.25,5.04,0),Vector3(4.3,1.73,0),Vector3(3,-3.84,0),Vector3(-2.08,-8.53,.14),Vector3(-.39,-11.66,.19),Vector3(3.89,-10.26,.12),Vector3(4,-7.71,0),Vector3(1.21,-8.41,0)],1.89,"ed873b",.19,7)
	pebble(Vector3(1.5,.54,0),Vector3(3.28,5.16,2.41),"ffbb4c",8)
	pebble(Vector3(-.28,7.01,0),Vector3(3.96,3.43,2.51),"f7ad39",8)
	cord([Vector3(-2.14,7,0),Vector3(-5.68,6.41,0),Vector3(-8.14,6.94,0)],1.14,"faa943",.56,6)
	_hf_eye(-2.11,7.84,2.,.83,"ffe7a2")
	_hf_fin(Vector3(3,1.,0),[Vector3(3.66,4.75,0),Vector3(7.14,4.31,0),Vector3(7.64,2.73,0),Vector3(6.33,.94,0),Vector3(4.11,-1.5,0)],"ff8842","ffda7e")
	for i in 5:
		var a:=-.99+.4*i
		var p:=Vector3(.76,7.47,0)+Vector3(sin(a),cos(a),0)*1.74
		cord([p,p+Vector3(2.09*sin(a),3.4*cos(a),0)],.85,"db642c",.08,5)
	if enhanced:
		for i in 5:
			hoop(Vector3(1.6,-2.46+1.36*i,0),3.21-.24*absf(i-2),2.44-.24*absf(i-2),.17,"ffe3a2",Vector3(PI*.5,0,0))

func hf_pennant() -> void:
	_hf_body([[-10,-1,.13,.13],[-7.,-.59,3.45,1.49],[-5,.12,5.72,2.14],[-2,.2,6.72,2.63],[-.31,.32,7.09,2.66],[2.54,.09,6.31,2.14],[4.24,.02,4.38,1.89],[6,0,2.11,1.2],[7,0,1.24,.84]],"ff9236","ed5536","fff3ad",[2,5])
	_hf_eye(-6.35,.78,1.78,1.)
	_hf_fork(6.32,4.57,5,.88,"ef7740","fff6bd")
	_hf_wings(-3.11,2.06,4.28,-1.72,1.53,"fff6bd","d5894a")
	_hf_fin(Vector3(1,5,0),[Vector3(-3,6,0),Vector3(-.9,11.83,0),Vector3(4,10,0),Vector3(12.63,13.1,0),Vector3(5.3,7.58,0),Vector3(3.74,4.64,0)],"fff6bd","273948")
	_hf_fin(Vector3(-1,-4.2,0),[Vector3(-3.25,-5.67,0),Vector3(1.24,-9.67,0),Vector3(3.43,-4.5,.1)],"f79041","ffeecf")

func hf_globe() -> void:
	_hf_body([[-8.17,.38,.15,.15],[-6.88,.22,3.86,3.77],[-4,.12,6.23,5.82],[-.47,0,7.11,6.98],[3,0,6.19,5.72],[5.64,0,3.46,3.18],[7.39,0,.96,.89]],"93c577","418058","fee699")
	_hf_eye(-5.77,1.64,4.58,1.39,"f9efb0")
	_hf_wings(-1.72,6.56,5.22,-2.01,2.43,"e8df80","ffffb4")
	_hf_fork(6.66,4.33,4.3,.89,"769f56","f1db83")
	for j in (9 if enhanced else 5):
		var a:=-1.02+j*(TAU/(9 if enhanced else 5))
		var n:=Vector3(sin(a),cos(a),0)
		for f:float in [-.67,.26,1.24]:
			var dir:=Vector3(n.x*cos(f),n.y*cos(f),sin(f))
			cord([Vector3(-.53,0,0)+dir*6.,Vector3(-.53,0,0)+dir*8.22],.56,"f4df82",.045,4)

func hf_veil() -> void:
	_hf_body([[-11,0,.01,.01],[-9,.01,2.87,2.13],[-5,.12,4.38,3.28],[-2,.14,3.99,3.11],[2,0,1.77,1.37],[3.9,0,1.22,.84]],"b17add","63428a","f9bea7")
	_hf_eye(-8.09,.76,2.44,1.1,"ffdd80")
	_hf_wings(-4.35,2.97,5.56,-4.62,1.67,"d692cf","ffd2d6")
	_hf_fin(Vector3(-4.,3.56,0),[Vector3(-7,3,0),Vector3(-4.33,7.68,.31),Vector3(-.7,9.71,.52),Vector3(6,6.04,.55),Vector3(10.13,6.37,0),Vector3(6.98,4.54,-.32),Vector3(.6,3.28,0)],"945acc","ecbdfd")
	for f:float in [-1.,1.]:
		_hf_fin(Vector3(2.8,0,0),[Vector3(4.,f*2.7,0),Vector3(8.,f*5.44,.5),Vector3(15.22,f*7.21,-1.14),Vector3(13.7,f*3.75,.52),Vector3(10.47,f*1.42,1.2),Vector3(13.11,f*.61,.43),Vector3(8,0,.01)],"9a67ce","d9b1fc")
		cord([Vector3(-3,-2.88,1.44*f),Vector3(-.61,-6,1.57*f),Vector3(4,-8.62,2.18*f),Vector3(9,-8.23,2.4*f)],.24,"efbdef",.2,4)

func hf_moon() -> void:
	_hf_body([[-9.15,0,.12,.12],[-7.41,0,5.46,2.47],[-4.03,0,8.06,3.58],[-.23,.08,9.05,3.89],[3.5,.21,7.72,3.28],[5.6,.22,5.14,2.61],[6.41,.17,3.47,1.51]],"e9f5f5","71bfc5","b3dedc")
	_hf_eye(-6.16,2.19,2.88,1.16,"76cadc")
	_hf_wings(-3.44,3.47,4.28,-1.07,1.54,"7fcec6","fff4bf")
	for f:float in [-1.,1.]:
		_hf_fin(Vector3(.53,5.82*f,0),[Vector3(-.87,7.98*f,0),Vector3(3.15,14.*f,0),Vector3(7.4,15.77*f,0),Vector3(5.39,7.28*f,.32),Vector3(4.01,5.33*f,0)],"58c3c0","e9ffff")
		if enhanced:
			hoop(Vector3(.53,.21,3.44*f),2.41,2.76,.23,"82dcdb")
			diamond(Vector3(.53,.21,3.96*f),1.18,1.83,"ffd996")
	_hf_fin(Vector3(5.3,0,0),[Vector3(5.,5.2,0),Vector3(8.3,3.4,0),Vector3(7.88,-.3,0),Vector3(8.3,-3.4,0),Vector3(5.,-5.2,0)],"a5dade","d9e8dd")

func hf_pearl() -> void:
	foot(7,5.6,"394965","ceaa64")
	pebble(Vector3(0,11.22,0),Vector3(8.31,8.31,8.31),"84b8ff",12)
	for i in 5:
		var d:=Vector3(sin(i*TAU/5.),cos(i*TAU/5.),0)
		leaf(Vector3(0,11.22,8.1),Vector3(0,11.22,6.3)+d*5.41,.8,"cbffff",.72)
	if enhanced:
		hoop(Vector3(0,10.4,0),9.32,9.37,.26,"dbbd77",Vector3(1.15,0,.4))

func hf_sextant() -> void:
	var center:=Vector3(0,20,0)
	hoop(center,16.,16.,.97,"b58f47",Vector3.ZERO,3.89,1.61)
	hoop(center,13.5,13.5,.41,"ebcb80",Vector3.ZERO,3.89,1.61)
	for a:float in [3.89,4.36,5.5]:
		spoke(center,center+Vector3(cos(a),sin(a),0)*16.6,1.19,1.8,"ecc783")
	spoke(Vector3(-8,12,1.65),Vector3(9,18,1.65),2.56,3.6,"325054")
	pebble(center,Vector3(2.26,2.26,1.87),"78cab4",7)
	block(Vector3(-4.96,5.97,1.43),Vector3(5,2.67,2.22),"539589",Vector3(0,0,-.39))
	if enhanced:
		for i in 15:
			var a:=3.89+i*.114
			var d:=Vector3(cos(a),sin(a),0)
			spoke(center+d*13.56,center+d*15.84,.26,.75,"ffe1a3")

func hf_bell() -> void:
	lathe(Vector3.ZERO,[[.71,9.1,9.1,"886232"],[1.96,9.,9.,"ffcc71"],[3.55,7.55,7.55,"967349"],[6.64,5.95,5.95,"59897b"],[11.22,5.15,5.15,"568576"],[13.25,4.76,4.76,"f4c780"],[15.1,2.82,2.82,"b38755"],[15.6,1.,1.,"846849"]],14,.22,true)
	hoop(Vector3(0,16.5,0),2.39,2.39,.82,"9a784b")
	cord([Vector3(0,18,0),Vector3(4,20.42,.15),Vector3(7.19,17,0),Vector3(8.64,9.35,.1)],.51,"d6b385",.56,6)
	if enhanced: diamond(Vector3(0,8.14,5.56),1.61,2.43,"ffc568")

func hf_box() -> void:
	block(Vector3(0,4,0),Vector3(22,7.91,14.5),"9c6346")
	block(Vector3(0,8.1,0),Vector3(20.37,.89,13),"d6e8e2")
	for f:float in [-1.,1.]:
		var p:=Vector3(0,9.53,3.32*f)
		pebble(p,Vector3(7.73,1.66,2.63),"79bbca" if f<0. else "cfa657",8)
		pebble(p+Vector3(-4.55,1.35,0),Vector3(.62,.41,.57),"254250",5)
		for j:float in [-1.,1.]:
			leaf(p+Vector3(6,0,0),p+Vector3(9.46,0,1.99*j),.94,"5a807b",.31)
		block(Vector3(f*8.86,4,0),Vector3(1.7,8.54,14.96),"3c5d5b")
	for y:float in [1.22,6.48]:
		block(Vector3(0,y,0),Vector3(22.72,1.31,15.12),"d49d61")
	block(Vector3(0,4,7.89),Vector3(7,4.98,.3),"31524f")
	if enhanced:
		diamond(Vector3(0,4.1,8.22),1.84,1.84,"ebc678")


# The four Storm trade pieces share only the existing showroom finish/LOD baker.
# No scene, weather or game state is mounted in the store.
func stf_tide_flask() -> void:
	# Two opposing gemstone menisci pinched into an hourglass and three fluted
	# bronze ribs. Their crescent-shaped cage is hollow, not a transparent box.
	for y:float in [0.,19.6]:
		lathe(Vector3.UP*y,[[.0,6.6,6.1,"445361"],[.56,7.15,6.64,"b3854e"],[1.21,6.92,6.51,"ffe3a3"],[1.53,5.92,5.39,"3b505b"],[2.26,5.42,5.12,"8b6444"]],10,.08)
	lathe(Vector3.ZERO,[[2.1,4.32,4.19,"29759a"],[3.41,4.95,4.83,"39aebe"],[6.39,4.49,4.37,"52deea"],[8.22,2.24,2.24,"98e3ff"],[10.68,.78,.78,"bfedfb"],[12.64,1.38,1.38,"83d6ea"],[15.51,4.39,4.23,"408fb0"],[18.4,4.6,4.37,"426683"],[19.87,4.16,4.06,"245575"]],10,.05,true)
	for j:int in 3:
		var az:=.99+TAU*j/3.
		var d:=Vector3(sin(az),0,cos(az))
		var path:Array=[]
		for k:int in 9:
			var u:=float(k)/8.
			path.append(d.rotated(Vector3.UP,(u-.5)*.51)*(5.42+1.32*sin(u*PI))+Vector3.UP*(1.46+19.*u))
		cord(path,.63,"c59962",1.,5)
		block_bevel(path[4],Vector3(1.63,2.12,1.64),"354656",Vector3(0,az,0))
		if enhanced:
			pebble(path[4]+d*.83,Vector3(.51,.65,.49),"ffdf8d",6)
	if enhanced:
		hoop(Vector3(0,5.99,0),4.67,4.67,.26,"98fffa",Vector3(PI*.5,0,.08))
		hoop(Vector3(0,15.87,0),4.64,4.64,.25,"78b6d2",Vector3(PI*.5,0,-.17))
		for y:float in [1.71,20.86]:diamond(Vector3(0,y,6.54),.71,.75,"fff4b1")

func stf_violet_print() -> void:
	# An actual relief stamped into a triple octagonal print. Wire paths on the
	# face survive the distant LOD as a two-branched lightning glyph.
	block_bevel(Vector3(0,1.32,0),Vector3(19.2,2.63,10.36),"273441",Vector3.ZERO)
	for i:int in 3:
		var y:=10.45+i*1.52
		var z:=-2.77+2.72*i
		var t:=(i-1)*.153
		var o:=Vector3(0,y,z)
		var prev:=Vector3.ZERO
		for j:int in 9:
			var az:=t+(j+.5)*TAU/8.
			var tip:=Vector3(cos(az)*10.13,sin(az)*10.13,0.)
			if j:
				var q:=o+Vector3.BACK*1.09
				var w:=o-Vector3.BACK*1.13
				quad(q+prev,w+prev,w+tip,q+tip,Color("765a78" if i<2 else "c49964"))
				tri(q,q+prev,q+tip,Color(["694e6f","4c486d","39344f"][i]))
				tri(w,w+tip,w+prev,Color("314457"))
				spoke(q+prev,q+tip,.72,.69,"efc081" if i==2 else "8d88c2")
				if enhanced and i==2:
					spoke(q+prev*.84,q+tip*.84,.23,.27,"b8a7f4")
					diamond(q+tip*.94+Vector3.BACK*.32,.47,.69,"ded9fb")
			prev=tip
	var p:=Vector3(0,13.49,4.26)
	cord([p+Vector3(2.53,6.94,0),p+Vector3(-2.87,.42,.18),p+Vector3(2.74,.51,0),p+Vector3(-2.52,-6.69,.2)],1.0,"b299ff",.46,5)
	cord([p+Vector3(.31,4.2,0),p+Vector3(-3.43,4.37,0),p+Vector3(-5.46,2.33,0)],.49,"eecef3",.39,4)
	cord([p+Vector3(.92,-1.7,0),p+Vector3(4.,-1.6,0),p+Vector3(5.45,1.74,0)],.47,"d5e0ff",.5,4)

func stf_cloud_fan() -> void:
	# Curled nacre plates, convex on the face and silver-backed. Every plate
	# is a ribbed ribbon with an individual twist around the common throat.
	foot(6.09,4.81,"3d555f","ce9c63")
	var o:=Vector3(0,3.15,-.44)
	for i:int in 7:
		var turn:=float(i-3)*.361
		var r:=16.48-1.09*absf(float(i-3))+.81*sin(i*1.49)
		var d:=Vector3(sin(turn),cos(turn),0)
		var n:=Vector3(cos(turn),-sin(turn),0)
		var rib:Array=[]
		var prev:=PackedVector3Array()
		var count:=9 if enhanced else 5
		for j:int in range(count+1):
			var t:=float(j)/count
			var w:=.21+3.46*pow(maxf(0.,sin(t*PI*.87)),.83)
			var m:=o+d*r*t+Vector3.BACK*(t*t*3.1-sin(t*PI)*2.1-.33*absf(float(i-3)))
			var p:=PackedVector3Array([m-n*w-Vector3.BACK*(1.03+.29*i)*t,m+Vector3.BACK*(1.42*t),m+n*w-Vector3.BACK*(.62+.23*i)*t])
			rib.append(p[1])
			if j:
				var face:=Color(["46959b","6dc7b4","a7e4c4","6caab2"][posmod(i,4)]).lightened(.15*t)
				if j==count:face=Color("f3dfa5")
				for k:int in 2:
					quad(prev[k],prev[k+1],p[k+1],p[k],face if k==0 else face.darkened(.13))
					quad(prev[k],p[k],p[k+1],prev[k+1],Color("74949f"))
			prev=p
		cord(rib,.25,"a5efde",.73,4)
		if enhanced:cord([prev[0],prev[1],prev[2]],.2,"fff1be",.77,4)
	pebble(Vector3(0,6.34,2.8),Vector3(3.77,3.69,3.69),"e9af71",10)
	if enhanced:
		hoop(Vector3(0,6.34,3.69),3.76,3.76,.41,"cc8547")
		diamond(Vector3(0,6.55,6.54),1.02,1.23,"e8ffe5")

func stf_sky_ore() -> void:
	# A flaked, split basalt geode with a honey-coloured lightning inclusion.
	# Rings of irregular facets meet at two chipped surfaces, not a regular prism.
	var count:=11 if enhanced else 8
	var prev:=PackedVector3Array()
	for i:int in 8:
		var y:float=[0.,1.22,3.56,6.5,7.43,10.87,12.31,13.47][i]
		var r:float=[6.13,9.76,11.06,9.57,9.58,8.33,6.34,3.9][i]
		var p:=PackedVector3Array()
		for j:int in count:
			var az:=TAU*j/count+.23
			var rr:=r*(1.+.119*sin(j*2.7+.23*i)+.1*cos(j*1.77))
			p.append(Vector3(sin(az)*rr-.11*y,y+(.0 if i==0 else (.25*rr*sin(az+.72)+.65*cos(j*1.74))),cos(az)*rr*.68))
		for j:int in count:
			var k:=(j+1)%count
			if i:
				var tint:=Color(["","333e44","545362","303744","f7ac47","394052","666674","c4844a"][i])
				quad(prev[j],prev[k],p[k],p[j],shade(tint,j))
			if i==0:tri(Vector3.ZERO,p[k],p[j],Color("353847"))
			if i==7:tri(Vector3(-1.51,12.69,0),p[j],p[k],Color("565360"))
		prev=p
	crystal(Vector3(-1.2,10.7,.12),Vector3(4.4,10.56,1.),3.8,"be6e30","ffeb97")
	crystal(Vector3(.5,11.83,.56),Vector3(7.79,4.55,-.57),2.07,"d0753e","ffecaa")
	crystal(Vector3(-3.69,11.14,-.94),Vector3(-4.77,6.29,-1.08),2.32,"a76749","ffb967")
	if enhanced:
		cord([Vector3(-5,5,5.99),Vector3(-3.5,6.5,7.),Vector3(-.84,4.22,7.5),Vector3(2.13,7.13,6.88),Vector3(6.43,6.35,5.36)],.23,"ffcb73",.79,4)


# Living Genesis · the shop shares only these six baked silhouette cases.
# No garden resources, deferred scenes or registrations in the title.
func amg_dawn_corolla()->void:
	# Two nodding stems in a footed tea-glaze vase, with asymmetric fan flowers.
	lathe(Vector3.ZERO,[[0,4.46,3.98,"37604c"],[.78,4.88,4.37,"e6b968"],[1.16,4.28,4.05,"3d6559"],[4.2,5.25,4.67,"759870"],[6.1,3.03,2.77,"4c7366"],[7.06,2.94,2.74,"e4b565"],[7.46,3.55,3.1,"395846"]],10,.17)
	for i:int in 2:
		var s:=1.-2.*i
		var bud:=Vector3(s*(3.45+i*1.6),17.84-4.18*i,.1+1.6*i)
		cord([Vector3(s,6.6,0),Vector3(-.32*s,11.,.2),bud+Vector3(-1.6*s,.4,-1.55),bud],.39,"518160",.75,4)
		leaf(Vector3(0,7.12,.13),Vector3(s*(9.05-2.1*i),10.75+5.4*i,-2.),1.81,"5e9d76",1.24,"bdd383" if enhanced else "")
		for j:int in 7:
			var r:=5.33-.96*i+.57*sin(j*2.7)
			var ang:=TAU*j/7.+.48*i+.23
			var tip:=bud+Vector3(sin(ang)*r,cos(ang)*r,-1.38+1.25*sin(2.12*j))
			leaf(bud,tip,1.36-.18*i,["e36b57","f78f6c","faaf7f"][j%3],.93,"ffd798" if enhanced and j%2==0 else "")
		pebble(bud+Vector3.BACK*.51,Vector3(1.48,1.49,.96),"ffce66",9)
		if enhanced:
			for z:int in 6:
				diamond(bud+Vector3(.92*sin(z*1.047),.94*cos(z*1.047),1.22),.21,.32,"fcf1bc")

func amg_copal_pod()->void:
	# An eight-lobed bronze husk cupping a honey pearl and folded green calyx.
	lathe(Vector3.ZERO,[[0,4.36,3.82,"644327"],[1.45,7.25,6.15,"9c5122"],[5.1,9.25,7.63,"b95922"],[11.7,8.48,7.06,"cf762d"],[15.33,4.28,3.45,"e29946"],[16.21,2.13,1.75,"f2c570"]],11,.13,true)
	for j:int in 8:
		var ang:=.34+TAU*j/8.
		var path:Array=[]
		for level:Array in [[4.23,0.44],[8.93,3.92],[9.67,8.45],[8.86,11.86],[5.49,15.28],[2.12,16.98]]:
			var phi:float=ang+.024*level[1]
			path.append(Vector3(sin(phi)*level[0],level[1],cos(phi)*level[0]*.85))
		cord(path,.63,["f5aa53","f2be69","e3933c"][j%3],.63,5)
		var d:=Vector3(sin(ang),0,cos(ang))
		leaf(Vector3(0,15.6,0),d*6.+Vector3.UP*(18.1+sin(2.7*j)),1.44,["4d8761","759958","8aac65"][j%3],.9)
		if enhanced:diamond(path[3]+d*.18,.69,.97,"ffe198")
	pebble(Vector3(.12,17.92,.1),Vector3(2.16,2.91,2.13),"ffd282",10)
	cord([Vector3(.1,19.,.3),Vector3(-.1,21.08,0.),Vector3(1.37,22.64,.42)],.58,"635134",.59)

func amg_sun_rosette()->void:
	# Counter-turning rims of curled petals, a pottery plinth with three feet.
	lathe(Vector3.ZERO,[[.25,4.82,4.67,"2a5049"],[1.32,5.84,5.58,"e3b260"],[2.62,5.22,5.14,"30665c"],[6.2,7.53,7.1,"398576"],[7.3,7.94,7.46,"b3c58e"],[7.91,8.1,7.59,"e1ac58"],[8.31,7.88,7.38,"664d37"]],11,.11)
	var hub:=Vector3(0,8.15,.0)
	for row:int in 2:
		for j:int in 9-row*3:
			var phi:=j*TAU/(9.-row*3.)+.66*row
			var d:=Vector3(sin(phi),0,cos(phi))
			var lateral:=Vector3(d.z,0,-d.x)
			var prev:=PackedVector3Array()
			for k:int in range(8 if enhanced else 5):
				var t:=float(k)/(7. if enhanced else 4.)
				var cen:=hub+d*((11.8-5.22*row)*t+.79)+lateral*sin(t*PI)*(.94-2.5*row)+Vector3.UP*((6.5+5.14*row)*t+2.36*sin(t*PI))
				var w:=maxf(.09,sin(t*PI)*2.87)
				var band:=PackedVector3Array([cen-lateral*w,cen+Vector3.UP*w*.35,cen+lateral*w])
				if k>0:
					var hue:=Color(["e89836","ffb844","f9d570"][j%3]).lightened(.17*t+.05*row)
					for u:int in 2:
						quad(prev[u],prev[u+1],band[u+1],band[u],hue if u else hue.darkened(.09))
						quad(band[u],band[u+1],prev[u+1],prev[u],hue.darkened(.24))
				prev=band
			if enhanced:diamond(prev[1],.28,.53,"ffeba1")
	pebble(hub+Vector3.UP*7.,Vector3(3.21,5.,3.2),"cd772b",10)
	if enhanced:
		for j:int in 9:
			var az:=.51+TAU*j/9.
			diamond(Vector3(6.88*sin(az),5.26,6.5*cos(az)),.47,.85,"ffdd95")

func amg_lily_silk()->void:
	# A bent spindle with actual curling, two-sided ribbons wrapped around it.
	foot(6.9,5.36,"463f59","c49b66")
	cord([Vector3(0,2.6,.1),Vector3(-2.18,7.8,0),Vector3(1.77,14.4,-1.),Vector3(.03,20.72,0)],1.43,"877b99",.83,6)
	for j:int in 3:
		var prev:=PackedVector3Array()
		var n:=37 if enhanced else 17
		for i:int in n:
			var t:=float(i)/(n-1)
			var az:=TAU*(t*1.58+j/3.)+.45
			var r:=4.32+2.21*sin(t*PI)+.81*cos(t*TAU*1.9)
			var v:=Vector3(sin(az),0,cos(az))
			var center:=Vector3(-1.56*sin(t*TAU),3.12+16.9*t,.0)+v*r
			var stretch:=Vector3(0,1.13+sin(t*PI)*.91,.34)
			var cur:=PackedVector3Array([center-stretch,center+v*.63,center+stretch])
			if i:
				for u:int in 2:
					var c:=Color(["98d8da","9d9ede","b2ebe9"][j]).lightened(.08*sin(4.5*az)+.07*u)
					quad(prev[u],cur[u],cur[u+1],prev[u+1],c)
					quad(prev[u+1],cur[u+1],cur[u],prev[u],c.darkened(.26))
			prev=cur
	lathe(Vector3(0,19.5,0),[[0.,5.72,5.37,"433c60"],[.8,6.18,5.91,"dbbf82"],[1.47,5.46,5.03,"605680"]],10,.18)
	for i:int in 5:
		var phi:=TAU*i/5.+.13
		leaf(Vector3(.0,20.92,.0),Vector3(sin(phi)*5.1,23.1+1.21*sin(phi*2.2),cos(phi)*4.9),1.3,"aad9e7",1.13,"e5fcfa" if enhanced else "")
	diamond(Vector3(0,22.,0),1.73,2.57,"bbf4fe")

func amg_amber_cameo()->void:
	foot(8.67,4.24,"473e36","bb854d")
	var o:=Vector3(0,12.41,0)
	pebble(o,Vector3(8.38,10.43,3.37),"c8822c",14)
	hoop(o,8.26,10.32,.81,"976035")
	hoop(o+Vector3.BACK*1.97,7.39,9.05,.44,"f1c47b")
	var vein:=o+Vector3(-3.56,-6.27,2.51)
	var head:=o+Vector3(3.89,6.51,2.25)
	leaf(vein,head,3.51,"ffe29f",1.6,"e59b52")
	for j:int in 4:
		var p:=vein.lerp(head,.19+.16*j)+Vector3.BACK*1.67
		cord([p,p+Vector3(-2.,.38,-.31),p+Vector3(-2.82,1.,-.7)],.16,"f2b66c",.28,4)
		if enhanced:cord([p,p+Vector3(1.86,-1.18,-.21),p+Vector3(3.36,-.92,-.75)],.14,"fff5c1",.29,4)
	diamond(o+Vector3(4.38,-4.41,3.19),1.23,2.04,"ffcf5d")
	if enhanced:
		for j:int in 12:
			var t:=TAU*j/12.
			diamond(o+Vector3(8.12*cos(t),10.29*sin(t),.51),.52,.62,"ffde86")

func amg_cascade_heart()->void:
	# Facets attend the notch in the crown as well as the pointed lower end.
	foot(7.85,4.71,"35564c","ba975c")
	var o:=Vector3(0,12.45,.0)
	var n:=32 if enhanced else 16
	var prev:=PackedVector3Array()
	for i:int in range(n+1):
		var t:=i*TAU/n
		var head:=Vector3(10.73*pow(sin(t),3.),.676*(13.*cos(t)-5.*cos(2.*t)-2.*cos(3.*t)-cos(4.*t))+1.64,.0)
		var ring_pts:=PackedVector3Array([o+head*.39-Vector3.BACK*4.96,o+head*.88-Vector3.BACK*2.81,o+head,o+head*.87+Vector3.BACK*2.48,o+head*.46+Vector3.BACK*4.91])
		if i:
			for j:int in 4:
				var tint:=["8c482f","b4642c","d77b29","ecad3f"][j] as String
				quad(prev[j],prev[j+1],ring_pts[j+1],ring_pts[j],shade(Color(tint),i))
			tri(o-Vector3.BACK*5.36,prev[0],ring_pts[0],Color("8a5329"))
			tri(o+Vector3.BACK*5.59,ring_pts[4],prev[4],shade(Color("ffbf5d"),i))
		prev=ring_pts
	for side:float in [-1.,1.]:
		cord([Vector3(side*3.86,2.22,0),Vector3(side*6.37,5.11,0),Vector3(side*9.56,8.9,.26),Vector3(side*10.47,13.63,.37)],.81,"529985",.31)
	var core:=o+Vector3(0,1.19,5.58)
	for i:int in 5:
		var t:=TAU*i/5.
		var ray:=Vector3(sin(t),cos(t),-.09)
		leaf(core,core+ray*4.68,1.18,"fff0a5",.65)
		if enhanced:diamond(core+ray*5.1,.35,.67,"fffbd5")
	pebble(core,Vector3(1.21,1.21,.96),"ce7737",8)
