extends RefCounted

# A third plane beyond the playable contour and each world's local scenery.
# All of it is solid, prelit, batched and distance fogged by the renderer.
# No alpha shells, viewport, weather sprites, frame work or sky recaptures.
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const ORIGIN := Vector3(0.,0.,-8.6)
const NODE := "BeyondTheContour"

# Density is the built-in distance fog. The last three skies below have their
# own actual storm, orbit and atlas programs; their fields are not replaced.
const AIR := {
	1:["76ad9e",.0121,.105], 2:["856ba2",.0136,.105],
	3:["926d93",.0114,.077], 5:["8baed0",.0107,.062],
	6:["c48262",.0119,.112], 7:["729cb3",.0140,.105],
	8:["5f769d",.0149,.091], 9:["899665",.0141,.107],
	10:["48596e",.0022,.0], 11:["514876",.0070,.0]
}
# Zenith -> luminous horizon, cloud lip -> underside, wind stretch, gains.
# These act on Triad's existing directional field, shadow and light shafts;
# no new shader permutation or texture. Keep the original orb and moon UVs.
const VAULT := {
	1:["135e82","ffedb9","fff0ce","548996",Vector4(2.74,4.12,.52,.86),.83,.474],
	2:["1a163f","c484ad","cab3fe","473765",Vector4(4.86,2.13,.37,.73),.68,.501],
	3:["261646","ffa269","ffc88e","683b70",Vector4(1.48,5.62,.45,.75),.79,.477],
	5:["06142d","6286ac","8db9df","3a5278",Vector4(3.92,1.52,.46,.81),.4,.542],
	6:["3e2a56","ffa753","ffbb6c","8e4251",Vector4(5.98,1.38,.26,.56),.73,.451],
	7:["102746","eca8a2","f6cfbf","345673",Vector4(1.69,6.52,.31,.61),.81,.476],
	9:["13485c","ffbf60","ffe59c","496e61",Vector4(3.14,2.26,.59,.9),.80,.449]
}

static func adjust_quality(app, id: int, q: int) -> void:
	if not AIR.has(id) or not is_instance_valid(app.level) or not app.env: return
	var env: Environment = app.env
	var air: Array = AIR[id]
	env.fog_light_color = Color(air[0])
	env.fog_density = air[1]
	env.fog_sky_affect = air[2]
	if not VAULT.has(id) or not env.sky: return
	var base := env.sky.sky_material as ShaderMaterial
	if not base or not base.shader or base.get_shader_parameter("biome") != id: return
	# Keep shared game materials pristine. At most two lightweight references
	# on this level; switching quality only rebinds the required cloud detail.
	var key := &"upper_detailed" if q > 0 else &"upper_fast"
	if app.level.has_meta(key):
		env.sky.sky_material = app.level.get_meta(key)
		return
	var sky := base.duplicate() as ShaderMaterial
	var profile: Array = VAULT[id]
	sky.resource_name = "Air / %02d / %s" % [id, key]
	for i in 4:
		sky.set_shader_parameter(["zenith","horizon","cloud_light","cloud_shadow"][i], Color(profile[i]))
	sky.set_shader_parameter("cloud_profile", profile[4])
	sky.set_shader_parameter("cloud_gain", profile[5])
	sky.set_shader_parameter("cloud_threshold", profile[6])
	sky.set_shader_parameter("detail",q>0)
	if id == 5: sky.set_shader_parameter("aurora_gain",1.14)
	app.level.set_meta(key,sky)
	env.sky.sky_material = sky

static func _restore(env: Environment, prior: Array) -> void:
	if not is_instance_valid(env): return
	env.fog_light_color = prior[0]
	env.fog_density = prior[1]
	env.fog_sky_affect = prior[2]
	if env.sky: env.sky.sky_material = prior[3]

