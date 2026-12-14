extends RefCounted
## The surviving glasshouses of Lumoria. One indexed batch per finish per site,
## no per-frame work. The paving is a thin finish over the terrain, not a second
## physics floor. Only the things you can bump into have collision shapes.

const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const FRONT := 3.48
const HALF := 3.08
const EAVE := 2.73
const CROWN := 2.38
const IRON := Color("244441")
const JADE := Color("397e71")
const MINT := Color("79b299")
const GOLD := Color("e9b65d")
const BRASS := Color("ad7238")
const WOOD := Color("935333")
const WALNUT := Color("563426")
const LIMESTONE := Color("d3c4a0")
const RECESS := Color("49635c")
const SOIL := Color("392b25")
const STONE := [Color("94a793"), Color("a6ab8e"), Color("b8b692"), Color("9faa90"), Color("c4b995")]
const GREENS := [Color("318460"), Color("698f3c"), Color("2c735b"), Color("88ab43"), Color("4d9d64")]
const FLOWERS := [Color("ff9763"), Color("ea7e96"), Color("ffca4e"), Color("da8cc5"), Color("f5e1bb")]
const SITES := [Vector2(-9.5,-24.3), Vector2(9.7,-23.2), Vector2(18.5,-1.8)]
const NAMES := [&"Solarium", &"FernBelvedere", &"LanternBower"]

# Author faces in counter-clockwise order; Godot's front face is clockwise.
class Batch:
	var pts := PackedVector3Array()
	var normals := PackedVector3Array()
	var paint := PackedColorArray()
	var indices := PackedInt32Array()

	func point(p: Vector3, n: Vector3, c: Color) -> void:
		pts.append(p)
		normals.append(n)
		paint.append(c)

	func tri(a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := pts.size()
		point(a, n, tone)
		point(b, n, tone)
		point(c, n, tone)
		indices.append(i)
		indices.append(i+2)
		indices.append(i+1)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Color, gain: float = 1.0) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := pts.size()
		var top := Color(tone.r*gain, tone.g*gain, tone.b*gain, tone.a)
		point(a, n, tone)
		point(b, n, tone)
		point(c, n, top)
		point(d, n, top)
		indices.append(i)
		indices.append(i+2)
		indices.append(i+1)
		indices.append(i)
		indices.append(i+3)
		indices.append(i+2)

	func submit(mesh: ArrayMesh) -> void:
		if pts.is_empty(): return
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = pts
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = paint
		data[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)

# Cache just the indexed geometry, only for the last requested tier. The
# shader instances, texture references and colliders belong to the level.
static var _baked: Array = []
static var _last_q := -1

var q: int
var rng := RandomNumberGenerator.new()
var rock := Batch.new()
var timber := Batch.new()
var metal := Batch.new()
var leaf := Batch.new()
var light := Batch.new()
var glass := Batch.new()
var shapes: Array = []

static func build(root: Node3D, at: Callable, quality: int) -> void:
	if not is_instance_valid(root) or not at.is_valid() or root.has_node("GlasshouseRuins"): return
	quality = clampi(quality, 0, 2)
	var surfaces := load("res://scripts/lum_surface.gd") as GDScript
	var lantern := StandardMaterial3D.new()
	lantern.resource_name = "Honey glass"
	lantern.vertex_color_use_as_albedo = true
	lantern.emission_enabled = true
	lantern.emission = Color("ffce70")
	lantern.emission_energy_multiplier = .73
	lantern.roughness = .33
	var window := StandardMaterial3D.new()
	window.resource_name = "Weathered sea glass"
	window.vertex_color_use_as_albedo = true
	window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	window.cull_mode = BaseMaterial3D.CULL_DISABLED
	window.roughness = .21
	window.metallic_specular = .72
	var finishes := [surfaces.stone(), surfaces.wood(), surfaces.metal(), surfaces.leaf(), lantern]
	if _last_q != quality:
		_baked.clear()
		for k in SITES.size():
			var artist = new()
			_baked.append(artist._make(k, quality))
		_last_q = quality
	var group := Node3D.new()
	group.name = "GlasshouseRuins"
	root.add_child(group)
	for k in SITES.size():
		var p: Vector2 = SITES[k]
		var site := StaticBody3D.new()
		site.name = NAMES[k]
		site.position = at.call(p.x,p.y)
		site.collision_mask = 0
		group.add_child(site)
		var data: Array = _baked[k]
		var model := MeshInstance3D.new()
		model.mesh = data[0]
		model.name = "MasonryAndPlanting"
		for surface in model.mesh.get_surface_count():
			model.set_surface_override_material(surface, finishes[surface])
		if quality == 0: model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		site.add_child(model)
		if data[1] != null:
			var windows := MeshInstance3D.new()
			windows.name = "BrokenGlazing"
			windows.mesh = data[1]
			windows.material_override = window
			windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			site.add_child(windows)
		for pair in data[2]:
			var collider := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = pair[1]
			collider.shape = shape
			collider.position = pair[0]
			site.add_child(collider)

static func quality(_app, root: Node3D, tier: int) -> void:
	var holder := root.get_node_or_null("GlasshouseRuins")
	if not holder: return
	for site in holder.get_children():
		var model := site.get_node("MasonryAndPlanting") as MeshInstance3D
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tier == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _make(site: int, quality: int) -> Array:
	q = quality
	rng.seed = 32955 + site*101
	match site:
		0: _greenhouse()
		1: _terrace()
		2: _garden()
	var solid := ArrayMesh.new()
	solid.resource_name = NAMES[site]
	rock.submit(solid)
	timber.submit(solid)
	metal.submit(solid)
	leaf.submit(solid)
	light.submit(solid)
	var glazing: ArrayMesh
	if not glass.pts.is_empty():
		glazing = ArrayMesh.new()
		glass.submit(glazing)
	return [solid, glazing, shapes]

func _tone(palette: Array) -> Color:
	return palette[rng.randi_range(0, palette.size()-1)]

func _block(p: Vector3, d: Vector3) -> void:
	shapes.append([p, d])

