extends Node

# World-side trim on the extraction fixtures, not a change to Art.product.
# All parts share the existing opaque goods finish (grain, alloy response and
# the glass/emission channel). No lights, timers, idle callbacks or save state.
const GOODS := preload("res://scripts/expedition_products.gd")
const F := preload("res://scripts/goods_finish.gd")
const LOD := preload("res://scripts/goods_lod.gd")
const DRIVER := "FieldSettings"
const TRIM := "SpecimenBezel"
const Y := Vector3.UP
const GLASS := Vector4(.09, .31, .155, .39)
const DIA := Vector4(.12, .29, .225, .47)
# Sector count, seating height, foot / case / fillet / enamel / marker.
# Heights come directly from the three fixed product seats in Expedition.
const STYLE := {
	1: [18, .249, "334139","557953","bb8b51","235447","77d7b6"],
	2: [8,  .629, "2c273a","635377","ad835d","392d4f","bf9fe6"],
	3: [24, .249, "21314a","346a71","cc9258","243e5a","7cd8cc"],
	5: [12, .329, "22374e","4e779a","b7cdd7","284868","8ed5ea"],
	6: [16, .329, "3b3234","447971","c07748","2f5653","84c9bd"],
	7: [16, .329, "334549","79654a","aa7850","235955","70c4bb"],
	8: [8,  .329, "25263d","505673","b88256","293550","b59fe8"],
	9: [20, .329, "303829","687a46","c8863f","22463c","efaf46"],
	10:[24, .329, "263c3c","bda987","b85832","375858","87c7bf"],
	11:[24, .329, "282638","514e76","b88750","302d50","d4bdf1"]
}

var district: int
var deposits: Dictionary
var grades := {}
var cases := {}
var bias := 1.
var pending := false
var prize: MeshInstance3D

static func apply(app, id: int, q: int) -> void:
	if not STYLE.has(id) or not is_instance_valid(app.level) or not is_instance_valid(app.world): return
	if int(app.s.world) != id: return
	if app.level.has_node(DRIVER):
		adjust_quality(app,id,q)
		return
	var field = new()
	field.name = DRIVER
	field.district = id
	field.deposits = app.world.deposits
	for key in field.deposits:
		var site: Dictionary = field.deposits[key]
		field.grades[key] = clampi(int(app.g.items[site.k].rarity),1,5)
	app.level.add_child(field)
	field._quality(q)
	field._sync()
	if id >= 5:
		field._vault(app.world.reward_holder, int(app.g.items[app.world.cfg.relic].rarity))
	app.level.child_entered_tree.connect(field._entered)

static func adjust_quality(app, id: int, q: int) -> void:
	if not STYLE.has(id) or not is_instance_valid(app.level): return
	var field = app.level.get_node_or_null(DRIVER)
	if field and field.district == id: field._quality(q)

func _quality(q: int) -> void:
	bias = [.36,.68,1.][clampi(q,0,2)]
	if is_instance_valid(prize): prize.lod_bias = bias
	for site in deposits.values():
		if not is_instance_valid(site.node): continue
		var m := site.node.get_node_or_null(TRIM) as MeshInstance3D
		if m: m.lod_bias = bias

# Both refresh() implementations attach an empty group to level BEFORE they
# assign d.node and populate it. Coalesce all entrants from that refresh, then
# look only at the 10/19 registered sites. Never retain a just-freed group.
func _entered(child: Node) -> void:
	if pending or child.get_class() != "Node3D" or child.get_child_count() != 0: return
	pending = true
	_sync.call_deferred()