static func apply(app, id: int, q: int) -> void:
	if not AIR.has(id) or not is_instance_valid(app.level) or not app.env: return
	if not app.level.has_meta(&"contour_air"):
		var env:Environment = app.env
		var prior := [env.fog_light_color,env.fog_density,env.fog_sky_affect,env.sky.sky_material if env.sky else null]
		app.level.tree_exiting.connect(_restore.bind(env,prior), CONNECT_ONE_SHOT)
		app.level.set_meta(&"contour_air",true)
	adjust_quality(app,id,q)
	if app.level.has_node(NODE): return
	var ridge = new()
	# Match the existing sun and moon on the prelit geometry without adding
	# shadow casters or per-pixel lighting work at a distance of 35–80 m.
	if VAULT.has(id) and app.env.sky and app.env.sky.sky_material is ShaderMaterial:
		var orb:Variant = app.env.sky.sky_material.get_shader_parameter("orb")
		if orb is Vector3: ridge.key = orb
	match id:
		1: ridge._taiga()
		2: ridge._geodes()
		3: ridge._aerostats()
		5: ridge._nunataks()
		6: ridge._badlands()
		7: ridge._sound()
		8: ridge._squall()
		9: ridge._karst()
		10: ridge._relays()
		11: ridge._latitude()
	ridge._finish(app.level,id)

var key := Vector3(-.6,.64,.43)
var v := PackedVector3Array()
var ink := PackedColorArray()
var idx := PackedInt32Array()

func _finish(level:Node, id:int) -> void:
	if idx.is_empty(): return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = ink
	arrays[Mesh.ARRAY_INDEX] = idx
	var mat := StandardMaterial3D.new()
	mat.resource_name = "Horizon / %02d" % id
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var geo := ArrayMesh.new()
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var bank := MeshInstance3D.new()
	bank.name = NODE
	bank.mesh = geo
	bank.material_override = mat
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank.set_meta("triangles",idx.size()/3)
	level.add_child(bank)

# A bearing of 0 faces the expedition; 180 faces the return portal.
static func _ray(a:float) -> Vector3:
	return Vector3(sin(deg_to_rad(a)),0.,-cos(deg_to_rad(a)))

static func _at(a:float, r:float, h:=0.) -> Vector3:
	return ORIGIN + _ray(a)*r + Y*h

func _face(a:Vector3,b:Vector3,c:Vector3,col:Color,top:Color,d:=Vector3.INF) -> void:
	var j := v.size()
	v.append(a); v.append(b); v.append(c)
	ink.append(col); ink.append(col); ink.append(top)
	idx.append(j); idx.append(j+1); idx.append(j+2)
	if d != Vector3.INF:
		v.append(d); ink.append(top)
		idx.append(j); idx.append(j+2); idx.append(j+3)

# Irregular flanks with matching cross sections. Each pair is fractional
# height and radius. A zero radius closes to one apex, not a split fan.
func _strata(p:Vector3, rise:Vector3, width:Vector3, depth:Vector3, sections:Array, dyes:Array, sides:=6, irregular:=.12) -> void:
	var prev := PackedVector3Array()
	for i in sides+1:
		var az := (i%sides)*TAU/sides+.34
		var rim := (width*cos(az)+depth*sin(az))*(1.+irregular*cos(az*3.+p.x))
		var row := PackedVector3Array()
		var da := az-PI/sides
		var normal := (width.normalized()*cos(da)+depth.normalized()*sin(da)).normalized()
		var shade := .152*(1.-normal.dot(key)) + .065*irregular*sin(p.z+da*3.)
		for k in sections.size():
			var s:Vector2 = sections[k]
			var vertex := p+rise*s.x+rim*s.y
			if s.y>0.: vertex += Y*(irregular*.07*rise.length()*sin(az*2.7+p.z)*s.y)
			row.append(vertex)
			if i==0 or k==0: continue
			var foot:Color = dyes[k-1].darkened(shade)
			var crown:Color = dyes[k].darkened(shade*.75)
			if s.y==0.: _face(prev[k-1],row[k-1],vertex,foot,crown)
			elif sections[k-1].y==0.: _face(row[k],prev[k],row[k-1],crown,foot)
			else: _face(prev[k-1],row[k-1],vertex,foot,crown,prev[k])
		prev=row