# Extrusion between two oriented square sections; also used for tapered rafters,
# stone voussoirs and flared capitals. X cross Y points along Z.
func _span(m: Batch, a: Vector3, b: Vector3, x: Vector3, y: Vector3, bx: Vector3, by: Vector3, c: Color, ends: bool = true) -> void:
	var a0 := a-x-y
	var a1 := a+x-y
	var a2 := a+x+y
	var a3 := a-x+y
	var b0 := b-bx-by
	var b1 := b+bx-by
	var b2 := b+bx+by
	var b3 := b-bx+by
	m.quad(a0, a1, b1, b0, c)
	m.quad(a1, a2, b2, b1, c)
	m.quad(a2, a3, b3, b2, c)
	m.quad(a3, a0, b0, b3, c)
	if ends:
		m.quad(a3, a2, a1, a0, c)
		m.quad(b0, b1, b2, b3, c)

func _box(m: Batch, p: Vector3, d: Vector3, c: Color, rot: Basis = Basis.IDENTITY) -> void:
	var dx := rot.x*d.x*.5
	var dy := rot.y*d.y*.5
	var dz := rot.z*d.z*.5
	_span(m,p-dz,p+dz,dx,dy,dx,dy,c)

func _bar(m: Batch, a: Vector3, b: Vector3, w: float, h: float, c: Color, ends: bool = true) -> void:
	var along := (b-a).normalized()
	var side := (U if absf(along.y) < .99 else Z).cross(along).normalized()
	var rise := along.cross(side)
	_span(m,a,b,side*w*.5,rise*h*.5,side*w*.5,rise*h*.5,c,ends)

# Closed or open lathed profile around any axis; points are (distance, radius).
func _turn(m: Batch, p: Vector3, axis: Vector3, section: Array, n: int, colors: Array, caps: bool = true) -> void:
	var cross := (Z if absf(axis.z) < .95 else X).cross(axis).normalized()
	var side := axis.cross(cross)
	var prev := cross
	for i in n:
		var t := TAU*float(i+1)/n
		var radial := cross*cos(t)+side*sin(t)
		for j in range(1,section.size()):
			var f: Vector2 = section[j-1]
			var g: Vector2 = section[j]
			var a := p+axis*f.x
			var b := p+axis*g.x
			var c: Color = colors[(j-1)%colors.size()]
			m.quad(a+prev*f.y,a+radial*f.y,b+radial*g.y,b+prev*g.y,c)
		if caps:
			var bot: Vector2 = section[0]
			var top: Vector2 = section[-1]
			var a := p+axis*bot.x
			var b := p+axis*top.x
			m.tri(a,a+radial*bot.y,a+prev*bot.y,colors[0])
			m.tri(b,b+prev*top.y,b+radial*top.y,colors[-1])
		prev = radial

func _ring(m: Batch, p: Vector3, rx: Vector3, ry: Vector3, w: float, deep: float, c: Color, count: int, start: float = 0., end: float = TAU) -> void:
	var normal := rx.cross(ry).normalized()
	var a := rx*cos(start)+ry*sin(start)
	for i in count:
		var t := lerpf(start,end,float(i+1)/count)
		var b := rx*cos(t)+ry*sin(t)
		_span(m,p+a,p+b,normal*deep*.5,a.normalized()*w*.5,normal*deep*.5,b.normalized()*w*.5,c,false)
		a = b

# Chipped corners, a relieved top lip and stained lower faces.
func _ashlar(p: Vector3, d: Vector3, tone: Color, yaw: float = 0., course: float = .04) -> void:
	var r := Basis(U,yaw)
	var dx := r.x*d.x*.5
	var dz := r.z*d.z*.5
	var a := p-U*d.y*.5
	var b := p+U*d.y*.5
	var bevel := minf(course,minf(minf(d.x,d.z)*.13,d.y*.27))
	var c := b-U*bevel
	var tx := dx-r.x*bevel
	var tz := dz-r.z*bevel
	_span(rock,a,c,dx,-dz,dx,-dz,tone.darkened(.13),false)
	_span(rock,c,b,dx,-dz,tx,-tz,tone,false)
	rock.quad(b-tx+tz,b+tx+tz,b+tx-tz,b-tx-tz,tone)

func _pillar(base: Vector3, h: float, width: float, broken: bool = false) -> void:
	_ashlar(base+U*.09,Vector3(width*1.52,.40,width*1.52),RECESS)
	_ashlar(base+U*.37,Vector3(width*1.29,.17,width*1.29),LIMESTONE)
	var count := maxi(1,roundi((h-.7)/.54))
	var step := (h-.68)/count
	for j in count:
		var d := width*rng.randf_range(.975,1.02)
		_ashlar(base+U*(.46+(j+.5)*step),Vector3(d,step-.012,d),_tone(STONE),rng.randf_range(-.031,.031))
	if not broken:
		_ashlar(base+U*(h-.17),Vector3(width*1.22,.13,width*1.22),RECESS)
		_ashlar(base+U*(h-.052),Vector3(width*1.42,.13,width*1.42),LIMESTONE)
		_box(metal,base+U*.52,Vector3(width*1.055,.046,width*1.055),BRASS)
		if h > 1.6:
			var p := base+Z*(width*.52)+U*(h*.5+.086)
			var full := h-1.11
			_box(rock,p,Vector3(width*.48,full,.045),RECESS)
			_box(metal,p+Z*.032,Vector3(.026,full*.83,.028),GOLD)
			for s: int in [-1,1]:
				for i in 2:
					var v := p+Z*.039+U*(full*(i*.21-.18)+s*.06)
					_bar(metal,v,v+U*.119+X*s*width*.16,.024,.044,GOLD)
	else:
		_ashlar(base+U*(h-.163),Vector3(width*.82,.128,width*.71),_tone(STONE),.26)

func _arch(p: Vector3, radius: float, band: float, depth: float, count: int, missing: int = 0) -> void:
	for i in count-missing:
		var a := PI*(i+.017)/count
		var b := PI*(i+.983)/count
		var r := X*cos(a)+U*sin(a)
		var s := X*cos(b)+U*sin(b)
		var key := i == (count-1)/2
		var v := band*(.68 if key else rng.randf_range(.47,.53))
		var z := Z*(depth*.5+(.071 if key else 0.))
		_span(rock,p+r*radius,p+s*radius,z,r*v,z,s*v,LIMESTONE if key else _tone(STONE))
	_ring(metal,p+Z*(depth*.5+.012),X*(radius-band*.40),U*(radius-band*.40),.05,.049,BRASS,count*2,0.,PI*(count-missing)/count)

