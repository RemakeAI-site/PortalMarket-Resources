extends Node3D

## The original contract retains its three targets, save and cooldown.
## Only their housing changes. Each casting contains its own moving parts.
const DATA := "res://scripts/frozen_game_devices.bin"
const FINISH := preload("res://scripts/frozen_game_finish.gdshader")
const VAPOUR := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform float vent=0.;
void fragment(){
    float rise=1.-UV.y;
    float x=UV.x*2.-1.+sin(rise*5.+TIME*3.3)*.18*rise;
    float mottled=texture(grain,UV*.81+vec2(.035*TIME,.765*TIME)).r;
    float a=1.-smoothstep(.18,.87,abs(x)/(.29+rise));
    ALBEDO=vec3(.81,.95,1.);
    ALPHA=.62*vent*a*(1.-smoothstep(.09,1.,rise))*smoothstep(.0,.072,rise)*mottled;
}"""
var controller
var app
var _parts := {}
var _materials := {}
var _labels := {}
var _samples := {}
var _phases := {}
var _steam := {}
var _wheels := {}
var _grain: Texture2D
var _vent_shader := Shader.new()
var _ready_cast := false
var _display := ""
var _progress := -1

func _decode() -> bool:
	var file := FileAccess.open(DATA,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="FGM1": return false
	var expected := file.get_32()
	if expected<=0 or expected>4194304: return false
	var array := file.get_buffer(file.get_length()-8).decompress(expected,FileAccess.COMPRESSION_DEFLATE)
	if array.size()!=expected:return false
	var src := StreamPeerBuffer.new()
	src.data_array=array
	var pattern: PackedByteArray=src.get_var(false)
	var image := Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,pattern)
	image.generate_mipmaps()
	_grain=ImageTexture.create_from_image(image)
	for i in src.get_u32():
		var key := src.get_string(src.get_u32())
		var values := []
		values.resize(Mesh.ARRAY_MAX)
		for j in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
			values[j]=src.get_var(false)
		var model:=ArrayMesh.new()
		model.resource_name="Vector / "+key
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,values)
		_parts[key]=model
	_vent_shader.code=VAPOUR
	return _parts.has_all(["Thermal","Sampler","Knot","Dream","Journal","Node"])

func _part(parent: Node3D, shape: String, id: String, tone: String, yaw := 0.) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.name="Vector_"+id+"_"+shape
	m.mesh=_parts[shape]
	m.rotation.y=yaw
	if not _materials.has(id):
		var mat:=ShaderMaterial.new()
		mat.shader=FINISH
		var tint:=Color(tone)
		mat.set_shader_parameter(&"casing",Vector3(tint.r,tint.g,tint.b))
		mat.set_shader_parameter(&"grain",_grain)
		_materials[id]=mat
	m.material_override=_materials[id]
	m.visibility_range_end=24. if shape!="Knot" and shape!="Dream" else 13.
	m.visibility_range_end_margin=1.
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _text(parent: Node3D,id: String,p: Vector3,h: float,msg: String,tone: String,dist:=9.) -> Label3D:
	var label:=Label3D.new()
	label.name="VectorLabel_"+id
	label.position=p
	label.pixel_size=h/48.
	label.font_size=48
	label.text=msg
	label.double_sided=false
	label.modulate=Color(tone)
	label.outline_size=2
	label.outline_modulate=Color("071925")
	label.visibility_range_end=dist
	label.visibility_range_end_margin=.49
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	_labels[id]=label
	return label

func _hide_shell(parent: Node3D,keep: Node=null) -> void:
	for m in parent.get_children():
		if m==keep: continue
		if m is MeshInstance3D or m is MultiMeshInstance3D: m.hide()
		if m is Label3D: m.layers=0

func _vent(parent: Node3D,id: String) -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=_vent_shader
	mat.set_shader_parameter(&"grain",_grain)
	var nozzles:=Node3D.new()
	nozzles.name="ThermalExhaust"
	parent.add_child(nozzles)
	for side: float in [-1.,1.]:
		var card:=MeshInstance3D.new()
		var mesh:=QuadMesh.new()
		mesh.size=Vector2(.48,.52)
		card.mesh=mesh
		card.position=Vector3(side*.466,2.07,-.129)
		card.rotation.y=side*.17
		card.visibility_range_end=11.
		card.material_override=mat
		card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nozzles.add_child(card)
	nozzles.hide()
	_steam[id]={"node":nozzles,"mat":mat}

func _lab() -> void:
	# Live display replaces the reference on the same inset screen.
	# The two knobs immediately beneath are the single power dial.
	var board:=MeshInstance3D.new()
	var plate:=QuadMesh.new()
	plate.size=Vector2(.496,.180)
	board.mesh=plate
	board.name="LiveControllerLCD"
	board.position=Vector3(-13.758,1.594,-3.944)
	var cover:=StandardMaterial3D.new()
	cover.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	cover.albedo_color=Color("112c39")
	board.material_override=cover
	board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.visibility_range_end=7.
	add_child(board)
	_text(board,"thaw",Vector3(0,.002,.005),.057,"","ffdd94",7.)
	board.hide()

func install(rig,_q: int) -> void:
	controller=rig
	app=rig.app
	name="VectorFieldInstruments"
	_ready_cast=_decode()
	if not _ready_cast:
		push_error("Frozen station castings missing")
		return
	_lab()
	var recon: Node3D=app.recon_activity
	for id: String in ["flow","heat","__guide"]:
		var site: Dictionary=recon.sites[id]
		var base: Node3D=site.body.get_parent()
		_hide_shell(base)
		if id=="__guide":
			var guide:=_part(base,"Journal",id,"14717d",.30)
			_text(guide,"journal",Vector3(0,1.237,.155),.074,"ПОЛЕВОЙ ЖУРНАЛ","ffe8c0",10.)
			_text(guide,"subhead",Vector3(0,1.026,.155),.055,"ПРОБЫ  /  КОНТУРЫ","abfff2")
			continue
		var flow:=id=="flow"
		var unit:=_part(base,"Thermal",id,"167687" if flow else "cf6937",1.11 if flow else -.77)
		_text(unit,id+"title",Vector3(0,1.558,.223),.065,"ПЕРЕТОК   /   А ⇄ Б" if flow else "ТЕРМОСТАТ   /   А + Б","ffe5bc")
		_text(unit,id+"a",Vector3(-.236,1.401,.224),.093,"А −15°","7bdaff")
		_text(unit,id+"b",Vector3(.236,1.401,.224),.093,"Б −9°","ffc077")
		_text(unit,id+"cue",Vector3(0,1.205,.224),.057,"ЦЕЛЬ   −10 °C","e0fffa")
		_vent(unit,id)
		# Extend only the existing sensor to the new display, no second body.
		var screen:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(1.058,.63,.288)
		screen.shape=box
		screen.position=Vector3(0,.462,.073).rotated(Vector3.UP,unit.rotation.y)
		screen.rotation.y=unit.rotation.y
		site.body.add_child(screen)
	for i in app.world.cores.size():
		var core: MeshInstance3D=app.world.cores[i]
		var base: Node3D=core.get_parent()
		_hide_shell(base,core)
		var id:="node"+str(i)
		var beacon:=_part(base,"Node",id,"147884",[.61,-.68,.0][i])
		_text(beacon,id,Vector3(0,.929,.268),.079,str(app.world.cfg.markers[i]).to_upper(),"fff3d7",12.)
		# Retain the old gem and its exact transform and material.
	for key: String in controller.SAMPLERS:
		var frame:=Node3D.new()
		frame.name="Sampler"+key.capitalize()
		var p: Vector3=controller.SAMPLERS[key]
		frame.position=Vector3(p.x,app.world.frozen_height(p.x,p.z),p.z)
		frame.rotation.y=-PI*.5
		add_child(frame)
		var is_echo:=key=="echo"
		var tone:="62587c" if is_echo else "176b79"
		_part(frame,"Sampler",key,tone)
		_samples[key]=_part(frame,"Dream" if is_echo else "Knot",key,tone)
		_text(frame,key+"title",Vector3(0,1.614,.243),.061,"СЪЁМНИК 02  /  ЭХО" if is_echo else "СЪЁМНИК 01  /  СВЕТ","ffe7b8")
		_text(frame,key+"status",Vector3(0,1.441,.243),.079,"СКАНИРОВАТЬ","a5e7ff")

func _update_lab(cycle) -> void:
	var phase: String=cycle.thaw()
	var label: Label3D=_labels.thaw
	var txt:=""
	if phase=="loaded": txt="МОЩНОСТЬ  %d\nНУЖНА  %d" % [cycle.state.dial,cycle.required()]
	if phase=="heating": txt="ОТТАИВАНИЕ\n%d %%" % roundi(cycle.progress()*100.)
	if phase=="ready": txt="ГОТОВО\nЗАБРАТЬ"
	if _display!=txt:
		_display=txt
		label.text=txt
		label.modulate=Color("8affc9" if phase=="ready" else "ffdd94")
		label.get_parent().visible=not txt.is_empty()

func _retract(value: float,key: String) -> void:
	_materials[key].set_shader_parameter(&"retreat",value)
	if value>=.999: _samples[key].hide()

func _trace(key: String,phase: String) -> void:
	var display: Label3D=_labels[key+"status"]
	var mat: ShaderMaterial=_materials[key]
	mat.set_shader_parameter(&"state",float(mini(4,["idle","scan","align","hold","spent","north","occupied","lab"].find(phase))))
	display.text={"idle":"СКАНИРОВАТЬ","scan":"ПОИСК…","align":"ЗАХВАТ","hold":"ЖДИТЕ ВОЛНУ","spent":"ПРОБА СНЯТА","north":"СЕВЕР ЗАКРЫТ","occupied":"ТЕРМОС ЗАНЯТ","lab":"ПРОБА В КАМЕРЕ"}[phase]
	display.modulate=Color({"idle":"a5e7ff","scan":"ffe5b2","align":"81ffb9","hold":"ffcb82","spent":"abcdcf","north":"ffcb82","occupied":"ffcb82","lab":"ffcb82"}[phase])
	if phase=="spent":
		if _phases.has(key): create_tween().tween_method(_retract.bind(key),0.,1.,.59)
		else: _retract(1.,key)
	_phases[key]=phase

func displays(cycle, traces: Dictionary) -> void:
	if not _ready_cast:return
	_update_lab(cycle)
	if app.world.progress.step != _progress:
		_progress=app.world.progress.step
		for i in app.world.cores.size():
			var id:="node"+str(i)
			var active: bool = app.world.progress.opened or app.world.cfg.order.slice(0,_progress).has(i)
			_materials[id].set_shader_parameter(&"solved",1. if active else 0.)
			_labels[id].modulate=Color("83ffcb" if active else "ffe7bf")
			_labels[id].text=str(app.world.cfg.markers[i]).to_upper()+("  ✓" if active else "")
	for key: String in traces:
		var phase:String=traces[key]
		if phase!="spent":
			if key=="echo" and not cycle.opened():phase="north"
			elif not cycle.state.sample.is_empty():phase="lab" if cycle.state.inserted else "occupied"
		if _phases.get(key)!=phase: _trace(key,phase)
		if phase=="spent":continue
		if _samples[key].global_position.distance_squared_to(app.cam.global_position)>96.:continue
		var move:=.09*sin(cycle.now()*1.31)
		if phase in ["scan","align","hold"]:move=sin(cycle.signal_age(key)*3.51)
		_materials[key].set_shader_parameter(&"sweep",move)

func _wheel(angle: float,id: String) -> void:
	_wheels[id]=angle
	_materials[id].set_shader_parameter(&"wheel",angle)

func _pressure(v: float,id: String) -> void:
	_materials[id].set_shader_parameter(&"vent",v)
	_steam[id].mat.set_shader_parameter(&"vent",v)
	_steam[id].node.visible=v>.04

func turn(id: String, _complete: bool) -> void:
	if not _ready_cast:return
	var mat: ShaderMaterial=_materials[id]
	var old: float=_wheels[id]
	var target: float=mat.get_meta("goal",old)
	if _steam[id].has("tween") and _steam[id].tween.is_valid():_steam[id].tween.kill()
	var t:=create_tween()
	_steam[id].tween=t
	t.tween_method(_wheel.bind(id),old,target,.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(_pressure.bind(id),1.,0.,1.15)

func temperature(recon,balanced: bool) -> void:
	if not _ready_cast:return
	# Single authority: old contract methods drive BOTH indicators and goal.
	var p: Vector2i=recon.module._temperatures(recon.state)
	for id: String in ["flow","heat"]:
		var mat: ShaderMaterial=_materials[id]
		var detent: int=recon.module._detent(recon.state,id)
		var angle:float=-.784*recon.module._setting(detent)
		mat.set_meta("goal",angle)
		if not _wheels.has(id) or recon.state.is_empty(): _wheel(angle,id)
		mat.set_shader_parameter(&"solved",1. if balanced else 0.)
		mat.set_shader_parameter(&"needles",Vector2((p.x+10)*-.207,(p.y+10)*-.207))
		_labels[id+"a"].text="А −%d°" % -p.x
		_labels[id+"b"].text="Б −%d°" % -p.y
		var msg:="Б → А  ·  1°" if detent<4 else "А → Б  ·  1°"
		if id=="heat": msg="ОБА  +1°" if detent<4 else "ОБА  −1°"
		if recon.module._error(id,p)==0:msg="ВЕРНО"
		_labels[id+"cue"].text="БАЛАНС  ·  −10 °C" if balanced else "%s  /  ЦЕЛЬ −10°" % msg