func _spar(a:Vector3,b:Vector3,r:float,hue:Color,sides:=4) -> void:
	var forward := (b-a).normalized()
	var w := forward.cross(Y if absf(forward.y)<.8 else X).normalized()*r
	var z := forward.cross(w)
	_strata(a,b-a,w,z,[Vector2(0,1),Vector2(1,1)],[hue.darkened(.17),hue],sides,0.)

func _prism(p:Vector3,w:Vector3,y:Vector3,z:Vector3,hue:Color,light:Color) -> void:
	for s:float in [-1.,1.]:
		var f := p+z*s
		_face(f-w-y,f+w-y,f+w+y,hue,light,f-w+y)
		f=p+w*s
		_face(f-z-y,f+z-y,f+z+y,hue.darkened(.21),light.darkened(.22),f-z+y)
		f=p+y*s
		var cap := light if s>0. else hue.darkened(.3)
		_face(f-w-z,f+w-z,f+w+z,cap,cap,f-w+z)

# Blue-green foothills. Crowns break the mist in groups of unequal age;
# sunlight catches only the upper tier of the narrowest firs.
func _taiga() -> void:
	var fir := [Vector2(0,0),Vector2(.16,1),Vector2(.55,.38),Vector2(.47,.67),Vector2(1,0)]
	var crown := [Vector2(0,0),Vector2(.35,.91),Vector2(.68,1.),Vector2(1,0)]
	var prev := PackedVector3Array()
	# The outer spine is 7–9 metres behind the foothill, so walking a
	# side trail separates the illuminated cleft from the foreground trees.
	for course in 2:
		var count := 81 if course==0 else 62
		for i in count+1:
			var j := i%count
			var az := j*360./count + 1.87*sin(j*2.7)+course*2.87
			var a := deg_to_rad(az)
			var d := _ray(az)
			var t := _ray(az+90.)
			var r := 45.11-course*7.26+sin(7.*a)*1.57
			var h := 10.1-3.19*course+2.35*sin(5.*a+course)+2.64*cos(3.*a-.34)+1.08*sin(9.*a+course)+.74*cos(az)
			var spine := _at(az,r,h)+t*(.33*cos(az*2.))
			var row := PackedVector3Array([_at(az,r-4.1,-.72),spine-d*2.81-Y*(h*.47+.4*cos(az)),spine])
			var low := Color("78ab9a") if course==0 else Color("4a8681")
			var mist := Color("699482") if course==0 else Color("326963")
			var high := Color("75a38c") if course==0 else Color("4d805f")
			if i:
				_face(prev[0],row[0],row[1],low,mist,prev[1])
				_face(prev[1],row[1],spine,mist,high.darkened(.094*sin(az*1.41)),prev[2])
			prev=row
			if i==count or course==1 and j%2==0: continue
			if (sin(az*.11)+sin(az*.39)>.07) or course==1:
				var tall := 1.91+2.27*absf(sin(az*1.187))
				var g := spine-Y*.72-d*.08
				var shade := Color("385d63") if course==1 else Color("507975")
				var tip := Color("adc584") if j%5==1 else Color("6d9d77")
				_strata(g,Y*tall+t*.14,t*tall*.244,d*tall*.214,fir,[mist,shade,tip.darkened(.2),shade,tip],3,.11)
			elif j%3!=1:
				var g := spine-Y*1.31
				var top := 2.85+.9*sin(az*.73)
				_strata(g,Y*top+t*.41,t*2.27,d*1.8,crown,[mist,Color("3c6d63"),Color("548864"),Color("99ae66")],5,.14)