func _rad(t: float) -> Vector3:
	return X*cos(t)+Z*sin(t)

# Fold along the midrib; a broad shoulder and taper make even silhouettes of
# the leaflets read at the high contrast against sky behind the conservatory.
func _blade(p: Vector3, d: Vector3, side: Vector3, w: float, bow: Vector3, c: Color) -> void:
	var a := p+d*.226+bow*.57
	var b := p+d*.641+bow*.65
	var v := side*w
	var tip := p+d
	leaf.quad(p,a-v*.71,b-v*.83,tip,c.darkened(.17),1.31)
	leaf.quad(p,tip,b+v*.78,a+v*.82,c,1.06)

func _fern(p: Vector3, spread: float, count: int, flower: int = -1) -> void:
	count = maxi(4, roundi(count*(.66 if q==0 else .86)))
	for j in count:
		var axis := _rad(j*2.39+spread*7.)
		var t := float(j)/count
		var c: Color = _tone(GREENS)
		var reach := spread*rng.randf_range(.86,1.03)
		_blade(p,(axis*(.93-t*.64)+U*(.18+t*.84))*reach,axis.cross(U),reach*(.13+.045*t),U*reach*.23,c)
	if flower < 0: return
	var tone: Color = FLOWERS[flower%FLOWERS.size()]
	var tip := p+U*spread*1.07+_rad(spread*12.)*.083
	for v: Vector3 in [X,Z]:
		leaf.quad(p-v*.014,p+v*.014,tip+v*.011,tip-v*.011,Color("477b42"))
	var petals := 5 if q==0 else 6
	var head := tip+U*.101
	for j in petals:
		var dir := _rad(j*TAU/petals)
		var next := _rad((j+1)*TAU/petals)
		var light_tone := tone.lightened(.13 if j%2==1 else 0.)
		_blade(tip,(dir+U*(.44+.18*sin(float(j))))*spread*.43,dir.cross(U),spread*.158,-U*spread*.046,light_tone)
		leaf.tri(tip+dir*.081,head,tip+next*.081,Color("ffbf43"))

func _ivy(a: Vector3, b: Vector3, outward: Vector3, lush: bool = false, bloom: bool = false) -> void:
	var along := (b-a).normalized()
	var side := along.cross(outward).normalized()
	var count := maxi(3,roundi((b-a).length()*(4 if q == 0 else 7)))
	var phase := rng.randf_range(0,TAU)
	var prev := a
	for i in count:
		var t := float(i+1)/count
		var p := a.lerp(b,t)+side*sin(t*7.+phase)*.082+outward*sin(t*PI)*.084
		if i % 2 == 1 or i == count-1:
			leaf.quad(prev-side*.014,prev+side*.014,p+side*.012,p-side*.012,Color("396039"))
			prev = p
		var dir := side*(-1. if i%2 else 1.)
		var scale := (1.-.49*t)*rng.randf_range(.9,1.24)*(.341 if lush else .226)
		var c := _tone(GREENS)
		if bloom and t > .44:
			c = Color("b369a8").lerp(Color("f0bdd6"),t*.89)
			dir *= .52
		_blade(p,(dir*.88+along*(.92+.19*cos(2.42*i))+outward*.25)*scale,along*.69-dir*.72,scale*.351,outward*scale*.229,c)

func _urn(p: Vector3, s: float, c: Color) -> void:
	_turn(rock,p,U,[Vector2(0.,.26)*s,Vector2(.65,.39)*s,Vector2(.68,.46)*s,Vector2(.80,.46)*s],8,[c,c.lightened(.18),c])
	for i in 8:
		var top := p+U*.814*s
		rock.tri(top,top+_rad((i+1)*PI*.25)*.402*s,top+_rad(i*PI*.25)*.402*s,SOIL)

func _lantern(p: Vector3, s: float = 1.) -> void:
	_turn(metal,p,U,[Vector2(-.32,.052)*s,Vector2(-.204,.139)*s,Vector2(-.18,.137)*s],6,[BRASS,GOLD])
	_turn(light,p,U,[Vector2(-.18,.115)*s,Vector2(.04,.18)*s,Vector2(.204,.121)*s],6,[Color("ffb64f"),Color("ffe5a0")],false)
	_turn(metal,p,U,[Vector2(.20,.228)*s,Vector2(.246,.219)*s,Vector2(.35,.063)*s],6,[GOLD,JADE])
	for i in 3:
		var v := _rad(i*TAU/3.)
		var a := p+v*.204*s+U*.208*s
		_bar(metal,a,p+v*.122*s-U*.193*s,.025*s,.025*s,BRASS,false)

func _sun(p: Vector3, radius: float) -> void:
	_ring(metal,p,X*radius,U*radius,.078,.115,IRON,24)
	_ring(metal,p+Z*.057,X*radius,U*radius,.028,.03,GOLD,24)
	for j in 8:
		var radial := X*cos(PI*j/4.)+U*sin(PI*j/4.)
		var cross := Z.cross(radial)
		var a := p+radial*radius*.14
		var b := p+radial*radius
		for s: int in [-1,1]:
			var m := p+radial*radius*.60+cross*s*radius*.188
			_bar(metal,a,m,.044,.045,BRASS,false)
			_bar(metal,m,b,.044,.045,GOLD,false)
			glass.tri(a+Z*.01,m+Z*.01,b+Z*.01,Color("6bbfafe2" if (j%2) else "f5b04dca"))
	_turn(metal,p,Z,[Vector2(-.08,.18*radius),Vector2(.085,.20*radius)],8,[BRASS])
	_turn(light,p,Z,[Vector2(.085,.153*radius),Vector2(.164,.084*radius)],8,[Color("ffd78b")])