func _sync() -> void:
	pending = false
	if not is_inside_tree() or get_parent().is_queued_for_deletion(): return
	for key in grades:
		var site: Dictionary = deposits[key]
		if not is_instance_valid(site.node): continue
		var stand: Node3D = site.node
		if stand.is_queued_for_deletion() or stand.get_parent() != get_parent() or stand.has_node(TRIM): continue
		var fixtures: Array[GeometryInstance3D] = []
		var body := false
		var known := false
		for n in stand.get_children():
			if n is StaticBody3D and n.get_meta("use","") == "mine:" + str(key): body = true
			if district == 2:
				# Keep the entire approved octagonal casting, fasteners and lens.
				if n is MeshInstance3D and n.name == "OrePedestal": known = true
				continue
			# Product meshes are nested inside Art.product's own group. Only the
			# direct, anonymous, legacy foot primitives are replaced visually.
			if n.get_child_count() or n.get_script() != null or not String(n.name).begins_with("@"): continue
			if n is MeshInstance3D:
				if n.mesh is TorusMesh:
					known = true
					fixtures.append(n)
				elif n.mesh is CylinderMesh or (district == 1 and n.mesh and n.mesh.resource_path.contains("Rock_Medium_1")):
					fixtures.append(n)
			elif n is MultiMeshInstance3D and n.multimesh and (n.multimesh.mesh is SphereMesh or n.multimesh.mesh is BoxMesh):
				fixtures.append(n)
		if not body or not known: continue
		_fit(stand,grades[key])
		for fixture in fixtures: fixture.hide()

func _vault(holder: Node3D, grade: int) -> void:
	if not is_instance_valid(holder) or holder.has_node(TRIM): return
	# Seat a shallow version in the existing vault lip. It inherits the
	# genuine holder's rotation/claim visibility, never the label or collider.
	for n in holder.get_parent().get_children():
		if not (n is MeshInstance3D and n.mesh is TorusMesh): continue
		if not is_equal_approx(n.position.y,.98) or not is_equal_approx(n.scale.x,1.53): continue
		prize = _fit(holder,grade)
		prize.scale = Vector3(1.63,.24,1.63)
		prize.position.y = -.080
		n.hide()
		break

func _fit(stand: Node3D, grade: int) -> MeshInstance3D:
	if not cases.has(grade):
		_palette(grade)
		cases[grade] = LOD.combine(_build(true),_build(false))
	var m := MeshInstance3D.new()
	m.name = TRIM
	m.mesh = cases[grade]
	m.material_override = GOODS.product_material()
	m.lod_bias = bias
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.add_child(m)
	return m

# Units below are metres, measured from the unmodified pickup group origin.
# The same profile is shared by all sites of a grade in this one district.
var tool: SurfaceTool
var detail: bool
var grade_no: int
var nseg: int
var deck: float
var width: float
var foot: Color
var body_tint: Color
var trim: Color
var enamel: Color
var glint: Color
var stone: Color

func _palette(grade: int) -> void:
	var spec: Array = STYLE[district]
	grade_no = grade
	deck = spec[1]
	width = .738 if district == 2 else 1.
	foot = Color(spec[2])
	body_tint = Color(spec[3])
	trim = Color(spec[4])
	enamel = Color(spec[5])
	glint = Color(spec[6])
	stone = glint
	if grade == 3:
		trim = trim.lerp(Color("ebbc78"),.36)
		stone = Color("f5ca87")
	elif grade >= 4:
		trim = trim.lerp(Color("edba67"),.68)
		stone = Color("ffdea0") if grade == 4 else Color("ff9c6d")

func _build(full: bool) -> Array:
	detail = full
	nseg = int(STYLE[district][0])
	if not full and nseg >= 16: nseg /= 2
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell()
	_ornaments()
	_readout()
	tool.index()
	var arrays := tool.commit_to_arrays()
	tool = null
	return arrays

func _dir(t: float) -> Vector3:
	return Vector3(sin(t),0.,cos(t))

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color, finish: Vector4) -> void:
	var normal := (b-a).cross(c-a).normalized()
	tool.set_color(tint)
	tool.set_uv(Vector2(finish.z,finish.w))
	tool.set_uv2(Vector2(finish.x,finish.y))
	tool.set_normal(normal)
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(b)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, finish: Vector4) -> void:
	_tri(a,b,c,tint,finish)
	_tri(a,c,d,tint,finish)

func _band(r: float, y: float, s: float, z: float, tint: Color, finish: Vector4) -> void:
	for i in nseg:
		var left := _dir((i-.5)*TAU/nseg)*width
		var right := _dir((i+.5)*TAU/nseg)*width
		_quad(left*r+Y*y,right*r+Y*y,right*s+Y*z,left*s+Y*z,tint,finish)