# Secondary fracture horizon, not another row of the square stock boulders.
func _geodes() -> void:
	var cleavage := [Vector2(0,1.),Vector2(.55,.88),Vector2(.67,.94),Vector2(.83,.73),Vector2(1.,0)]
	for i in 11:
		var az := 11.+32.727*i+7.*cos(i*2.31)
		var p := _at(az,41.55+1.58*sin(i*1.3),-1.)
		var t := _ray(az+90.)
		var h := 15.4+3.8*cos(az*.12)
		for k in 4:
			var b := p+t*(k-1.5)*3.18+_ray(az)*(1.43*sin(i+k))
			var rise := Y*(h*(1. if k==1 else (.54+.24*absf(sin(i+1.92*k)))))+t*(2.61*cos(i*2.51)-.81*k)
			var u := 3.2-.44*k
			var tip := Color("d990eb") if k==1 else Color("a883bf")
			var vein := Color("9f78ba") if (k+i)%2==1 else Color("7970aa")
			_strata(b,rise,t*u,_ray(az)*u*.87,cleavage,[Color("795883"),Color("524570"),vein,Color("6b5488"),tip],5,.22)

# The port side of a skiff is visible between Chronos's roof spires.
# Two much smaller time couriers take the high route behind the gallery.
func _aerostats() -> void:
	var ribs := [Vector2(0,0),Vector2(.13,.5),Vector2(.39,.92),Vector2(.66,1),Vector2(.88,.71),Vector2(1,0)]
	for path:Vector3 in [Vector3(53.,18.7,1.),Vector3(143.,17.3,.77),Vector3(-116.,20.2,.56)]:
		var c := _at(path.x,41.5,path.y)
		var t := (_ray(path.x+90.)+Y*.037)*path.z
		var f := _ray(path.x)*path.z
		var up := Y*path.z
		var copper := Color("be7959")
		var sail := Color("edaa69")
		var hull := Color("554764")
		_strata(c-5.7*t,11.4*t,up*1.74,f*1.91,ribs,[hull,copper,sail,Color("ffd692"),copper,hull],10,0.)
		# Propulsion vanes; these taper into the envelope.
		for s:float in [-1.,1.]:
			_face(c-t*5.45,c-t*2.8+up*.13*s,c-t*4.68+up*2.01*s,hull,copper,c-t*5.82+up*1.66*s)
			_face(c-t*5.45,c-t*2.8+f*.08*s,c-t*4.68+f*2.11*s,hull,sail,c-t*5.82+f*1.76*s)
		for j in [1,2,3,4]:
			var r:Vector2=ribs[j]
			var p := c+t*(11.4*r.x-5.7)
			_strata(p-.087*t,t*.174,up*1.775*r.y,f*1.941*r.y,[Vector2(0,1),Vector2(1,1)],[hull,copper],10,0.)
		var keel := c-up*2.73+t*.72
		_prism(keel,t*1.8,up*.32,f*.53,hull,copper)
		for k in 5:
			var p := keel+t*(k-2.)*.61-f*.55
			_face(p-.19*t-.121*up,p+.19*t-.121*up,p+.19*t+.12*up,sail,Color("ffe2ae"),p-.19*t+.12*up)
		for s:float in [-1.,1.]:
			_spar(keel+t*1.4*s,c+t*(2.*s+.67)-up*1.25,.061*path.z,hull)

# Isolated glacier horns, leaving the central and southern aurora open.
func _nunataks() -> void:
	var crest := [Vector2(0,1.),Vector2(.5,.71),Vector2(.68,.47),Vector2(.73,.41),Vector2(1,0)]
	for az:float in [-148.,-97.,-61.,-33.,23.,78.,111.,174.]:
		var p := _at(az,43.,-1.)
		var t := _ray(az+90.)
		for j in 3:
			var h := 16.3+2.72*sin(az*1.3)+2.43*cos(az*2.3)-absf(j-1.)*3.43+2.51*cos(j*1.7+az)
			var x := p+t*(j-1.)*4.71
			var rise := Y*h+t*(3.28*sin(az)+2.81*sin(j+az))
			_strata(x,rise,t*(9.2 if j==1 else 5.34),_ray(az)*3.82,crest,[Color("4e7494"),Color("43668d"),Color("739dc3"),Color("accce1"),Color("e2f5ff")],6,.24)