# A pane starts as a single sheet. Missing sections are real openings, not a
# black mask; the uneven pale line is what remains along the sheared edge.
func _pane(a: Vector3, b: Vector3, c: Vector3, d: Vector3, key: int) -> void:
	if key % 13 == 3: return
	var tone := Color("78cac855").lerp(Color("408d9d89"),float(key%7)/6.)
	if key % 4 == 2 or key % 9 == 4:
		if key % 3 == 0:
			var hold := a
			a=d
			d=hold
			hold=b
			b=c
			c=hold
		var prev := a
		var lip := a.lerp(d,.57+.255*sin(key*2.51))
		for s in 4:
			var t := float(s+1)*.25
			var foot := a.lerp(b,t)
			var edge := foot.lerp(d.lerp(c,t),[.23,.56,.27,.68][s]+.177*cos(key*(s+.68)))
			glass.quad(prev,foot,edge,lip,tone)
			glass.quad(lip,edge,edge.lerp(foot,.036),lip.lerp(prev,.036),Color("ddffefd3"))
			prev = foot
			lip = edge
	else:
		glass.quad(a,b,c,d,tone,1.08)
		if key % 3 == 1:
			var edge := b.lerp(c,.43)
			var end := a.lerp(d,.83)
			glass.quad(edge,end,end.lerp(d,.36),edge.lerp(c,.10),Color("def4ed56"))
			if q > 0:
				glass.quad(edge.lerp(b,.09),end.lerp(a,.047),end.lerp(a,.07),edge.lerp(b,.134),Color("defff17b"))

func _roof(t: float, z: float, offset: float = 0.) -> Vector3:
	return Vector3((HALF+offset)*cos(t),EAVE+(CROWN+offset)*sin(t),z)

func _glass_vault() -> void:
	const BAYS := 5
	const SEGMENTS := 14
	for bay in BAYS+1:
		var z := FRONT-2.*FRONT*bay/BAYS
		var edge := bay==0 or bay==BAYS
		var p := U*EAVE+Z*z
		var width := .17 if edge else .096
		_ring(metal,p,X*HALF,U*CROWN,width,.14 if edge else .087,IRON,SEGMENTS,0,PI)
		# Lighter inner flange. One rear rib has lost its lacing.
		if edge or (q>0 and (bay==2 or bay==3)):
			_ring(metal,p,X*(HALF-.25),U*(CROWN-.25),.061,.079,JADE,SEGMENTS,0,PI)
			for k in SEGMENTS:
				var a := PI*k/SEGMENTS
				var b := PI*(k+1)/SEGMENTS
				if bay==3 and k in [3,4,5]: continue
				_bar(metal,_roof(a,z,-.05 if k%2 else -.235),_roof(b,z,-.235 if k%2 else -.05),.032,.041,BRASS,false)
		if edge:
			_ring(metal,p+Z*(.086*signf(z)),X*HALF,U*CROWN,.055,.036,GOLD,SEGMENTS,0,PI)
		if bay == BAYS: continue
		var z1 := z-2.*FRONT/BAYS
		for k in SEGMENTS:
			if bay in [1,2] and k in [8,9,10]: continue
			var a := PI*k/SEGMENTS
			var b := PI*(k+1)/SEGMENTS
			_pane(_roof(a,z),_roof(b,z),_roof(b,z1),_roof(a,z1),k+bay*SEGMENTS+2)
		for s: int in [-1,1]:
			var x := HALF*s
			var center := Vector3(x,0.,(z+z1)*.5)
			_ashlar(center+U*.20,Vector3(.32,.68,z-z1-.013),_tone(STONE))
			_ashlar(center+U*.60,Vector3(.45,.17,z-z1-.01),LIMESTONE)
			var top := Vector3(x,EAVE,0)
			_bar(metal,top+Z*z,top+Z*z1,.186,.17,JADE)
			_bar(metal,center+U*.64,center+U*EAVE,.037,.041,JADE)
			for j in 2:
				var f := Vector3(x,.66,lerpf(z,z1,j*.5))
				var g := Vector3(x,.66,lerpf(z,z1,(j+1)*.5))
				_pane(f,g,g+U*(EAVE-.66),f+U*(EAVE-.66),bay*11+j+8+s)
			_bar(metal,Vector3(x,2.14,z),Vector3(x,2.14,z1),.072,.062,JADE)
	for k in range(1,SEGMENTS):
		var t := PI*k/SEGMENTS
		var ridge := k==SEGMENTS/2
		if k==9 or k==10:
			_bar(metal,_roof(t,FRONT),_roof(t,FRONT*.60),.073,.061,JADE)
			_bar(metal,_roof(t,-FRONT),_roof(t,-FRONT*.20),.073,.061,JADE)
			_bar(metal,_roof(t,-FRONT*.20),_roof(t,-FRONT*.04,-.33),.066,.061,JADE)
			continue
		_bar(metal,_roof(t,-FRONT-.09),_roof(t,FRONT+.09),.21 if ridge else .067,.18 if ridge else .056,JADE if not ridge else BRASS)
	for s: int in [-1,1]:
		var apex := _roof(PI*.5,FRONT*s)
		_turn(metal,apex,U,[Vector2(-.15,.095),Vector2(.16,.135),Vector2(.33,.077),Vector2(.46,.13),Vector2(.80,.012)],7,[JADE,BRASS,IRON,GOLD])
		for j in BAYS+1:
			var p := Vector3(HALF*s,0.,lerpf(-FRONT,FRONT,float(j)/BAYS))
			if j==0 or j==BAYS:
				_pillar(p,EAVE,.396)
			else:
				_box(metal,p+U*1.67,Vector3(.151,2.17,.142),IRON)
				_box(metal,p+U*1.65+X*s*.078,Vector3(.026,1.65,.056),JADE)
				for y in [.752,2.50]:
					_box(metal,p+U*y,Vector3(.21,.105,.198),BRASS)