func _shell() -> void:
	var base := -.127 if district in [1,3] else -.024
	var radius := .45
	var surface := F.STEEL
	match district:
		1,9:
			radius = .395
			surface = F.WOOD
		2:
			# Bridge the old 16.6 cm air gap without moving the ore or casting.
			base = .461
			radius = .303
		3,8,11: surface = F.STONE
		5: surface = F.CERAMIC
		6: radius = .422
		7: surface = F.WOOD
		10:
			radius = .42
			surface = F.CERAMIC
	var rim := deck-.122
	var edge := deck-.021
	if district == 2:
		_band(radius,base,.299,rim,foot,F.STEEL)
	elif detail:
		_band(radius,base,radius,base+.061,foot,surface)
		_band(radius,base+.061,.353,rim-.025,body_tint,surface)
		_band(.353,rim-.025,.408,rim-.019,foot,F.STEEL)
		_band(.408,rim-.019,.426,rim,trim,F.BRASS)
	else:
		_band(radius,base,.426,rim,body_tint,surface)
	if district == 2: _band(.299,rim,.426,rim,trim,F.BRASS)
	_band(.426,rim,.426,deck-.055,enamel,F.CERAMIC)
	_band(.426,deck-.055,.452,deck-.041,trim,F.BRASS)
	_band(.452,deck-.041,.441,edge,body_tint,surface)
	_band(.441,edge,.319,edge,enamel,F.CERAMIC)
	# A narrow horizontal glass inlay, never a luminous hoop through a find.
	_band(.319,edge,.298,deck-.012,glint,GLASS)
	if detail or grade_no >= 3:
		_band(.298,deck-.012,.282,deck-.012,trim,F.BRASS)
		_band(.282,deck-.012,.27,deck,foot,surface)
	else:
		_band(.298,deck-.012,.27,deck,foot,surface)
	for i in nseg:
		var a := _dir((i-.5)*TAU/nseg)*width*.27
		var b := _dir((i+.5)*TAU/nseg)*width*.27
		_tri(a+Y*deck,b+Y*deck,Y*deck,foot,surface)

# Faceted lozenges are raised parts, not transparent decals or particles.
func _kite(p: Vector3, u: Vector3, v: Vector3, lift: Vector3, tint: Color, finish: Vector4) -> void:
	if u.cross(v).dot(lift)<0.: v = -v
	_tri(p+u,p+v,p+lift,tint,finish)
	_tri(p+v,p-u,p+lift,tint.lightened(.11),finish)
	_tri(p-u,p-v,p+lift,tint.darkened(.11),finish)
	_tri(p-v,p+u,p+lift,tint,finish)

func _line(a: Vector3, b: Vector3, w: float, tint: Color, finish: Vector4) -> void:
	var side := Y.cross(b-a).normalized()*w*.5
	_quad(a-side,b-side,b+side,a+side,tint,finish)

func _readout() -> void:
	var faces := 4 if nseg%4 == 0 else 3
	var level := deck-.088
	# One to five physical stones. Gold lift at III, raised crowns at IV/V:
	# count and silhouette still work in low quality and without colour.
	for j in faces:
		var axis := TAU*j/faces
		for k in grade_no:
			var t := axis+(k-(grade_no-1)*.5)*.136
			var d := _dir(t)
			var tangent := Y.cross(d)
			var angle := fposmod(t+PI/nseg,TAU/nseg)-PI/nseg
			var r := .426*width*cos(PI/nseg)/cos(angle)
			var p := d*(r+.003)+Y*level
			_kite(p, tangent*.021*width, Y*.023, d*.013,stone,DIA)
		if grade_no>=4:
			var d := _dir(axis)
			var side := Y.cross(d)
			var center := d*.378*width+Y*(deck-.013)
			_kite(center,side*.037*width,d*.053*width,Y*.039,trim,F.BRASS)
			_kite(center+Y*.027,side*.022*width,d*.029*width,Y*.026,stone,DIA)