# Mesas with iron-rich bands, lit cornices and detached wind-cut buttes.
func _badlands() -> void:
	var mesa := [Vector2(0,1.3),Vector2(.4,.96),Vector2(.56,.71),Vector2(.61,.72),Vector2(.9,.65),Vector2(.94,.73),Vector2(1,.68),Vector2(1,0)]
	for az:float in [-164.,-136.,-101.,-59.,-25.,2.,47.,71.,123.,155.,181.]:
		var p := _at(az,41.45,-1.)
		var t := _ray(az+90.)
		var h := 12.52+4.98*sin(az*.082)
		var dye := [Color("aa6049"),Color("b2684d"),Color("854554"),Color("c27851"),Color("974251"),Color("d37543"),Color("faa863"),Color("d37b55")]
		_strata(p,Y*h+t*1.53,t*(7.6+2.6*cos(az*.29)),_ray(az)*4.04,mesa,dye,7,.16)
		if az in [-164.,-101.,-25.,47.,123.,155.]:
			var u := 1.78+.67*sin(az*.47)
			_strata(p+t*7.68-_ray(az)*2.,Y*(h*.82+2.2*sin(az))-t*.66,t*u,_ray(az)*2.1,mesa,dye,5,.11)
		else:
			var front := p-_ray(az)*3.11-t*2.77
			_strata(front,Y*h*.47+t*.34,t*5.17,_ray(az)*2.7,mesa,dye,5,.11)

# Tide sound. Low headlands, paired lamps between village roofs and the
# high gaffs of three coasters on different bearings beyond the ferry pier.
func _sound() -> void:
	var bank := [Vector2(0,1.3),Vector2(.44,1),Vector2(.61,.71),Vector2(.87,.64),Vector2(1,0)]
	var dye := [Color("365968"),Color("416776"),Color("527889"),Color("638391"),Color("939790")]
	for az:float in [-160.,-127.,-103.,-65.,-37.,-18.,11.,48.,82.,114.,137.,175.]:
		var north := cos(deg_to_rad(az))>.67
		var p := _at(az,42.85,-1.)
		var t := _ray(az+90.)
		var f := _ray(az)
		var h := 6.1+2.6*cos(az*.159)+(3.7 if north else 0.)
		_strata(p,Y*h+t*2.7,t*8.15,f*4.32,bank,dye,7,.2)
		if az in [-160.,-103.,-37.,11.,82.,137.]:
			for k in 5:
				var tall := 1.81+1.36*absf(sin(k*3.93+az))
				var c := p+t*(1.9+(k-2.)*1.72)+Y*(h*(1. if k==2 else .818)+tall*.46)-f*.91
				_prism(c-Y*1.65,t*.831,Y*1.66,f*.94,Color("3b5e74"),Color("82929c"))
				_strata(c,Y*(.91 if k!=2 else 1.8),t*1.18,f*1.29,[Vector2(0,1),Vector2(1,0)],[Color("734a55"),Color("b97865")],4,.0)
				for s:float in [-1.,1.]:
					var w := c+t*s*.341-f*.956-Y*.69
					_face(w-t*.115-Y*.173,w+t*.115-Y*.173,w+t*.115+Y*.173,Color("ee9b56"),Color("ffdaa2"),w-t*.115+Y*.173)
	for route:Vector3 in [Vector3(152.,37.,.91),Vector3(-46.,41.,1.16),Vector3(-141.,43.,.59),Vector3(33.,36.,.78)]:
		var az := route.x
		var p := _at(az,route.y,-.32)
		var t := (_ray(az+90.)+_ray(az)*.24)*route.z
		var f := _ray(az)*route.z
		var up := Y*route.z
		_strata(p,up*1.68,t*4.85,f*1.36,[Vector2(0,.71),Vector2(.87,1),Vector2(1.,1.)],[Color("1e3e52"),Color("78434c"),Color("b57a54")],8,.05)
		for j in 2:
			var mast := p+t*(1.31-j*3.33)+up*1.55
			var height := 9.83-j*2.27
			var top := mast+up*height
			_spar(mast,top,route.z*.112,Color("5c4053"))
			var cloth := Color("f5cea1") if j==0 else Color("cd8060")
			var shade := Color("9d6171") if j==1 else Color("a28991")
			var tack := mast+up*1.45+t*.11
			var clew := mast+up*1.27+t*3.15
			var head := top-up*1.09+t*.106
			var fold := head.lerp(clew,.6)-f*.48-up*.65
			_face(tack,clew,fold,shade,cloth)
			_face(tack,fold,head,cloth,shade.lightened(.31))
			_face(fold,clew,head,shade,cloth)
			_face(top,top+up*(-.44),top+t*1.45-up*.16,Color("b7524e"),Color("f3a965"))
			_spar(mast+up*1.4,clew+t*.2,route.z*.073,Color("785852"))
		_face(p+up*3.1-t*4.48,p+up*2.74-t*2.28,p+up*7.7-t*2.29,Color("b28472"),Color("f7c7a8"))