func _facade() -> void:
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var p := Vector3(s*1.44,0.,t*FRONT)
			var front := t>0.
			_pillar(p,2.04 if front else 2.67,.51 if front else .417)
			var mid := Vector3(s*2.26,0.,t*FRONT)
			_ashlar(mid+U*.22,Vector3(1.48,.68,.432),_tone(STONE))
			_ashlar(mid+U*.605,Vector3(1.54,.133,.539),LIMESTONE)
			_box(metal,mid+U*EAVE,Vector3(1.76,.154,.172),JADE)
			_box(metal,mid+U*2.13,Vector3(1.57,.073,.116),JADE)
			_box(metal,mid+U*1.68,Vector3(.085,2.02,.089),JADE)
			for j in 2:
				var a := mid+X*(j-1)*.743+U*.656
				var b := a+X*.743
				_pane(a,b,b+U*2.06,a+U*2.06,5+int(s*2)+j+int(t))
			_block(mid+U*1.26,Vector3(1.91,2.72,.397))
			if front:
				var bracket := p+U*2.331+Z*.574
				_bar(metal,p+U*2.33,bracket,.073,.083,IRON)
				_bar(metal,p+U*2.048+Z*.229,bracket,.052,.054,BRASS)
				_lantern(bracket-U*.276,.82)
				_block(p+U*1.0,Vector3(.521,2.18,.54))
			else:
				_block(p+U*1.27,Vector3(.399,2.64,.384))
		var eave := Z*FRONT*s+U*EAVE
		for k in range(1,7):
			var t := PI*k/14.
			var end := _roof(t,FRONT*s,-.26)
			var start := eave+X*(.72 if s>0 else .03)+U*(.56 if s>0 else .018)
			if k>4 and s>0: start += U*.94-X*.41
			for dx: int in [-1,1]:
				_bar(metal,Vector3(start.x*dx,start.y,start.z),Vector3(end.x*dx,end.y,end.z),.052,.055,JADE,false)
	_arch(Vector3(0,2.03,FRONT+.029),1.44,.45,.528,13)
	_sun(Vector3(0,4.244,FRONT+.064),.539)
	_box(metal,Vector3(0,EAVE,-FRONT),Vector3(3.12,.177,.155),JADE)
	_ring(metal,Vector3(0,EAVE,-FRONT),X*1.53,U*1.46,.092,.10,GOLD,14,0.,PI)
	_lantern(Vector3(0,2.99,-FRONT),.86)
	_bar(metal,Vector3(0,3.28,-FRONT),Vector3(0,4.96,-FRONT),.042,.042,IRON)

func _inlay(p: Vector3, r: float, width: float, c: Color) -> void:
	const N := 24
	for i in N:
		var a := _rad(i*TAU/N)
		var b := _rad((i+1)*TAU/N)
		metal.quad(p+a*r,p+b*r,p+b*(r+width),p+a*(r+width),c)

func _compass(p: Vector3, radius: float) -> void:
	_inlay(p,radius,.038,BRASS)
	_inlay(p,radius*.84,.021,GOLD)
	for i in 8:
		var d := _rad(i*PI*.25)
		var b := U.cross(d)
		var tip := p+d*radius*(.79 if i%2==0 else .54)
		var a := p+(d*.19+b*.14)*radius
		var c := p+(d*.19-b*.14)*radius
		metal.tri(p,tip,a,GOLD)
		metal.tri(p,c,tip,JADE)
	for i in 32:
		var d := _rad(i*TAU/32.)
		var b := U.cross(d)*.016
		var start := p+d*(radius*.87)
		var end := p+d*(radius*(.987 if i%4==0 else .93))
		metal.quad(start-b,end-b,end+b,start+b,GOLD)

func _flower_inlay(p: Vector3, radius: float) -> void:
	_inlay(p,radius,.035,BRASS)
	_inlay(p,radius*.17,.031,GOLD)
	for i in 8:
		var d := _rad(i*PI*.25)
		var b := U.cross(d)
		var a := p+d*radius*.196
		var tip := p+d*radius*.985
		var m := p+d*radius*.639
		for side: int in [-1,1]:
			var edge := m+b*side*.202*radius
			var inner := m+b*side*.141*radius
			var lo := a+d*.145*radius
			var hi := tip-d*.108*radius
			if side>0:
				metal.quad(a,lo,inner,edge,GOLD)
				metal.quad(edge,inner,hi,tip,GOLD)
			else:
				metal.quad(a,edge,inner,lo,BRASS)
				metal.quad(edge,tip,hi,inner,BRASS)
		if i%2==1: metal.quad(a+d*.145*radius,m-b*.141*radius,tip-d*.108*radius,m+b*.141*radius,JADE)

func _floor() -> void:
	for row in 9:
		for col in 4:
			var p := Vector3((col-1.5)*.81,-.012,(row-4)*.861)
			var outer := col==0 or col==3
			var tone := _tone(STONE).darkened(.13 if outer else .02)
			if row < 8 and row>0: tone = tone.lerp(Color("648177"),.29)
			_ashlar(p,Vector3(.797,.132,.846),tone,rng.randf_range(-.008,.008),.014)
	for s: int in [-1,1]:
		for row in 7:
			var p := Vector3(s*1.13,.061,(row-3)*.863)
			_box(metal,p,Vector3(.035,.013,.842),BRASS if row%3 else JADE)
	_flower_inlay(Vector3(0,.065,0),.936)

# A potting bench interrupted halfway through repotting. The spout and handle
# are separate curved objects; no signs or UI are baked into the models.
func _bench(p: Vector3) -> void:
	for i in 4:
		_box(timber,p+X*(i-1.5)*.315+U*.872,Vector3(.308,.088,2.57),WOOD.lightened(.025*i))
	for i: float in [-1.,1.]:
		_box(timber,p+X*.55*i+U*.77,Vector3(.093,.131,2.53),WALNUT)
		for j: float in [-1.,1.]:
			_box(timber,p+Vector3(i*.54,.42,j*1.14),Vector3(.122,.843,.121),WALNUT)
			_box(metal,p+Vector3(i*.54,.723,j*1.14),Vector3(.154,.091,.157),BRASS)
	for i in 4:
		var pot := p+Vector3(.16*sin(i*2.34),.92,-.94+.356*i)
		_urn(pot,.35 if i!=2 else .29,Color("bf7044"))
		if i<2: _fern(pot+U*.28,.298,8)
	var can := p+Vector3(-.14,.919,.621)
	_turn(metal,can,U,[Vector2(0.,.20),Vector2(.038,.21),Vector2(.328,.203),Vector2(.37,.171),Vector2(.386,.185)],10,[BRASS,JADE,MINT,GOLD])
	_turn(metal,can,U,[Vector2(.386,.154),Vector2(.391,.141)],8,[IRON])
	_ring(metal,can+U*.226,Z*.163+X*.103,U*.293,.039,.042,BRASS,11,0.,PI)
	_ring(metal,can+U*.20-X*.15-Z*.17,X*.1+Z*.134,U*.128,.032,.034,JADE,10,PI*.43,PI*1.60)
	var dir := Vector3(.35,.68,.67).normalized()
	_turn(metal,can+U*.078,dir,[Vector2(.14,.059),Vector2(.536,.034),Vector2(.593,.072),Vector2(.616,.076)],7,[JADE,BRASS,GOLD])
	_block(p+U*.436,Vector3(1.215,.911,2.526))

