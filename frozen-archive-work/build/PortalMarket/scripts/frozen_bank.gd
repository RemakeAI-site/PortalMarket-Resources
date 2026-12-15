extends Node3D

## «Шёлковый лёд»: polar depository, ID 5 only. All static castings and
## their lower LODs are built offline. The gameplay owner assigns actions,
## restores puzzle state and grants items; this node never edits a save.
const ATLAS := "res://scripts/frozen_bank_atlas.res"
const EXTRACTOR := Vector3(2.65, 1.30, -20.40)
const READER := Vector3(-2.35, 1.12, -26.95)
const DECK := 2.86
const END := -22.50
const START := -17.70
const SIGNS := [-1.,1.]

var _parts := {}
var _grade := 0
var _goal := 0.
var _opening := 0.
var _empty := false
var _phase := 0.
var _active := false

static func build(_a, root:Node3D, q:int) -> Node3D:
	if root.has_node("FrozenBank"):
		quality(null,root,q)
		return root.get_node("FrozenBank") as Node3D
	var bank := new()
	bank.name = "FrozenBank"
	root.add_child(bank)
	bank._fit()
	bank._install(q)
	return bank

func _body(tag:String, where:Vector3 = Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = tag
	b.position = where
	b.collision_mask = 0
	add_child(b)
	return b

func _block(body:StaticBody3D, centre:Vector3, size:Vector3, rot:float = 0.) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = centre
	collider.rotation.x = rot
	body.add_child(collider)

func _stair_side(body:StaticBody3D,x:float,width:float) -> void:
	# Vertical end cut, so the bottom newel never juts into the cross aisle.
	var poly:=ConvexPolygonShape3D.new()
	var pts:=PackedVector3Array()
	for s:float in SIGNS:
		for corner:Vector2 in [Vector2(-.04,START),Vector2(.992,START),Vector2(DECK+.97,END),Vector2(-.04,END)]:
			pts.append(Vector3(x+s*width*.5,corner.x,corner.y))
	poly.points=pts
	var collider:=CollisionShape3D.new()
	collider.shape=poly
	body.add_child(collider)

func _fit() -> void:
	var room := _body("PolarShell")
	# Separate entrance jambs: a completely open passage along x=0.
	_block(room,Vector3(0,-.076,-21.94),Vector3(11.62,.20,13.07))
	_block(room,Vector3(0,3.33,-28.11),Vector3(11.91,7.,.53))
	_block(room,Vector3(0,3.94,-15.86),Vector3(3.21,1.87,1.03))
	var walk := _body("Gallery")
	_block(walk,Vector3(0,DECK-.135,-25.83),Vector3(7.10,.27,1.94))
	_block(walk,Vector3(0,DECK+.48,-24.91),Vector3(6.88,1.05,.105))
	_block(walk,Vector3(0,DECK+.48,-26.74),Vector3(10.88,1.05,.105))
	var angle := atan2(DECK-.024,START-END)
	var length := Vector2(START-END,DECK-.024).length()
	var step_axis := Vector3.UP.rotated(Vector3.RIGHT,angle)
	var rack := _body("ColdStorage")
	for s:float in SIGNS:
		_block(room,Vector3(s*5.684,3.12,-21.91),Vector3(.58,6.55,12.76))
		_block(room,Vector3(s*3.55,2.1,-15.96),Vector3(4.05,4.4,1.08))
		# Single ramp per flight follows the upper tread edges. Visible
		# steps have no individual colliders that could catch the player.
		var mid := Vector3(s*4.34,(DECK+.024)*.5,(START+END)*.5)
		_block(walk,mid-step_axis*.118,Vector3(2.11,.236,length+.02),angle)
		_stair_side(walk,s*3.39,.116)
		_block(walk,Vector3(s*4.34,DECK-.125,-24.64),Vector3(2.06,.25,4.31))
		_block(walk,Vector3(s*5.23,DECK+.48,-24.64),Vector3(.418,1.05,4.31))
		_stair_side(walk,s*5.20,.39)
		_block(walk,Vector3(s*3.39,DECK+.48,-23.69),Vector3(.116,1.05,2.42))
		_block(walk,Vector3(s*4.37,.18,-20.56),Vector3(2.01,.36,3.94))
		_block(rack,Vector3(s*4.40,1.24,-24.62),Vector3(1.97,2.48,4.42))
		_block(rack,Vector3(s*2.65,1.24,-21.13),Vector3(1.29,2.48,1.31))
		_block(rack,Vector3(s*2.55,1.22,-27.65),Vector3(1.62,2.44,.80))
	_block(rack,Vector3(0,1.30,-27.76),Vector3(3.30,2.61,.62))
	# Keep the entire front faces hittable. Both targets are standard
	# StaticBody3D objects for the game's existing ray and touch systems.
	var machine := _body("Extractor",EXTRACTOR)
	_block(machine,Vector3(0,-.12,0),Vector3(1.09,1.68,.31))
	var reader := _body("KeyReader",READER)
	_block(reader,Vector3(0,-.33,0),Vector3(.92,1.62,.62))

func set_extractor(progress:float,spent:bool) -> void:
	_goal = clampf(progress,0.,1.)
	if _empty == spent: return
	_empty = spent
	if _parts.has("Specimen"):
		_parts.Specimen.visible = not spent
	if _paint: _paint.set_shader_parameter(&"depleted",1. if spent else 0.)

func _install(q:int) -> void:
	_grade = clampi(q,0,2)
	var kit:=load(ATLAS) as Resource
	if not kit:
		push_error("Missing Frost Bank data: "+ATLAS)
		return
	var meshes:Dictionary=kit.get_meta("meshes")
	var grain:=ImageTexture.create_from_image(kit.get_meta("grain"))
	_paint = ShaderMaterial.new()
	_paint.resource_name = "Bank / warm castings and deep ice"
	_paint.shader = preload("res://scripts/frozen_bank_finish.gdshader")
	_paint.set_shader_parameter(&"patina",grain)
	var pane := ShaderMaterial.new()
	pane.shader = Shader.new()
	pane.shader.code = PANE
	pane.set_shader_parameter(&"patina",grain)
	_inside = Node3D.new()
	_inside.name = "MemoryHall"
	add_child(_inside)
	for key:String in meshes:
		var mesh:ArrayMesh=meshes[key]
		var m := MeshInstance3D.new()
		m.name = key
		m.mesh = mesh
		m.material_override = pane if key.begins_with("Glass") else _paint
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key in ["Frontage","Housing","Glacier","WeatheredShell"]:
			add_child(m)
		else:
			_inside.add_child(m)
		_parts[key] = m
	if _parts.has("Loom"): _parts.Loom.position=Vector3(0,0,-22.72)
	if _parts.has("Fan"): _parts.Fan.position=Vector3(0,4.93,-16.55)
	_outlets(grain)
	_labels()
	set_quality(q)
	_pose()

var _paint:ShaderMaterial
var _inside:Node3D
var _timer := .0

const PANE := """
shader_type spatial;
render_mode cull_disabled,blend_mix;
uniform sampler2D patina:repeat_enable,filter_linear_mipmap;
void fragment() {
	vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
	float rim=1.0-abs(dot(n,VIEW));
	float r=texture(patina,UV*3.1).r;
	float band=smoothstep(.27,.53,abs(UV.y-.5)+r*.14);
	float mist=smoothstep(.38,.77,r+.07)*band;
	float glint=1.-smoothstep(.022,.038,abs(UV.x-.24+.08*UV.y));
	vec3 hue=mix(vec3(.16,.64,.78),vec3(.84,.97,1.),mist);
	ALBEDO=hue;
	EMISSION=hue*(.18+.26*mist+.24*glint);
	ROUGHNESS=.21+.44*mist;
	METALLIC=.09;
	NORMAL=n;
	ALPHA=.11+.34*rim*rim+.39*mist+.18*glint;
}"""

static func quality(_app,root:Node3D,q:int) -> void:
	var bank:=root.get_node_or_null("FrozenBank")
	if bank: bank.set_quality(q)

func set_quality(q:int) -> void:
	_grade = clampi(q,0,2)
	if not _paint:return
	_paint.set_shader_parameter(&"tier",_grade)
	if _vapour: _vapour.multimesh.visible_instance_count=[6,10,14][_grade]
	for part: MeshInstance3D in _parts.values():
		part.lod_bias = [.66,1.22,1.84][_grade]
	if _parts.has("WeatheredShell"):
		_parts.WeatheredShell.visibility_range_end=[12.,18.,24.][_grade]
		_parts.WeatheredShell.visibility_range_end_margin=1.2
	if _parts.has("Housing"):
		_parts.Housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _grade>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _sign(owner_node:Node3D,tag:String,at:Vector3,px:float,message:String,tint:String,reach:float) -> Label3D:
	var title := Label3D.new()
	title.name = tag
	title.pixel_size = px
	title.position = at
	title.text = message
	title.font_size = 56
	title.modulate = Color(tint)
	title.outline_modulate = Color("101e31")
	title.outline_size = 4
	title.visibility_range_end = reach
	title.visibility_range_end_margin = 1.
	title.double_sided = false
	title.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	owner_node.add_child(title)
	return title

func _labels() -> void:
	_sign(self,"Lintel",Vector3(0,3.68,-15.12),.00675,"КРИОГЕННЫЙ БАНК","ffe5bd",34.)
	_sign(_inside,"Directory",Vector3(0,2.13,-24.78),.00395,"АРХИВ ПАМЯТИ","ffdeb1",13.)
	_sign(_inside,"ReaderTitle",Vector3(-2.35,1.371,-26.697),.00149,"СЧИТЫВАТЕЛЬ","94fcf1",7.)
	_sign(_inside,"CellTitle",Vector3(2.65,2.24,-20.408),.00251,"КАПСУЛА  07","fff4d0",8.)

func _pose() -> void:
	if not _paint:return
	_paint.set_shader_parameter(&"open_amount",_opening)
	_paint.set_shader_parameter(&"depleted",1. if _empty else 0.)
	var unlock := smoothstep(.0,.27,_opening)
	var slide := smoothstep(.13,.74,_opening)
	var tray := smoothstep(.56,1.,_opening)
	for s:float in SIGNS:
		var hand := "R" if s>0 else "L"
		for k:String in ["Door"+hand,"Glass"+hand]:
			if _parts.has(k):
				_parts[k].position = Vector3(s*.434*slide,.025*unlock,-.24*slide)
	if _parts.has("Latch"):
		_parts.Latch.position.y = .116*unlock
	for k:String in ["Receiver","Specimen"]:
		if _parts.has(k):
			_parts[k].position=Vector3(0,.08*tray,.46*tray)
	if _parts.has("Specimen"): _parts.Specimen.visible = not _empty

func _process(dt:float) -> void:
	if not _inside or not is_visible_in_tree():return
	_timer-=dt
	if _timer<=0.:
		_timer=.23
		var cam:=get_viewport().get_camera_3d()
		if cam:
			var p:=to_local(cam.global_position)
			_active=absf(p.x)<8.7 and p.z< -12.3 and p.z> -29.8
			_inside.visible=_active or (absf(p.x)<10.3 and p.z> -18. and p.z<1.6)
	if not is_equal_approx(_goal,_opening):
		if _goal>.035 and _opening<=.035 and _active and not _empty and _release>1.3: _release=0.
		_opening=move_toward(_opening,_goal,dt*.94)
		_pose()
	if _release<1.45:
		_release+=dt
		_vent.set_shader_parameter(&"release_time",_release)
	if not _active:return
	_phase=fmod(_phase+dt,TAU*20.)
	if _parts.has("Shuttle"): _parts.Shuttle.position.y=.69*(1.-cos(.55*_phase))
	if _parts.has("Loom"): _parts.Loom.rotation.y=.15*_phase
	if _parts.has("Fan"): _parts.Fan.rotation.z=1.35*_phase

# One draw for both intermittent vent wisps and the extraction pressure puff.
# No depth copy, scene sampling, or CPU particle simulation in WebGL.
var _vent:ShaderMaterial
var _vapour:MultiMeshInstance3D
var _release := 2.

const VENT := """
shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform sampler2D patina:repeat_enable,filter_linear;
uniform float release_time=2.;
varying float fog;
varying float slide;
void vertex(){
	float id=float(INSTANCE_ID);
	float seed=fract(id*.618);
	float hand=mod(id,2.)<.5?-1.:1.;
	float puff=release_time-.27*seed;
	float idle=mod(TIME*.54+seed*.66,4.6)-.48;
	float t=clamp(release_time<1.38?puff:idle,0.,1.);
	fog=(release_time<1.38?.24:.074)*sin(3.141592*t);
	slide=t+seed;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	vec3 offset=vec3(hand*(.46+.33*seed)*t,.38*t*(1.+seed),.24*t);
	VERTEX=VERTEX*(.09+.49*t)+(vec4(offset,0.)*INV_VIEW_MATRIX).xyz;
}
void fragment(){
	float r=length(UV-.5);
	float g=texture(patina,UV*.63+vec2(.047,-.282)*slide).r;
	ALBEDO=vec3(.69,.914,1.);
	ALPHA=fog*(1.-smoothstep(.064,.48,r))*(.48+g);
}"""

func _outlets(grain:Texture2D) -> void:
	_vent=ShaderMaterial.new()
	_vent.shader=Shader.new()
	_vent.shader.code=VENT
	_vent.set_shader_parameter(&"patina",grain)
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.48,1.)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=quad
	mm.instance_count=14
	for i in 14:
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(.206 if i%2 else -.206,.0,.0)))
	_vapour=MultiMeshInstance3D.new()
	_vapour.name="PressureBleed"
	_vapour.multimesh=mm
	_vapour.position=Vector3(2.65,.84,-20.47)
	_vapour.custom_aabb=AABB(Vector3(-1.6,-.65,-.63),Vector3(3.2,2.1,1.56))
	_vapour.material_override=_vent
	_vapour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vapour.visibility_range_end=9.
	_inside.add_child(_vapour)