# Basalt columns rise into the low shelf, each flank angled away from
# the central break in the weather; cold streaks pick out the wet edges.
func _squall() -> void:
	var hex := [Vector2(0,1.25),Vector2(.24,1.07),Vector2(.94,.89),Vector2(1,.79),Vector2(1,0)]
	var dyes := [Color("455a76"),Color("465a7b"),Color("292f52"),Color("6d8baf"),Color("6c91b4")]
	for az:float in [-160.,-119.,-78.,-53.,8.,38.,62.,95.,136.,186.]:
		var p := _at(az,40.,-2.)
		var t := _ray(az+90.)
		var f := _ray(az)
		var h := 13.7+4.1*sin(az*.113)
		for i in 5:
			var n := float(i-2)
			var mouth := p+t*(n*2.78)+f*(2.03*cos(n*2.+az))
			var rise := Y*(h-absf(n)*2.42+1.09*cos(i+az))+t*(2.43*sin(az*.1))
			var wide := 2.441+.321*cos(az+i)
			_strata(mouth,rise,t*wide,f*wide,hex,dyes,5,.14)
			if absf(n)<1.:
				var c := mouth+rise*.92-f*1.92
				_face(c-t*.12,c+t*.12,c+t*.07-rise*.42,Color("92b7ef"),Color("3d527b"),c-t*.065-rise*.42)

# Forest karst: warm exposed resin capped by flat, layered cloud forest.
func _karst() -> void:
	var pillar := [Vector2(0,1.2),Vector2(.48,.69),Vector2(.77,.74),Vector2(.94,.86),Vector2(1,0)]
	var umbrella := [Vector2(0,0),Vector2(.41,.86),Vector2(.51,1),Vector2(.83,.74),Vector2(1,0)]
	for i in 12:
		var az := 6.+30.*i-8.*cos(1.37*i)
		var p := _at(az,40.29+sin(i*1.2)*2.,-1.)
		var t := _ray(az+90.)
		var f := _ray(az)
		var h := 11.31+3.25*cos(az*.12)+2.58*sin(az*.66)
		var crest := p+Y*h+t*(2.45*sin(az*1.34))
		_strata(p,crest-p,t*6.46,f*4.58,pillar,[Color("696e4b"),Color("8b6a48"),Color("865544"),Color("bd8a4c"),Color("8e8d42")],7,.13)
		var n := 1+i%3
		for j in n:
			var spread := j-(n-1.)*.5
			var trunk := crest+t*spread*3.31-f*cos(j+az)-Y*2.1
			var cap := trunk+Y*(3.99+1.83*sin(i*1.81+j*2.5))+t*spread*1.06
			var width := 3.74+1.34*cos(az+j)
			_spar(trunk,cap,.44,Color("674d44"))
			if i%2==1:
				var fork := cap+t*(width*.69)-Y*.14
				_spar(trunk.lerp(cap,.41),fork,.22,Color("704c35"))
				_strata(fork-Y*.23,Y*1.93,t*2.27,f*2.1,umbrella,[Color("566140"),Color("42705b"),Color("886143"),Color("859d57"),Color("d79f59")],5,.17)
			if i%3!=0:
				for k in 2:
					var root := cap+t*(width*(.43+.16*k))-f*1.49+Y*.92
					var end := root-Y*(2.72+3.82*absf(sin(i+j+k)))+t*.38
					_strata(root,end-root,t*.141,f*.124,[Vector2(0,1),Vector2(.48,.84),Vector2(1,0)],[Color("835539"),Color("c2783e"),Color("ffd890")],3,.0)
			var lip := Color("ce9d3e") if (i+j)%3==0 else Color("9caa4d")
			_strata(cap-Y*.46,Y*(2.6+.77*cos(az+j)),t*width,f*3.33,umbrella,[Color("3e634c"),Color("497352"),Color("936d41"),lip,Color("ebbf62")],6,.17)