func _bed(p: Vector3, length: float, side: int, index: int) -> void:
	var face := p-X*side*.595
	_box(rock,p+U*.224,Vector3(1.22,.563,length),RECESS)
	_box(rock,p+U*.535,Vector3(1.191,.091,length-.066),SOIL)
	for i: float in [-1.,1.]:
		_box(timber,p+X*i*.581+U*.58,Vector3(.087,.131,length),WOOD)
		_box(timber,p+Z*i*(length-.101)*.5+U*.58,Vector3(1.25,.126,.112),WOOD)
	for j in 3:
		_ashlar(face+U*.259+Z*(j-1)*length/3.,Vector3(.136,.51,length/3.-.017),_tone(STONE),0.,.018)
		_box(metal,face+U*.573+Z*(j-1)*length/3.,Vector3(.145,.168,.085),BRASS)
	for j in (5 if q==0 else 8):
		var pos := p+Vector3(sin(j*2.4)*.305,.57,length*((j+.5)/(5. if q==0 else 8.)-.5))
		var spread := rng.randf_range(.384,.704)
		_fern(pos,spread,8 if q==0 else 12, (index+j)%5 if j%3!=2 else -1)
	if q>0:
		_ivy(face+Vector3(-.116*side,.61,-.58),face+Vector3(-.14*side,.087,-.49),-X*side)
	_block(p+U*.277,Vector3(1.246,.646,length-.025))

func _greenhouse() -> void:
	_floor()
	_glass_vault()
	_facade()
	for s: float in [-1.,1.]:
		_block(Vector3(s*HALF,1.27,0.),Vector3(.242,2.72,FRONT*2.))
		_bed(Vector3(s*2.304,0.,-1.586),2.881,int(s),2 if s>0 else 1)
		if s<0.:
			_bed(Vector3(s*2.304,0.,1.569),2.846,int(s),0)
		else:
			_bench(Vector3(2.305,0.,1.505))
		var t := PI*(.213 if s>0 else .787)
		var top := _roof(t,s*.697,-.01)
		var pot := top-U*(1.91 if s>0 else 2.18)
		for j in 3:
			_bar(metal,top,pot+U*.421+_rad(j*TAU/3.)*.24,.022,.021,BRASS,false)
		_urn(pot,.543,Color("985031"))
		_fern(pot+U*.442,.532,11,1)
		_ivy(pot+U*.439-X*.226*s,pot-U*.4-X*.26*s,-X*s,false,true)
	for j in (9 if q==0 else 15):
		var t := PI*(.13+.73*float(j)/15.)
		var p := _roof(t,FRONT+.103)
		if absf(p.x)<.72: continue
		_ivy(p,p-U*rng.randf_range(.49,1.66)+X*.24,Z,true,j%4==0)
	for s: float in [-1.,1.]:
		for i in 5:
			var z := FRONT*(.89-i*.438)
			var p := Vector3(HALF*s,EAVE,z)
			_ivy(p,p-U*(.76+sin(i*1.65)*.34)-Z*.38,X*s,true)
			if i%2 == 0:
				_ivy(p-X*s*.14,p-U*1.21-Z*.16-X*s*.16,-X*s,true,i==0)
		var toe := Vector3(2.359*s,.013,FRONT+.31)
		_fern(toe,.713,11,3 if s>0 else 0)
		_fern(toe-X*.331*s,.438,8,2)
	for j in 6:
		var t := PI*(.15+.62*j/6.)
		var p := _roof(t,-FRONT*.2,-.08)
		_ivy(p,p-U*rng.randf_range(.54,1.32)+X*.2,Z,true,j%2==0)

# A botanical observing instrument with a glazed objective, parallel finder,
# vernier ring and two engraved journals on a fixed limestone plinth.
func _scope(p: Vector3) -> void:
	var axis := Vector3(.76,.38,-.47).normalized()
	var side := axis.cross(U).normalized()
	var up := side.cross(axis)
	var hub := p+U*1.52
	var steps := 9 if q==0 else 12
	_turn(rock,p,U,[Vector2(-.04,.516),Vector2(.16,.51),Vector2(.24,.36),Vector2(.82,.265),Vector2(.928,.375),Vector2(1.02,.37)],8,[RECESS,LIMESTONE,STONE[0],RECESS,LIMESTONE])
	_turn(metal,p,U,[Vector2(.96,.374),Vector2(1.027,.371),Vector2(1.045,.259),Vector2(1.167,.188)],steps,[BRASS,GOLD,IRON])
	_turn(metal,hub,axis,[Vector2(-.933,.081),Vector2(-.864,.082),Vector2(-.846,.064),Vector2(-.607,.076),Vector2(-.558,.123),Vector2(-.245,.151),Vector2(-.199,.181),Vector2(.235,.212),Vector2(.301,.223),Vector2(.776,.281),Vector2(.792,.302),Vector2(.927,.302)],steps,[GOLD,IRON,BRASS,IRON,JADE,BRASS,JADE,GOLD,IRON,BRASS,GOLD])
	_turn(metal,hub,axis,[Vector2(.928,.273),Vector2(.935,.255),Vector2(.95,.23),Vector2(.997,.146),Vector2(1.003,.05)],steps,[WALNUT,JADE,MINT,Color("cbe9c9")])
	_turn(metal,hub,axis,[Vector2(-.947,.066),Vector2(-.934,.083)],steps,[IRON])
	_turn(metal,hub+up*.337,axis,[Vector2(-.167,.045),Vector2(.212,.062),Vector2(.243,.073)],7,[JADE,GOLD])
	for u: float in [-1.,1.]:
		var f := hub+axis*u*.153
		_bar(metal,f+up*.17,f+up*.32,.041,.046,BRASS)
		_bar(metal,p+U*1.078+side*u*.127,hub+side*u*.283,.104,.09,BRASS)
		_turn(metal,hub,side*u,[Vector2(.182,.147),Vector2(.289,.148),Vector2(.308,.123),Vector2(.326,.10),Vector2(.359,.061)],8,[BRASS,GOLD,IRON,GOLD])
		_ring(metal,hub+side*u*.268,axis*.356,up*.356,.04,.05,GOLD,11,PI,TAU)
		if q>0:
			for j in 9:
				var a := PI+j*PI/8.
				var d := axis*cos(a)+up*sin(a)
				_bar(metal,hub+side*u*.289+d*.321,hub+side*u*.289+d*(.402 if j%2==0 else .379),.015,.022,BRASS,false)
	_block(p+U*.561,Vector3(.621,1.083,.637))
	_block(hub,Vector3(.548,.552,.54))
	_block(hub+axis*.64,Vector3(.557,.461,.465))
	_block(hub-axis*.59,Vector3(.566,.252,.289))