func _ornaments() -> void:
	var count: int = {1:9,2:4,3:12,5:6,6:8,7:8,8:4,9:10,10:8,11:8}[district]
	var ledge := deck-.017
	for i in count:
		var t := TAU*(i+.5)/count
		var d := _dir(t)
		var side := Y.cross(d)
		var p := d*.379*width+Y*ledge
		match district:
			1,9:
				# Enamel leaf rosette vs. overlapping resin scales.
				var leaf := body_tint if district == 1 else trim
				var skew := .033 if district == 1 else -.019
				_kite(p,side*.063,d*.082+side*skew,Y*.027,leaf,F.ORGANIC if district == 1 else F.BRASS)
				if detail:
					_kite(p+Y*.022,side*.014,d*.042+side*skew*.5,Y*.017,glint,GLASS)
					_kite(d*.407+Y*(deck-.118),side*.051,d*.021+Y*.068,d*.064,trim,F.BRASS)
			2:
				# Faceted chuck jaws on the original octagonal ore pedestal.
				_kite(p,side*.059,d*.05,Y*.029,body_tint,F.STEEL)
				if detail: _kite(p+Y*.018,side*.015,d*.033,Y*.024,trim,F.BRASS)
			3:
				# Twelve brass hour indexes with blue half-minute cuts.
				_line(p-d*.045,p+d*.041,.026 if i%3==0 else .015,trim,F.BRASS)
				if detail:
					for k in [-1,1]:
						var u := _dir(t+k*TAU/36.)
						_line(u*.398+Y*ledge,u*.429+Y*ledge,.009,glint,GLASS)
			5:
				# Each tip branches twice: six true frost dendrites.
				_line(p-d*.055,p+d*.048,.018,trim,F.STEEL)
				if detail:
					for k in [-1,1]:
						_line(p,p+d*.031+side*.037*k,.012,glint,GLASS)
						_line(p-d*.035,p-d*.013+side*.023*k,.009,trim,F.STEEL)
			6:
				# Oxidised pressure flange with eight copper lock plates.
				_kite(p,side*.066,d*.054,Y*.024,trim,F.BRASS)
				if detail:
					_kite(p+Y*.018,side*.027,d*.026,Y*.021,foot,F.STEEL)
					_line(p-side*.013+Y*.041,p+side*.013+Y*.041,.008,glint,GLASS)
			7:
				# Paired lengths of crossed, waxed mooring line.
				var cord := Color("ceb385")
				_line(p-side*.063-d*.035,p+side*.064+d*.032,.021,cord,F.FABRIC)
				if detail:
					_line(p-side*.063+d*.032+Y*.003,p+side*.064-d*.035+Y*.003,.019,trim,F.FABRIC)
					_kite(p+Y*.005,d*.026,side*.026,Y*.018,glint,GLASS)
			8:
				# Isolated pairs of grounding contacts and a bent conductor.
				_line(p-side*.113+d*.021,p-side*.018-d*.023,.022,trim,F.BRASS)
				_line(p-side*.018-d*.023,p+side*.029+d*.021,.022,trim,F.BRASS)
				_line(p+side*.029+d*.021,p+side*.116-d*.025,.022,trim,F.BRASS)
				if detail:
					for k in [-1,1]:
						_kite(p+side*k*.118,side*.025,d*.026,Y*.021,glint,GLASS)
			10:
				# Orange index paint and recessed grille strips in almond enamel.
				_line(p-side*.083,p+side*.083,.084,body_tint,F.CERAMIC)
				if i%2 == 0:
					_line(p-side*.063+Y*.003,p+side*.063+Y*.003,.037,trim,F.CERAMIC)
				elif detail:
					for k in range(-2,3):
						var slit := p+side*.026*k+Y*.003
						_line(slit-d*.022,slit+d*.022,.011,foot,F.STEEL)
			11:
				# Long and short rays of the observatory compass rose.
				_kite(p,side*.046,d*(.060 if i%2==0 else .038),Y*.016,trim,F.BRASS)
				if detail:
					_kite(p+Y*.013,side*.014,d*.018,Y*.012,glint,GLASS)