# Only side and return sightlines receive orbital relays. Keep a wide
# clear sector looking through the lounge at the original ringed planet.
func _relays() -> void:
	var barrel := [Vector2(0,0),Vector2(.08,.84),Vector2(.22,1),Vector2(.75,1),Vector2(.92,.84),Vector2(1,0)]
	var dye := [Color("785049"),Color("be784d"),Color("af9b84"),Color("c2ccc0"),Color("e79d5e"),Color("ffeac7")]
	for loc:Vector3 in [Vector3(-116.,11.1,.69),Vector3(-161.,9.2,.51),Vector3(144.,13.4,.74),Vector3(68.,10.4,.89)]:
		var az := loc.x
		var p := _at(az,42.4,loc.y)
		var f := _ray(az)*loc.z
		var t := _ray(az+90.).rotated(f.normalized(),.41*sin(az))*loc.z
		var y := (Y*loc.z).rotated(f.normalized(),.41*sin(az))
		var axle := (y+f*.42)
		var cold := Color("78b3c2")
		var metal := Color("4a606b")
		_strata(p-axle*2.,axle*4.,t*.82,f*.89,barrel,dye,8,0.)
		_spar(p-t*6.,p+t*6.,.12*loc.z,metal)
		for s:float in [-1.,1.]:
			var wing := p+t*3.93*s
			_prism(wing,t*2.14,y*1.52,f*.113,Color("2c394a"),Color("5586a5"))
			for j in 6:
				var c := wing+t*(j-2.5)*.696-f*.136
				_face(c-y*1.52-t*.046,c-y*1.52+t*.046,c+y*1.52+t*.046,metal,cold,c+y*1.52-t*.046)
			for k in [-1.,0.,1.]:
				var c := wing+y*1.49*float(k)-f*.166
				_face(c-t*2.14-y*.046,c+t*2.14-y*.046,c+t*2.14+y*.046,metal,Color("cf9b6b"),c-t*2.14+y*.046)
			_spar(p+axle*1.03*s,p+axle*1.26*s,.91*loc.z,Color("eed49d"),8)
		_spar(p+axle*1.91,p+axle*3.07,.098*loc.z,metal)
		_strata(p+axle*2.5,axle*.61,t*.86,f*.92,[Vector2(0,0),Vector2(.63,.91),Vector2(1,1)],[metal,cold,Color("ffe9c2")],7,0.)
		_spar(p+axle*2.76,p+axle*3.76,.105*loc.z,Color("f7ad6e"))