func _frond(p: Vector3, dir: Vector3, size: float) -> void:
	var right := dir.cross(U).normalized()
	var prev := p
	var n := 5 if q==0 else 7
	var green := _tone(GREENS)
	for j in n:
		var t := float(j+1)/n
		var m := p+size*(dir*t*.83+U*(t*.59+sin(t*PI)*.37))
		leaf.quad(prev-right*.012,prev+right*.012,m+right*.009,m-right*.009,Color("a6c76a"))
		prev = m
		for s: float in [-1.,1.]:
			var span := (.07+sin(t*PI)*.16)*size
			var mid := m+(right*s*.52+dir*.21+U*(.44-t*.5))*span
			var tip := m+(right*s+dir*.56+U*(.7-t))*span
			leaf.quad(m,mid-dir*.059*size,tip,mid+dir*.065*size,green,1.19)

func _terrace() -> void:
	var rear := Vector3(0,0,-2.36)
	for n in 13:
		var z := (n-6)*.373
		var len := 5.86-maxf(absf(z)-1.21,0.)*1.24
		var shade := WOOD.lerp(Color("d28b52"),.16+.2*cos(n*4.11))
		_box(timber,Vector3(0,.003,z),Vector3(len,.088,.361),shade)
		for s: float in [-1.,1.]:
			var x := s*(len*.5-.132)
			_box(metal,Vector3(x,.049,z),Vector3(.052,.009,.052),IRON)
	_compass(Vector3(-.486,.065,.367),1.125)
	for j in 3:
		var p := rear+X*(j-1)*2.587
		_pillar(p,2.68 if j!=0 else 1.33,.589,j==0)
		_block(p+U*(1.27 if j>0 else .556),Vector3(.596,2.693 if j>0 else 1.34,.612))
		var off := Vector3(.325,0.,.468)
		for s: float in [-1.,1.]:
			_fern(p+off+X*.189*s,.491,9,3 if j==0 else -1)
	# Intact eastern span; just four teeth of the lost western span remain.
	_arch(rear+Vector3(1.2935,2.678,0),1.2935,.414,.548,11)
	_arch(rear+Vector3(-1.2935,2.678,0),1.2935,.414,.548,11,7)
	_ring(metal,rear+Vector3(1.2935,2.674,.01),X*.923,U*.926,.057,.103,JADE,15,0.,PI)
	for i in 10:
		var t := float(i)*PI/9.
		var dir := X*cos(t)+U*sin(t)
		var m := rear+Vector3(1.2935,2.678,0)
		_bar(metal,m+dir*.91,m+dir*1.115,.042,.044,GOLD,false)
	for j in 6:
		var p := rear+Vector3((j-2.5)*.906,0.,.034)
		_ashlar(p+U*.207,Vector3(.898,.584,.584),_tone(STONE))
		_ashlar(p+U*.53,Vector3(.906,.118,.63),LIMESTONE)
		var m := p+Vector3(0.,.566,.061)
		for k in (3 if q==0 else 4):
			_frond(m,_rad(k*2.39+j),rng.randf_range(.66,1.13))
	_block(rear+U*.238,Vector3(5.422,.643,.588))
	for idx in 7:
		var t := PI*(idx+.33)/7.
		var p := rear+Vector3(1.2935+cos(t)*1.472,2.682+sin(t)*1.459,.31)
		_ivy(p,p-U*rng.randf_range(.48,1.32)+X*.11,Z,true,idx%3==0)
	_ivy(rear+Vector3(-.47,3.862,.326),rear+Vector3(-.658,2.01,.385),Z,true)
	_scope(Vector3(1.34,0.,-1.042))
	for s: float in [-1.,1.]:
		var p := Vector3(2.777*s,0.,-.546)
		_pillar(p,1.177,.39)
		_lantern(p+U*1.477,.858)
		_block(p+U*.598,Vector3(.43,1.195,.438))
		for y in [.49,.841]:
			_bar(timber,p+U*y,rear+X*s*2.587+U*y,.122,.127,WOOD)
		_block(p+Vector3(-.095*s,.58,-.872),Vector3(.145,.687,1.74))
		_fern(p+Vector3(.186*s,.01,.238),.665,11)
		for i in 2:
			var base := p+Vector3(.073*s,.02,-.381-i*.74)
			for k in 3: _frond(base,_rad(k*1.4*s),rng.randf_range(.64,.94))
	# Remains of the fallen counterweight, placed behind the viewing deck.
	for i in 3:
		var m := Vector3(-1.79+i*.613,.127,-1.813)
		_ashlar(m,Vector3(.54,.467,.446),_tone(STONE),i*.54)
		_fern(m+U*.185,.543,8,2 if i==0 else -1)
	_block(Vector3(-1.175,.156,-1.827),Vector3(1.66,.358,.374))

