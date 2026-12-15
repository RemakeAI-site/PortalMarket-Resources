extends Node3D
## Visual backs for the three original, unchanged world-contract actors.
const BASE:="343a43"
const BLUE:="354d59"
const METAL:="727f7c"
const BRASS:="b28e59"
const CERAMIC:="d4d7c7"
const LAMPS:=[Color("8ddbc4"),Color("e7b36f"),Color("b1abdf")]
var _app
var _items:Dictionary={}
var _needles:Dictionary={}
var _glow:Dictionary={}
var _timer:=.2

static func apply(app,q:int)->void:
	var legacy:Node3D=app.recon_activity
	if not is_instance_valid(legacy):return
	var visual:=new()
	visual.name="StormOldCircuitVisuals"
	app.level.add_child(visual)
	visual._app=app
	visual._items=legacy.sites
	for id:String in ["__guide","ground","bank","drain"]:
		if visual._items.has(id):visual._dress(app.a,id,q)
	visual._refresh()

func _dress(a,id:String,q:int)->void:
	var entry:Dictionary=_items[id]
	var pedestal:Node3D=entry.body.get_parent()
	for mesh:Node in pedestal.get_children():
		if mesh is MeshInstance3D:mesh.hide()
	var case_:Node3D=a.group(pedestal)
	case_.name="InsulatedLegacyCase"
	a.part(case_,"cap",Vector3(0,.091,0),Vector3(.833,.179,.749),BASE)
	a.box(case_,Vector3(0,.197,0),Vector3(.69,.06,.567),METAL)
	for side:float in [-1.,1.]:
		var x:=side*.233
		a.beam(case_,Vector3(x,.217,.151),Vector3(x,.811,.114),.084,BASE)
		a.beam(case_,Vector3(x,.217,-.163),Vector3(x,.793,-.116),.071,BRASS)
		a.box(case_,Vector3(x,.291,0),Vector3(.102,.026,.55),METAL)
	a.box(case_,Vector3(0,.542,-.037),Vector3(.398,.538,.305),BLUE)
	a.box(case_,Vector3(0,.745,-.047),Vector3(.555,.079,.475),BRASS)
	if id=="__guide":
		a.box(case_,Vector3(0,.868,.019),Vector3(.67,.075,.56),METAL,Vector3(-.25,0,0))
		a.box(case_,Vector3(0,.929,.043),Vector3(.455,.057,.342),"736148",Vector3(-.25,0,0))
		for s:float in [-1.,1.]:
			a.box(case_,Vector3(s*.121,.965,.045),Vector3(.208,.027,.29),"e0d3ac",Vector3(-.25,0,0))
			for j:int in (7 if q>0 else 4):
				var z:float=-.057+j*.024
				a.box(case_,Vector3(s*.121,.964+z*.245,z+.025),Vector3(.137-.022*sin(j*2.7),.009,.008),"82725b",Vector3(-.25,0,0))
		a.batch(case_)
		return
	var i:=["ground","bank","drain"].find(id)
	for s:float in [-1.,1.]:
		var x:=s*.236
		a.tube(case_,Vector3(x,.852,.086),Vector3(.118,.199,.118),BASE)
		for j:int in (4 if q>0 else 3):
			a.part(case_,"cap",Vector3(x,.78+j*.039,.086),Vector3(.148+j*.004,.026,.147+j*.004),CERAMIC)
	var needle:Node3D=a.group(pedestal,Vector3(0,.806,.167))
	needle.name="LegacyHandle"
	_needles[id]=needle
	a.beam(needle,Vector3.ZERO,Vector3(0,.317,0),.061,METAL)
	a.part(needle,"cap",Vector3(0,.315,0),Vector3(.218,.107,.116),BRASS)
	a.batch(needle)
	var light:MeshInstance3D=a.box(pedestal,Vector3(0,.652,.121),Vector3(.242,.044,.021),LAMPS[i].to_html(false))
	var visor:=StandardMaterial3D.new()
	visor.albedo_color=LAMPS[i].darkened(.25)
	visor.roughness=.43
	visor.emission_enabled=true
	visor.emission=LAMPS[i]
	visor.emission_energy_multiplier=.18
	light.material_override=visor
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow[id]=visor
	for x:float in [-.116,.116]:
		a.box(case_,Vector3(x,.54,.127),Vector3(.015,.102,.016),BRASS)
	a.batch(case_)

func _process(d:float)->void:
	_timer+=d
	if _timer<.16:return
	_timer=0.
	_refresh()

func _refresh()->void:
	if not is_instance_valid(_app) or not is_instance_valid(_app.recon_activity):return
	for id:String in _needles:
		var old:StandardMaterial3D=_items[id].mat
		var strength:=clampf((old.emission_energy_multiplier-.12)*1.45,0.,1.)
		var needle:Node3D=_needles[id]
		needle.rotation.z=lerpf(.72,-.72,strength)
		var bar:StandardMaterial3D=_glow[id]
		bar.emission_energy_multiplier=.14+strength*.48