# A tilted brass armillary, held on a floating island of lapis. The axis,
# three mutually inclined bands and tiny moon are real solids, not billboards.
# Avoid the northern telescope's central meridian and the moon at -22°.
func _latitude() -> void:
	var basalt := [Vector2(0,0),Vector2(.42,.51),Vector2(.69,.75),Vector2(.93,1),Vector2(1,.94),Vector2(1,0)]
	var layers := [Color("24203e"),Color("453764"),Color("2a345d"),Color("51527b"),Color("94809d"),Color("53588b")]
	var amber := Color("f5bd73")
	var blue := Color("79cbe1")
	var rock := Color("4b4666")
	var star := Color("ffe3a2")
	for loc:Vector3 in [Vector3(39.,12.8,.73),Vector3(105.,15.2,.55),Vector3(153.,10.9,.94),Vector3(-148.,11.,.69),Vector3(-91.,14.1,.83),Vector3(-55.,11.7,.54)]:
		var az := loc.x
		var p := _at(az,41.3,loc.y)
		var f := _ray(az)*loc.z
		var t := _ray(az+90.)*loc.z
		var y := Y*loc.z
		_strata(p-y*8.6+t, y*8.6-t,t*4.74,f*3.64,basalt,layers,8,.21)
		for j in 3:
			var c := p+t*(5.32+j*1.47)-y*(1.71+3.26*sin(j+az))
			var h := 2.67-.63*j
			_strata(c-y*h,y*h+t*.45,t*h*.48,f*h*.39,basalt,layers,5,.22)
		if az==153. or az==-91.:
			var globe := p+y*4.87
			var axis := y*.91+t*.414
			var crosspiece := t*.91-y*.414
			_spar(globe-axis*5.61,globe+axis*4.77,.124*loc.z,amber)
			_arc(globe,crosspiece*4.13,axis*4.13,amber,.14)
			_arc(globe,f*3.65,axis*3.65,blue,.11)
			_arc(globe,crosspiece*4.49,(f*.87+y*.49)*4.49,amber,.127)
			_strata(globe-y*1.17,y*2.34,t*1.11,f*1.11,[Vector2(0,0),Vector2(.22,.82),Vector2(.5,1),Vector2(.77,.83),Vector2(1,0)],[rock,Color("507fbc"),blue,Color("cdeffc"),star],8,0.)
			for j in 12:
				var a := j*PI/6.
				var d := axis*cos(a)+crosspiece*sin(a)
				_spar(globe+d*4.11,globe+d*(4.69 if j%3==0 else 4.38),.096*loc.z,star,3)
		else:
			var h := 6.14+2.01*sin(az)
			_strata(p,y*h,t*1.83,f*1.61,[Vector2(0,1.31),Vector2(.061,1),Vector2(.71,.91),Vector2(.77,1.1),Vector2(1.,0)],[rock,Color("615c83"),Color("312d56"),amber,Color("5281a7")],8,.0)
			for i in 5:
				var a := (i-2.)*.61
				var w := t*(1.62*sin(a))-f*(1.51*cos(a))
				var c := p+w+y*(h*.446)
				var d := (t*cos(a)+f*sin(a))*.149
				_face(c-d-y*.917,c+d-y*.917,c+d+y*.917,amber,star,c-d+y*.917)
			_spar(p+y*h,p+y*(h+1.79),.111*loc.z,star)

func _arc(c:Vector3,a:Vector3,b:Vector3,dye:Color,r:float) -> void:
	var count := 26
	var ahead := a.cross(b).normalized()*r
	for j in count:
		var t := TAU*j/count
		var u := TAU*(j+1)/count
		var d := a*sin(t)+b*cos(t)
		var e := a*sin(u)+b*cos(u)
		var p := c+d
		var q := c+e
		var w := d.normalized()*r
		var z := e.normalized()*r
		var lit := dye.darkened(.2-.17*cos(t))
		_face(p+w,q+z,q+ahead,lit,lit.darkened(.31),p+ahead)
		_face(p+ahead,q+ahead,q-z,lit.darkened(.34),lit,p-w)
		_face(p-w,q-z,q-ahead,lit,lit.lightened(.11),p-ahead)
		_face(p-ahead,q-ahead,q+z,lit.lightened(.14),lit,p+w)