func _pergola_foot(p: Vector3) -> void:
	_ashlar(p+U*.09,Vector3(.607,.374,.606),RECESS)
	_ashlar(p+U*.34,Vector3(.536,.166,.534),LIMESTONE)
	_turn(rock,p,U,[Vector2(.418,.257),Vector2(.862,.193),Vector2(.919,.256),Vector2(.993,.245)],8,[STONE[1],RECESS,LIMESTONE])
	_box(timber,p+U*1.998,Vector3(.242,2.147,.243),WOOD)
	for h in [1.052,2.627,2.913]:
		_box(metal,p+U*h,Vector3(.291,.102,.293),BRASS)
	for axis in [X,Z]:
		var along: Vector3 = -axis*signf(p.dot(axis))
		_bar(timber,p+U*2.165,p+U*2.953+along*.886,.116,.156,WALNUT)
		var m := p+U*3.012
		_ring(metal,m,along*.623,-U*.623,.041,.07,BRASS,8,0.,PI*.5)
		_ivy(m-U*.039,m-U*1.171+along*.658,along.cross(U),true)
	_block(p+U*1.486,Vector3(.296,3.06,.298))
	_block(p+U*.412,Vector3(.493,.994,.493))

func _cable(a: Vector3, b: Vector3, drop: float, n: int, phase: int) -> void:
	var prev := a
	var face := (b-a).cross(U).normalized()
	for j in range(1,n*2+1):
		var t := float(j)/(n*2)
		var p := a.lerp(b,t)-U*sin(PI*t)*drop
		_bar(metal,prev,p,.036,.035,BRASS,false)
		prev = p
		if j%2==1:
			var scale := .674+.213*sin(j*3.9+phase)
			var stem := .125+.16*absf(sin(j+phase))
			_bar(metal,p,p-U*stem,.019,.016,IRON,false)
			_lantern(p-U*(stem+.328*scale),scale)
		else:
			if j<n*2:
				_ivy(p,p-U*rng.randf_range(.44,.782),face,false,phase%2==1)

func _garden() -> void:
	# Two intersecting garden walks. The east bed is also a seat: it leaves
	# a generous sightline to the southern deposit and to the avenue west.
	for j in range(-3,4):
		for k in range(-3,4):
			if absi(j)+absi(k)>4 or (absi(j)>1 and absi(k)>1): continue
			var p := Vector3(j*.784,-.05,k*.771)
			var shade := _tone(STONE).darkened(.115)
			_ashlar(p,Vector3(.766,.179,.749),shade,rng.randf_range(-.012,.012),.021)
	_flower_inlay(U*.052,.768)
	for dx: float in [-1.,1.]:
		for dz: float in [-1.,1.]:
			var p := Vector3(dx*2.265,0.,dz*1.834)
			_pergola_foot(p)
			var center := p+X*dx*.178
			for i in (3 if q==0 else 5):
				var t := i*2.4
				var spot := center+_rad(t)*(.38+.025*i)
				_fern(spot,rng.randf_range(.472,.902),8,i%4 if i<4 else -1)
			var anchor := p+U*3.104
			_turn(metal,anchor,U,[Vector2(0.,.167),Vector2(.28,.136),Vector2(.37,.191),Vector2(.58,.018)],7,[JADE,BRASS,GOLD])
	for s: float in [-1.,1.]:
		# Swept, layered timber cornice rather than a rectangular pergola.
		var post := Vector3(0.,3.018,s*1.834)
		for axis in [X,Z]:
			var along: Vector3 = axis
			var center := post if along==X else Vector3(s*2.265,2.976,0.)
			var half := 2.265 if along==X else 1.834
			var normal := U.cross(along)
			var prev := center-along*(half+.561)+U*.353
			for i in 8:
				var t := (i+1)*.25-1.
				var pt := center+along*(half+.561)*t+U*.353*pow(t,4.)
				_bar(timber,prev,pt,.214,.22,WOOD)
				_bar(metal,prev+U*.123,pt+U*.123,.273,.069,JADE)
				_bar(metal,prev-U*.112,pt-U*.112,.224,.036,BRASS)
				for k in (1 if q==0 or (q==1 and i%2==0) else 2):
					var stem := prev.lerp(pt,.17+.42*k)+U*.158
					var len := rng.randf_range(.364,1.144)
					var outward := normal*s
					_ivy(stem+outward*.125,stem+outward*.201-U*len+along*.162,outward,true,(i+k)%3!=0)
					_fern(stem,rng.randf_range(.205,.416),5)
				prev = pt
		_cable(post-X*2.16,post+X*2.16,.268,4,1 if s>0 else 0)
		for i in 3:
			var p := Vector3(s*(1.292+i*.431),3.24,0)
			_box(timber,p,Vector3(.147,.163,4.59),WALNUT)
			for d: float in [-1.,1.]:
				_box(metal,p+Z*d*2.243,Vector3(.169,.192,.075),GOLD)
	_cable(Vector3(-2.256,3.052,0.),Vector3(2.256,3.052,0.),.20,3,7)
	# The center lamp stays above head height (bottom > 2.1 m).
	for j in 4:
		var p := Vector3(2.355,.108,(j-1.5)*.669)
		_ashlar(p,Vector3(.779,.413,.663),_tone(STONE))
		_ashlar(p+U*.259,Vector3(.854,.123,.663),LIMESTONE)
		_fern(p+U*.312+X*.19,.68,11,1+j)
		_fern(p+U*.31-X*.168,.488,8,j)
	_block(Vector3(2.361,.161,0.),Vector3(.803,.515,2.656))
	for i in 3:
		var p := Vector3(1.626+i*.151,.419,0.)
		_box(timber,p,Vector3(.144,.088,2.519),WOOD.lightened(i*.073))
	for d: float in [-1.,1.]:
		_ashlar(Vector3(1.806,.115,d*1.002),Vector3(.482,.542,.174),STONE[2])
	_block(Vector3(1.787,.201,0.),Vector3(.439,.483,2.486))
