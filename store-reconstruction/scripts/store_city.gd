extends RefCounted

# Portovaya, opposite No. 7. All geometry is in shop coordinates, outside
# the shop shell. No callbacks, lights, physics objects or changes to the RNG.
# A shop reload only attaches the cached ArrayMeshes, not the construction kit.
static var _rows: Dictionary = {}

static func apply(_app, level: Node3D, _shop, q: int) -> void:
	if not is_instance_valid(level) or level.has_node("ExteriorBayfrontCity"):
		return
	var city := Node3D.new()
	city.name = "ExteriorBayfrontCity"
	city.set_meta(&"street_paths", {
		&"traffic_east": Vector3(1., -.08, 8.78),
		&"traffic_west": Vector3(-1., -.08, 7.12),
		&"pedestrian": Vector3(1., .025, 11.65),
		&"extent": Vector2(-37., 42.)
	})
	level.add_child(city)
	var detailed := q > 0
	if not _rows.has(detailed):
		var builder := Quarter.new()
		_rows[detailed] = builder.build(detailed)
	var batches: Dictionary = _rows[detailed]
	for key in batches:
		var section := MeshInstance3D.new()
		section.name = key
		section.mesh = batches[key]
		section.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		city.add_child(section)

class Quarter:
	static var _surfaces: Dictionary = {}
	# Small repeating, mipmapped material maps in metres, not pictures of scenery.
	# They only represent surface grain, joints and the tones of individual bricks.
	static func surface(kind: String) -> StandardMaterial3D:
		if _surfaces.has(kind):
			return _surfaces[kind]
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if kind != "":
			var rng := RandomNumberGenerator.new()
			rng.seed = 73819
			var grid := 128 if kind == "stone" or kind == "brick" else 64
			var texels := PackedByteArray()
			texels.resize(grid * grid)
			var pavement := kind == "stone"
			var masonry := kind == "brick"
			var pitch := 32 if pavement else 16
			var tones := PackedFloat32Array()
			for i in 64:
				tones.append(rng.randf_range(.88,1.0))
			var grain := .118 if kind == "tarmac" else .053
			for y in grid:
				var row := floori(y * 2. / pitch)
				for x in grid:
					var light := 1.
					if pavement or masonry:
						var dx := x + (row % 2) * (pitch >> 1)
						light = tones[(row * 8 + int(dx / pitch)) % 64]
						if dx % pitch == 0 or y % (pitch >> 1) == 0:
							light = .71 if pavement else .76
						elif dx % pitch == 1 or y % (pitch >> 1) == 1:
							light = 1.
					texels[y*grid+x] = int((light - rng.randf() * grain) * 255.)
			var texture := Image.create_from_data(grid,grid,false,Image.FORMAT_L8,texels)
			texture.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(texture)
		_surfaces[kind] = mat
		return mat

	const DARK := Color("213139")
	const IVORY := Color("ffe6be")
	const STONE := Color("d3b99a")
	const METAL := Color("23393e")
	const INK := Color("16282f")
	const BRASS := Color("d19a54")
	const AMBER := Color("ffcb73")
	const GLASS := Color("477d8c")
	const WALK := .025
	const ASPHALT := -.08
	const BAYS := [-12.,16.,30.]
	var richer := false
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var result := {}
	var rng := RandomNumberGenerator.new()

	func build(high: bool) -> Dictionary:
		richer = high
		rng.seed = 938755
		_road()
		_roofs_on_horizon()
		_avenue()
		_furniture()
		return result

	func _flush(key: String, kind := "", scale := 1., flat := false) -> void:
		if verts.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = colors
		if kind != "":
			uvs.resize(verts.size())
			for i in verts.size():
				var p := verts[i]
				uvs[i] = Vector2(p.x, p.z) / scale if flat else Vector2(p.x + p.z, p.y) / scale
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0,surface(kind))
		mesh.resource_name = key
		result[key] = mesh
		verts = PackedVector3Array()
		colors = PackedColorArray()
		uvs = PackedVector2Array()

	func _tri(a: Vector3,b: Vector3,c: Vector3,tone: Color) -> void:
		verts.append(a)
		verts.append(b)
		verts.append(c)
		colors.append(tone)
		colors.append(tone)
		colors.append(tone)

	func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,top:=Color.TRANSPARENT) -> void:
		if top.a == 0.:
			top = tone
		verts.append(a)
		verts.append(b)
		verts.append(c)
		verts.append(a)
		verts.append(c)
		verts.append(d)
		colors.append(tone)
		colors.append(tone)
		colors.append(top)
		colors.append(tone)
		colors.append(top)
		colors.append(top)

	# Horizontal planes and inset details. The camera can only view the street
	# from the south; omit back faces and bake soft directional occlusion here.
	func _ground(x: float, y: float, z: float, w: float, d: float, c: Color, end:=Color.TRANSPARENT) -> void:
		var a := Vector3(x-w*.5,y,z-d*.5)
		var dx := Vector3.RIGHT*w
		var dz := Vector3.BACK*d
		_quad(a,a+dx,a+dx+dz,a+dz,c,end)

	func _face(x: float, y: float, z: float, w: float, h: float, c: Color, top:=Color.TRANSPARENT) -> void:
		var a := Vector3(x-w*.5,y-h*.5,z)
		var dx := Vector3.RIGHT*w
		var dy := Vector3.UP*h
		_quad(a,a+dx,a+dx+dy,a+dy,c,top)

	func _solid(x: float, y: float, z: float, w: float, h: float, d: float, c: Color, top:=Color.TRANSPARENT) -> void:
		_face(x,y,z-d*.5,w,h,c,top)
		var tilt := top if top.a > 0. else c
		for s in [-1.,1.]:
			var p := Vector3(x+s*w*.5,y-h*.5,z-d*.5)
			var dz := Vector3.BACK*d
			var dy := Vector3.UP*h
			var shade := .21 if s > 0. else .055
			_quad(p,p+dz,p+dz+dy,p+dy,c.darkened(shade),tilt.darkened(shade))
		if y - h*.5 >= 1.45:
			_ground(x,y-h*.5,z,w,d,c.darkened(.37))
		if y + h*.5 <= 1.84:
			_ground(x,y+h*.5,z,w,d,tilt.lightened(.11))

	func _ring(x: float, y: float, z: float, w: float, h: float, c: Color, n:=10) -> void:
		var p := Vector3(x,y,z)
		var last := p+Vector3(w,0,0)
		for j in range(1,n+1):
			var a := TAU*j/n
			var v := p+Vector3(cos(a)*w,sin(a)*h,0)
			_tri(p,last,v,c)
			last = v

	func _stroke(a: Vector3, b: Vector3, w: float, c: Color) -> void:
		var t := Vector3(a.y-b.y,b.x-a.x,0).normalized()*w*.5
		_quad(a-t,a+t,b+t,b-t,c)

	func _road() -> void:
		# Two 1.66 m centre trajectories for the scaled traffic. Only the
		# far curb steps back at lay-bys: the walking line stays continuous.
		_ground(3.,ASPHALT,8.48,106.,5.72,Color("3d454d"),Color("73717a"))
		_flush("RoadSurface","tarmac",2.4,true)
		_ground(3.,WALK,4.617,106.,2.46,Color("9d9392"),Color("edd7b8"))
		_face(3.,.004,3.387,106.,.041,Color("7c7464"))
		_ground(3.,WALK,15.35,106.,8.10,Color("dec8ae"),Color("8a7781"))
		var last := -50.
		for bay in [-12.,16.,30.,58.5]:
			var end: float = bay-2.5
			_ground((last+end)*.5,WALK,10.775,end-last,1.05,Color("edd4b3"),Color("dec8ae"))
			last = bay+2.5
		_flush("Promenade","stone",3.1,true)
		_ground(3.,-.075,5.988,106.,.26,Color("343d40"),Color("505255"))
		_ground(3.,-.064,6.17,105.,.049,Color("d9cdb6"))
		for i in range(-15,18):
			_ground(3.12*i,-.064,7.95,1.42,.09,Color("eae2ca"))
		for i in range(-45,51):
			var curb := 10.25
			for bay in BAYS:
				if absf(i-bay)<2.5:
					curb = 11.3
			for entry in [[5.81,Color("d3be9c")],[curb,Color("f1debe")]]:
				_solid(i,-.024,entry[0],.988,.128,.145,entry[1].darkened(.32),entry[1])
		for bay in BAYS:
			for side in [-1.,1.]:
				_solid(bay+side*2.50,-.024,10.775,.114,.128,1.04,STONE)
				_ground(bay+side*2.32,-.065,10.47,.05,1.30,IVORY)
			_ground(bay,-.068,9.82,4.66,.044,STONE)
		for x in [-5.5,23.5]:
			for j in 7:
				_ground(x,-.063,6.5+j*.48,1.85,.245,Color("eee3cf") if j%2==0 else Color("f6c26c"))
		for x in [-3.6,4.3,12.5,21.6]:
			_ground(x,-.064,6.00,.68,.221,INK)
			for k in 9:
				_ground(x-.28+.07*k,-.061,6.00,.025,.196,Color("747979"))
		_flush("CurbsDrainsAndCrossings")

	func _spire(x: float, z: float, height: float, radius: float, roof: Color) -> void:
		var low := Vector3(x,height,z)
		var prev := low + Vector3.RIGHT*radius
		for i in range(1,9):
			var a := i*TAU/8.
			var tip := low + Vector3.UP*radius*2.15
			var edge := low+Vector3(cos(a),0.,sin(a))*radius
			_tri(prev,edge,tip,roof.darkened(.13+.12*cos(a)))
			prev = edge
		_solid(x,height+radius*2.25,z,.073,radius*.73,.073,BRASS)
		_ring(x,height+radius*2.59,z-.05,.137,.137,AMBER,7)

	func _roofs_on_horizon() -> void:
		# The side lane opens to a real second street, then a smaller port
		# district and a clock tower; two more blocks cap both road ends.
		_ground(3.,.004,36.,106.,40.,Color("b1a294"),Color("ccd2c4"))
		for i in range(-10,11):
			var x := i*5.6
			var z := rng.randf_range(42.,53.)
			var h := rng.randf_range(7.,16.)
			var tone := Color("9bb2b8").lerp(Color("e6c6b3"),rng.randf())
			_solid(x,h*.5,z,6.,h,7.,tone.darkened(.18),tone)
			_solid(x,h,z,6.3,.22,7.3,Color("798d9a"))
			if i % 4 == 0:
				_spire(x,z,h+.1,2.4,Color("738d96"))
		for i in range(-7,8):
			var x := i*7.1 - 2.4
			var z := rng.randf_range(23.,28.)
			var h := rng.randf_range(6.,12.)
			var tone := Color("9aafb3").lerp(Color("ecbaa0"),rng.randf())
			_solid(x,h*.5,z+3.,7.14,h,6.,tone.darkened(.21),tone)
			_roof(x,z,h,7.1,Color("747988") if i%2 else Color("99685d"),i%3==0,false)
			for k in 3:
				for j in 3:
					_face(x+(k-1)*1.99,h-1.25-j*2.4,z-.04,1.,1.4,Color("465a6a"),Color("91a3a9"))
		for x in [-45.,49.]:
			_solid(x,4.55,10.6,5.,9.2,14.2,Color("897a71"),Color("d4b28f"))
			_solid(x,9.1,10.6,5.3,.3,14.2,Color("48515e"))
			for dx in [-1.,1.]:
				for i in 6:
					for k in 3:
						_solid(x+dx*2.57,1.35+k*2.86,4.5+i*2.16,.19,1.7,1.15,Color("3c5464"))
		var tx := 1.12
		var tz := 30.
		_solid(tx,8.,tz,4.4,16.,4.4,Color("87736c"),Color("f7c68c"))
		for y in [10.6,13.,15.96]:
			_solid(tx,y,tz,4.69,.2,4.7,Color("ffe1b3"))
		_ring(tx,14.48,tz-2.27,1.27,1.27,Color("3a4958"),20)
		_ring(tx,14.48,tz-2.29,1.05,1.05,Color("ffe8a4"),20)
		var hub := Vector3(tx,14.48,tz-2.33)
		_stroke(hub,hub+Vector3(-.72,.38,0),.089,INK)
		_stroke(hub,hub+Vector3(.32,.43,0),.12,INK)
		_spire(tx,tz,16.,3.23,Color("407876"))
		_flush("SecondStreetAndHarbour")

	func _roof(x: float,z: float,y: float,w: float,slate: Color,gable: bool,detail: bool) -> void:
		var lo := x-w*.5-.13
		var hi := x+w*.5+.13
		var f := z-.26
		var rear := z+5.9
		var top := y+(2.32 if gable else 1.72)
		var a := Vector3(lo,y,f)
		var b := Vector3(hi,y,f)
		if gable:
			var ridge := Vector3(x,top,f)
			var dz := Vector3.BACK*(rear-f)
			_tri(a,b,ridge,slate.darkened(.13))
			_quad(a,a+dz,ridge+dz,ridge,slate)
			_quad(b,b+dz,ridge+dz,ridge,slate.darkened(.18))
			if detail:
				_stroke(a+Vector3.FORWARD*.045,ridge+Vector3.FORWARD*.045,.155,IVORY)
				_stroke(b+Vector3.FORWARD*.045,ridge+Vector3.FORWARD*.045,.155,IVORY)
				_ring(x,y+.91,f-.035,.5,.5,IVORY,12)
				_ring(x,y+.91,f-.077,.37,.37,DARK,12)
				_face(x,y+.91,f-.104,.67,.052,STONE)
				_face(x,y+.91,f-.111,.052,.67,STONE)
		else:
			var ridge_l := Vector3(lo+.86,top,z+2.6)
			var ridge_r := Vector3(hi-.86,top,z+2.6)
			var ar := Vector3(lo,y,rear)
			var br := Vector3(hi,y,rear)
			_quad(a,b,ridge_r,ridge_l,slate.darkened(.33),slate)
			_tri(a,ar,ridge_l,slate.lightened(.08))
			_tri(b,br,ridge_r,slate.darkened(.26))
			if detail:
				for s in [-1.,1.]:
					var cx: float = x+s*w*.235
					_solid(cx,y+.57,z+1.09,1.05,1.,1.82,Color("dbc298"))
					_face(cx,y+.56,z+.15,.77,.75,INK,GLASS)
					_face(cx,y+.56,z+.13,.054,.75,STONE)
					var dl := Vector3(cx-.666,y+1.013,z+.095)
					var dr := Vector3(cx+.666,y+1.013,z+.095)
					var peak := Vector3(cx,y+1.438,z+.095)
					var depth := Vector3.BACK*2.045
					_tri(dl,dr,peak,slate.darkened(.35))
					_quad(dl,dl+depth,peak+depth,peak,slate)
					_quad(dr,dr+depth,peak+depth,peak,slate.darkened(.13))
					_ground(cx,y+1.013,z+1.121,1.332,2.053,slate.darkened(.31))
				for i in range(1,10):
					var t := i*.1
					var p := a.lerp(ridge_l,t)
					var r := b.lerp(ridge_r,t)
					_quad(p,r,r+Vector3.UP*.021,p+Vector3.UP*.021,slate.lightened(.055))
		if detail:
			_solid(x+w*.29,y+1.18,z+3.03,.63,2.42,.78,Color("985541"))
			_solid(x+w*.29,y+2.39,z+3.03,.79,.158,.9,Color("c48666"))

	func _avenue() -> void:
		# Outer ranges use only architectural silhouettes and window recesses.
		# Every close house gets its own span, floor heights, palette and shop.
		for i in range(-6,7):
			if i >= -2 and i <= 3:
				continue
			var x := i*6.86 + .1
			var z := 13.65 + float(posmod(i,3))*.45
			var h := 7.6+float(posmod(i+1,3))*1.29
			var c := Color("c17f69").lerp(Color("f4d2a1"),rng.randf())
			_solid(x,h*.5,z+2.9,6.87,h,5.8,c.darkened(.27),c)
			_roof(x,z,h,6.87,Color("4e6570"),i%2==0,false)
			_solid(x,2.96,z-.13,6.89,.25,.42,STONE)
			for k in 3:
				for j in 3:
					var cy := 1.39 if j == 0 else h-1.48-(j-1)*2.59
					var cx := x+(k-1)*2.05
					_face(cx,cy,z-.06,1.46,1.94,Color("f6dcad"))
					_face(cx,cy,z-.085,1.25,1.71,METAL,GLASS)
					_face(cx,cy,z-.099,.06,1.71,STONE)
		_flush("QuaysideWings","plaster",1.94)
		# x, frontage width, offset, eave height, stories above shop,
		# facade, painted wood, roofing, canvas, gable, shop name, brick.
		var houses := [
			[-14.64,4.92,13.91,8.35,2,"e9b172","4b3637","576773","a7453a",true,"",false],
			[-9.71,4.94,13.51,6.32,1,"87aaa7","254d52","9d5740","206b63",false,"ЧАЙ",false],
			[-4.08,6.32,13.77,9.05,2,"cd704f","174d49","414e60","207965",true,"КНИГИ",true],
			[5.98,6.54,13.47,6.54,1,"ffdc99","66352d","a44a3a","cd4131",false,"КОФЕ",false],
			[12.10,5.70,13.97,9.42,2,"74a9aa","254957","374957","dd9547",true,"ЦВЕТЫ",false],
			[18.12,6.34,13.53,8.59,2,"ce8168","443045","34716d","783e62",false,"ХЛЕБ",true],
			[23.88,5.18,13.88,6.4,1,"eac398","235761","aa6249","23837c",true,"",false]
		]
		for brick in [false,true]:
			for h in houses:
				if h[11] != brick:
					continue
				var c := Color(h[5])
				_solid(h[0],h[3]*.5,h[2]+2.9,h[1],h[3],5.8,c.darkened(.22),c)
			if brick:
				_flush("FiredBrick","brick",2.4)
			else:
				_flush("LimewashedHouses","plaster",1.67)
		for h in houses:
			var x: float = h[0]
			var w: float = h[1]
			var z: float = h[2]
			var eave: float = h[3]
			var fine: bool = h[10] != ""
			var wood := Color(h[6])
			var roof := Color(h[7])
			var climber := Color(h[8])
			_roof(x,z,eave,w,roof,h[9],fine)
			_solid(x,eave-.11,z-.083,w+.12,.21,.34,STONE,IVORY)
			_face(x,eave-.32,z-.013,w,.24,Color(h[5]).darkened(.13),Color(h[5]).darkened(.48))
			_solid(x,3.27,z-.105,w+.04,.13,.43,STONE,IVORY)
			_solid(x,3.113,z-.09,w,.17,.23,wood.darkened(.24),wood)
			if fine:
				for sign in [-1.,1.]:
					var px: float = x+sign*(w*.5-.15)
					_solid(px,(eave+3.29)*.5,z-.058,.208,eave-3.29,.16,STONE,IVORY)
					var count := int((eave-3.26)/.47)
					for i in count:
						_face(px,3.51+.47*i,z-.151,.208,.023,Color("9b7a60"))
			var stride: float = (eave-3.22)/h[4]
			for f in int(h[4]):
				var y := 3.19+stride*(f+.5)
				var windows := 3 if w >= 5.35 else 2
				var span := (w-.46)/windows
				for j in windows:
					var cx := x+(j+.5-.5*windows)*span
					_window(cx,y,z,1.17,stride*.61,wood, bool(h[9]) or h[10]=="КОФЕ", fine, f+j)
				if f == 0 and fine:
					_balcony(x,y-stride*.33,z,w*(.5 if w>5.9 else .72),wood,h[10]=="ЦВЕТЫ")
			_storefront(x,z,w,wood,climber,h[10])
		# Two exposed end walls on Clock Court are visible obliquely from
		# opposite ends of the player's shop. Their openings turn the corner.
		for court in [[2.71,-1.,13.47,2],[-.92,1.,13.77,3]]:
			var fx: float = court[0]
			var off: float = court[1]
			var start: float = court[2]
			for i in 3:
				var pz := start+1.00+1.83*i
				for f in int(court[3]):
					var py := 1.53+f*2.844
					_solid(fx+off*.035,py,pz,.081,1.874,1.215,Color("d4b68b"),IVORY)
					_solid(fx+off*.084,py,pz,.072,1.703,1.071,INK,GLASS)
					_solid(fx+off*.133,py,pz,.028,1.72,.046,IVORY)
					_solid(fx+off*.134,py+.317,pz,.028,.052,1.091,IVORY)
					_solid(fx+off*.145,py-.906,pz,.276,.117,1.36,STONE)
		# Inset double door at the end of the lane.
		_solid(1.,1.911,22.4,3.,3.84,.92,Color("495954"))
		_face(1.,1.51,21.92,1.991,2.953,Color("232d34"),Color("7d9ba4"))
		_face(1.,1.48,21.89,.063,2.94,BRASS)
		_solid(1.,3.26,21.812,3.35,.182,.71,BRASS,IVORY)
		_flush("FrontageJoineryAndBalconies")

	func _window(x: float, y: float, z: float, w: float, h: float, trim: Color, arched: bool, detail: bool, phase: int) -> void:
		var lit := (phase+floori(x))%4 == 0
		var deep := Color("99664d") if lit else Color("203447")
		var glint := Color("ffcd75") if lit else Color("6b9eb2")
		var frame := Color("ffe9c3")
		_face(x,y,z-.03,w+.21,h+.24,frame)
		_face(x,y,z-.053,w+.07,h+.07,trim.darkened(.29))
		_face(x,y,z-.068,w-.05,h-.04,deep,glint)
		if arched and detail:
			var a := y+h*.45
			var prev := Vector3(x+w*.58,a,z-.084)
			var inner := Vector3(x+w*.473,a,z-.088)
			for i in range(1,9):
				var t := i*PI/8.
				var p := Vector3(x+w*.58*cos(t),a+.43*sin(t),z-.084)
				var inset := Vector3(x+w*.473*cos(t),a+.32*sin(t),z-.088)
				_quad(prev,p,inset,inner,STONE if i%2 else IVORY)
				_tri(Vector3(x,a,z-.087),inset,inner,GLASS)
				prev = p
				inner = inset
			_face(x,a,z-.101,w*.978,.054,frame)
		if detail:
			# One edge catches reflected sky, a cream curtain hangs opposite.
			var side := 1. if phase%2 == 0 else -1.
			var a := Vector3(x+side*(w*.5-.028),y-h*.49,z-.081)
			var b := a+Vector3.UP*h*.968
			_quad(a,a-Vector3.RIGHT*side*.084,b-Vector3.RIGHT*side*.238,b,deep.lightened(.14),glint.lightened(.58))
			_solid(x,y-h*.5-.057,z-.14,w+.35,.126,.31,Color("b09479"),IVORY)
			if not arched:
				_solid(x,y+h*.5+.09,z-.098,w+.33,.139,.24,STONE,IVORY)
		_face(x,y,z-.102,.053,h,frame)
		_face(x,y+h*.16,z-.107,w,.059,frame)

	func _balcony(x: float, y: float, z: float, w: float, wood: Color, planted: bool) -> void:
		_solid(x,y,z-.481,w+.28,.166,1.012,Color("897461"),STONE)
		for s in [-1.,1.]:
			var end: float = x+s*(w*.5-.08)
			_solid(end,y+.501,z-.55,.043,.86,.05,INK)
			_solid(end,y+.937,z-.536,.058,.068,.86,METAL)
			_solid(end,y+.20,z-.536,.044,.042,.86,METAL)
			_solid(end,y-.214,z-.238,.138,.294,.48,STONE)
		for j in 3:
			_solid(x,y+[.15,.73,.941][j],z-.953,w,.046,.054,METAL)
		for i in 15:
			var px := x+(i/14.-.5)*w
			_face(px,y+.54,z-.979,.029,.79,INK)
			if i%2==1:
				_face(px,y+.807,z-.984,.075,.075,BRASS)
		if planted or richer:
			for i in [-1.,1.]:
				var bx: float = x+w*.267*i
				_solid(bx,y+.817,z-1.071,.863,.221,.245,wood.darkened(.18),Color("cc6743"))
				for k in 6:
					var f := bx-.364+k*.14
					_face(f,y+.977+(k%2)*.034,z-1.125,.173,.16,Color("214c37"),Color("7e9c40"))
					_face(f,y+1.062+(k%2)*.064,z-1.132,.081,.082,Color("ff6a57") if k%3 else AMBER)

	# Small custom stroke lettering. +X projects to the left when viewed from
	# the shop. Coordinates are on a five by seven grid, not Label3D nodes.
	const TYPE := {
		"К":["0006","400346"],
		"Н":["0006","4046","0343"],
		"И":["00064046"],
		"Г":["060040"],
		"О":["103041453616050110"],
		"Ф":["2026","113142443515040211"],
		"Е":["40000646","0333"],
		"Ц":["00054540","4556"],
		"В":["060030414233034334453606"],
		"Т":["0040","2026"],
		"Ы":["00062635342303","4046"],
		"Ч":["00021343","4046"],
		"А":["062046","1434"],
		"Й":["00064046","102130"],
		"Х":["0046","4006"],
		"Л":["06104046"],
		"Б":["4000063645443303"]
	}

	func _nameplate(x: float, z: float, text: String) -> void:
		var pitch := .336
		var h := .243
		for i in text.length():
			var base := Vector3(x+(text.length()*.5-i)*pitch-.079,2.979,z)
			for run in TYPE[text[i]]:
				var last := base
				for j in range(0,run.length(),2):
					var code := int(run.substr(j,2))
					var p := base+Vector3(-float(code/10)*.044,-float(code%10)*h/6.,0.)
					if j > 0:
						_stroke(last,p,.038,IVORY)
					last = p
		for side in [-1.,1.]:
			_face(x+side*(text.length()*.17+.25),2.864,z,.30,.024,BRASS)

	func _storefront(x: float,z: float,w: float,wood: Color,cloth: Color,label: String) -> void:
		var width := (w-1.53)*.5
		_solid(x,1.53,z-.06,w-.12,3.04,.18,wood.darkened(.24),wood)
		_solid(x,.127,z-.31,w-.17,.225,.62,Color("988679"),STONE)
		_solid(x,2.848,z-.179,w-.17,.409,.279,wood.darkened(.47),wood)
		for y in [2.675,3.016]:
			_face(x,y,z-.332,w-.24,.024,BRASS)
		for s in [-1.,1.]:
			var cx: float = x+s*(.607+width*.5)
			_face(cx,1.438,z-.167,width,1.996,Color("1d1b25"),Color("192836"))
			_face(cx,1.79,z-.177,width-.1,1.126,Color("7d4830"),Color("173442"))
			if label!="":
				# Recessed displays and illuminated pendants behind the window
				# frame: a bookcase, a pastry bar, a flower stall and teahouse.
				for k in 2:
					var px: float = cx+(k-.5)*width*.46
					_face(px,2.242,z-.194,.024,.467,BRASS)
					_face(px,1.985,z-.207,.18,.148,Color("ffae4b"),IVORY)
					_face(px,2.069,z-.224,.243,.059,BRASS)
				_face(cx,.817,z-.192,width-.1,.661,wood.darkened(.44),wood)
				for k in 2:
					var yy := .794+k*.37
					_face(cx,yy,z-.228,width,.048,STONE)
					for i in 8:
						var px := cx+width*(i*.106-.369)
						var h := rng.randf_range(.168,.295)
						var item := Color(["d68b48","689383","eec376","b34c37","ceb897"][rng.randi_range(0,4)])
						if label == "КОФЕ" or label == "ХЛЕБ":
							h *= .47
							item = Color("de8742") if i%3 else Color("f6c488")
						if label == "ЦВЕТЫ":
							_face(px,yy+.03+h*.5,z-.242,width*.052,h,Color("f7c195"),Color("387750"))
							_ring(px,yy+h+.03,z-.249,.107,.099,Color("ffa949") if i%2 else Color("e45f59"),6)
						elif label == "КОФЕ" and i%2==1:
							_face(px,yy+.091,z-.242,.141,.129,STONE,IVORY)
							_face(px,yy+.178,z-.244,.181,.031,Color("e27b48"))
						else:
							_face(px,yy+.03+h*.5,z-.242,width*.079,h,item.darkened(.18),item)
			_face(cx,1.457,z-.257,.056,2.13,wood)
			_face(cx,1.830,z-.266,width,.055,wood)
			_solid(cx,.417,z-.224,width+.03,.119,.413,wood.darkened(.11),BRASS)
			for edge in [-.5,.5]:
				_solid(cx+edge*width,1.40,z-.244,.137,2.48,.276,wood.darkened(.3),wood)
				_face(cx+edge*width,1.39,z-.392,.023,2.24,BRASS)
		_face(x,1.362,z-.174,1.081,2.218,INK)
		_face(x,1.462,z-.18,.932,1.753,Color("6d432e"),GLASS)
		_face(x,1.305,z-.197,.054,2.126,wood)
		_face(x,1.865,z-.219,1.021,.067,wood)
		_face(x-.363,1.164,z-.234,.043,.467,BRASS)
		_solid(x,.093,z-.453,1.237,.156,.932,Color("90715e"),STONE)
		if label != "":
			_nameplate(x,z-.345,label)
		# Sloping striped awning and a separate canvas valance, with visible
		# side support braces rather than a box representing an entire canopy.
		if label == "ЧАЙ" or label == "ЦВЕТЫ":
			# Narrow zinc weather hood, projecting fascia and gold studs.
			_solid(x,2.577,z-.509,w-.24,.103,.779,wood,cloth)
			_face(x,2.585,z-.905,w-.24,.024,AMBER)
			for k in 13:
				var pin := x+(k/12.-.5)*(w-.49)
				_face(pin,2.479,z-.812,.048,.077,BRASS)
			return
		var count := 19 if label!="" else 9
		var span := (w-.39)/count
		for i in count:
			var x0 := x+(i-.5*count)*span
			var tint := cloth if i%2==0 else (cloth.lightened(.156) if label=="ХЛЕБ" or label=="" else IVORY)
			var a := Vector3(x0,2.328,z-1.26)
			var b := Vector3(x0,2.66,z-.327)
			_quad(a,a+Vector3.RIGHT*span,b+Vector3.RIGHT*span,b,tint,tint.lightened(.15))
			_face(x0+.5*span,2.258,z-1.261,span,.144,tint.darkened(.28),tint.darkened(.14))
			_tri(a-Vector3.UP*.14,a+Vector3(span*.5,-.203,0),a+Vector3(span,-.14,0),tint.darkened(.29))
		for s in [-1.,1.]:
			var edge: float = x+s*(w*.5-.203)
			_tri(Vector3(edge,2.328,z-1.258),Vector3(edge,2.66,z-.327),Vector3(edge,2.325,z-.327),cloth.darkened(.39))

	func _taper(base: Vector3, top: Vector3, r0: float, r1: float, c: Color, n:=6) -> void:
		var az := (top-base).normalized()
		var right := az.cross(Vector3.BACK).normalized()
		var fore := az.cross(right)
		var prev := right
		for i in range(1,n+1):
			var angle := TAU*i/n
			var d := right*cos(angle)+fore*sin(angle)
			var tint := c.darkened(.13 +.125*d.x)
			_quad(base+prev*r0,base+d*r0,top+d*r1,top+prev*r1,tint,tint.lightened(.064))
			prev = d

	func _shadow(p:Vector3,w:float,d:float,outer:Color,inner:Color) -> void:
		var prev := p+Vector3.RIGHT*w
		for i in range(1,13):
			var a := TAU*i/12.
			var tip := p+Vector3(w*cos(a),0,d*sin(a))
			_tri(prev,tip,p,outer)
			colors[colors.size()-1] = inner
			prev = tip

	func _crown(p:Vector3, r:Vector3, c:Color, n:int) -> void:
		# Offset rings with irregular radii catch warm sun on the upper left.
		var low := p-Vector3.UP*r.y
		var high := p+Vector3(0.,r.y,-.05)
		var prev := p+Vector3(.88*r.x,-.32*r.y,0.)
		var upper := p+Vector3(.73*r.x,.43*r.y,0.)
		for i in range(1,n+1):
			var a := TAU*i/n
			var dx := r.x*cos(a)
			var dz := r.z*sin(a)
			var rim := p+Vector3(dx*rng.randf_range(.8,1.15),r.y*rng.randf_range(-.42,-.16),dz)
			var tip := p+Vector3(dx*rng.randf_range(.58,.94),r.y*rng.randf_range(.34,.67),dz*.76)
			if i==n:
				rim = p+Vector3(.88*r.x,-.32*r.y,0.)
				tip = p+Vector3(.73*r.x,.43*r.y,0.)
			var leaf := c.darkened(.18-.16*cos(a)+rng.randf_range(-.055,.055))
			_tri(low,prev,rim,leaf.darkened(.29))
			_quad(prev,rim,tip,upper,leaf.darkened(.21),leaf)
			_tri(tip,upper,high,leaf.lerp(Color("f4d45a"),.24))
			prev = rim
			upper = tip

	func _tree(x: float,z: float,size: float, tint:Color, full:bool) -> void:
		var p := Vector3(x,WALK,z)
		var bark := Color("755542")
		var fork := p + Vector3(.066,1.79,-.025)*size
		_shadow(p+Vector3(0,.005,0),.82,.38,Color("c4b498"),Color("4b433b"))
		_solid(x,.075,z,.83,.116,.71,Color("867c67"),Color("504a38"))
		_taper(p,fork,.144*size,.071*size,bark)
		for s in [-1.,1.]:
			var end: Vector3 = fork + Vector3(s*.6,.72,s*.15)*size
			_taper(fork-Vector3.UP*.15,end,.076*size,.04*size,bark,5)
		var centre := p+Vector3(0,3.37,0)*size
		_crown(centre,Vector3(1.05,1.35,.96)*size,tint,7)
		var count := (12 if richer else 7) if full else 3
		for i in count:
			var a := TAU*i/count
			var col := tint.lerp(Color("e5bd45"),.037+.083*rng.randf()) if i%2 else tint.darkened(.09)
			var dir := Vector3(cos(a)*.831,rng.randf_range(-.57,.352),.64*sin(a))
			_crown(centre+dir*size,Vector3(.7,.82,.59)*size*rng.randf_range(.68,1.12),col,6 if full else 4)
		if full:
			for i in (38 if richer else 17):
				var t := rng.randf_range(0.,TAU)
				var d := rng.randf_range(.41,1.12)
				var body := centre+Vector3(1.16*d*cos(t),1.3*d*sin(t),-1.026+rng.randf_range(-.11,.22))*size
				var tint2 := tint.lerp(Color("edd570"),rng.randf_range(.14,.41))
				_tri(body,body+Vector3(.17,-.084,-.014),body+Vector3(.233,.065,.016),tint2)

	func _lantern(x: float, z: float) -> void:
		var p := Vector3(x,WALK,z)
		var up := Vector3.UP
		_shadow(p+Vector3(0,.006,0),.32,.224,Color("cdbcab"),Color("554937"))
		_taper(p,p+up*.16,.178,.14,METAL)
		_taper(p+up*.16,p+up*.636,.122,.073,METAL)
		_taper(p+up*.633,p+up*.685,.098,.095,BRASS)
		_taper(p+up*.684,p+up*2.56,.058,.041,METAL)
		_taper(p+up*2.56,p+up*2.68,.057,.243,METAL)
		_taper(p+up*2.677,p+up*2.731,.24,.221,BRASS)
		_taper(p+up*2.728,p+up*3.114,.193,.268,Color("ffda8b"))
		for i in 6:
			var side := Vector3(cos(i*PI/3.),0,sin(i*PI/3.))
			var a := p+up*2.71+side*.198
			var b := p+up*3.126+side*.271
			_stroke(a,b,.024,METAL)
		_taper(p+up*3.11,p+up*3.17,.302,.288,METAL)
		_taper(p+up*3.17,p+up*3.39,.306,.054,Color("416359"))
		_taper(p+up*3.39,p+up*3.53,.061,.014,BRASS)

	func _parked(x:float, paint:Color, wagon:bool) -> void:
		var z := 10.505
		var y := ASPHALT
		_shadow(Vector3(x,y+.005,z),2.24,.816,Color("55555d"),INK)
		# The body is a bevelled cross section extruded along the parking
		# bay. The two rear windows and the raked front screen share no mesh
		# or update path with moving traffic.
		var back := -1.32 if wagon else -.77
		var profile := [
			Vector2(-1.78,.208),Vector2(-1.87,.51),Vector2(-1.69,.738),Vector2(back-.28,.791),
			Vector2(back,1.22),Vector2(back+.217,1.31),Vector2(.317,1.31),Vector2(.491,1.24),
			Vector2(.976,.756),Vector2(1.694,.699),Vector2(1.846,.588),Vector2(1.88,.263)
		]
		var left := Vector3(x,y+.44,z-.674)
		for i in profile.size():
			var a: Vector2 = profile[i]
			var b: Vector2 = profile[(i+1)%profile.size()]
			var va := Vector3(x+a.x,y+a.y,z-.668)
			var vb := Vector3(x+b.x,y+b.y,z-.668)
			var top := paint.lightened(.17)
			if i==3 or i==7:
				top = GLASS
			elif i in [4,5,6]:
				top = IVORY
			elif i==0 or i>=10:
				top = paint.darkened(.3)
			_quad(va,vb,vb+Vector3.BACK*1.336,va+Vector3.BACK*1.336,top)
			_tri(left,va,vb,paint.darkened(.126) if i<2 or i>9 else paint)
		var glass := z-.683
		var split := -.29 if wagon else -.153
		_quad(Vector3(x+back-.182,y+.79,glass),Vector3(x+split-.044,y+.79,glass),Vector3(x+split-.044,y+1.236,glass),Vector3(x+back+.065,y+1.236,glass),INK,GLASS)
		_quad(Vector3(x+split+.028,y+.79,glass),Vector3(x+.811,y+.79,glass),Vector3(x+.391,y+1.236,glass),Vector3(x+split+.028,y+1.236,glass),INK,GLASS)
		_face(x,y+.712,z-.698,3.34,.033,IVORY)
		_face(x+split+.208,y+.598,z-.699,.151,.033,STONE)
		_face(x+split-.372,y+.598,z-.698,.151,.033,STONE)
		_face(x,y+.24,z-.691,3.6,.096,DARK)
		for s in [-1.,1.]:
			var ax: float = x+s*1.131
			_ring(ax,y+.295,z-.708,.32,.316,INK,12)
			_ring(ax,y+.295,z-.718,.184,.18,Color("9faeb0"),10)
			_ring(ax,y+.295,z-.73,.095,.095,DARK,8)
			_solid(x+s*1.789,y+.313,z,.17,.13,1.398,Color("849291"),IVORY)
			_solid(x+s*1.788,y+.585,z-.471,.126,.132,.276,IVORY if s>0 else Color("de372c"))

	func _furniture() -> void:
		_parked(-12.,Color("b84932"),false)
		_parked(16.,Color("327b7e"),true)
		_parked(30.,Color("c49745"),false)
		_flush("CurbsideParking")
		for pole in [[-8.85,5.51],[3.47,5.49],[12.52,5.48],[21.5,5.5],[-2.44,10.73],[8.65,10.78],[20.15,10.72]]:
			_lantern(pole[0],pole[1])
		_flush("BrassLanterns")
		for instance in [
			[-20.4,10.79,.93,"6f9843",false],
			[-7.68,10.78,1.09,"82a747",true],
			[-.62,10.735,.86,"76a046",true],
			[9.93,10.764,1.1,"558e4a",true],
			[19.08,10.76,.947,"c59839",true],
			[25.49,10.77,1.18,"478463",false],
			[36.5,10.77,1.07,"76a045",false],
			[-.634,17.4,1.3,"6a8835",false],
			[3.63,20.86,1.28,"5b8459",false]
		]:
			_tree(instance[0],instance[1],instance[2],Color(instance[3]),instance[4])
		_flush("LindenAvenue")
		# Park benches, clipped foliage and flower boxes stay inside the
		# furnishing band. Never cross the opposite walk at z=11.65.
		for bx in [-3.64,5.35,12.58,21.64]:
			var bench: float = bx
			var z := 10.77
			_shadow(Vector3(bench,WALK+.005,z),1.01,.336,Color("cab594"),Color("6d5f4e"))
			for dx in [-.672,.672]:
				_solid(bench+dx,.234,z,.071,.42,.356,METAL)
				_solid(bench+dx,.664,z+.175,.067,.56,.054,METAL)
			for k in 3:
				_solid(bench,.482,z+(k-1)*.142,1.81,.069,.112,Color("8b513d"),Color("e0a461"))
				_solid(bench,.656+k*.128,z+.186,1.81,.101,.063,Color("8b513d"),Color("d69958"))
		for pos in [[4.39,12.63],[7.54,12.63],[10.61,13.07],[13.41,13.07],[-5.66,12.91],[-2.49,12.91]]:
			var px: float = pos[0]
			var pz: float = pos[1]
			_solid(px,.252,pz,.744,.482,.499,Color("754335"),Color("d77b4e"))
			_solid(px,.456,pz,.813,.086,.588,Color("9d5a39"),Color("e99f62"))
			for k in 4:
				var stem := Vector3(px-.271+.173*k,.601+.093*(k%2),pz)
				_crown(stem,Vector3(.231,.283,.227),Color("589249"),5)
				_ring(stem.x,stem.y+.128,pz-.174,.071,.079,Color("fe9973") if k%2 else Color("faf0b0"),6)
		_flush("BenchesAndPots")
