extends Node3D
## «Импульс»: the survey bay, tall collector, heart and back shop.
## Purely a view of the world's transaction state. No inventory, weather
## decisions, game clock or saved state are duplicated inside the art.
const KIT := "res://scripts/stf_station_forms.res"
const FINISH := "res://scripts/stf_station_finish.gdshader"
const GLASS := "res://scripts/stf_station_glass.gdshader"
const DOCKS := [
    ["StormForecast",Vector3(8.25,1.18,-4.65),PI,"ПРОГНОЗ"],
    ["StormPrepare",Vector3(7.97,1.18,-8.43),0.,"ПОДГОТОВКА"],
    ["StormStabilize",Vector3(9.55,1.18,-8.43),0.,"БАЛАНС"],
    ["StormCondense",Vector3(10.83,1.18,-7.25),-PI/2.,"КОНДЕНСАТОР"],
    ["StormOutput",Vector3(10.83,1.18,-5.11),-PI/2.,"ВЫДАЧА"],
    ["StormTowerReceiver",Vector3(4.4,10.6,-19.4),PI/2.],
    ["StormHubTap",Vector3(11.2,4.3,-5.5),0.],
    ["StormWestCoupler",Vector3(-6.6,6.8,-19.4),-PI/2.],
    ["StormCrown",Vector3(.84,21.99,-19.4),0.],
    ["StormHeart",Vector3(0.,11.67,-19.4),0.],
    ["StormCondensingCell",Vector3(0.,2.16,-19.4),0.]
]
const STAGE := {"idle":0,"forecast":0,"prepare":1,"armed":1,"capture":1,"stabilize":2,"condense":3,"ready":4,"cooldown":5}
const TITLE := {"idle":"НАБЛЮДЕНИЕ","forecast":"ПРОГНОЗ","prepare":"ПОДГОТОВКА","armed":"ОЖИДАНИЕ","capture":"ЗАХВАТ","stabilize":"БАЛАНС","condense":"СЖАТИЕ","ready":"ГОТОВО","cooldown":"ОТДЫХ"}
const HEART := Vector3(0.,11.67,-19.4)
const BED := Vector3(0.,2.16,-19.4)
var _mat:ShaderMaterial
var _parts:Dictionary={}
var _q:=1
var _dispatch:OmniLight3D
var _cell:OmniLight3D
var _screen:Label3D
var _readout:Label3D
var _pressure:Label3D
var _mode:="idle"
var _pending:=0.
var _level:=0.
var _angle:=0.
var _engaged:=0.
var _drive:=0.
var _beat:=-1.
var _pulsing:=false
var _heat:=false
var _ready:=false
var _lift:=0.
var _seal:=0.
var _sample:=0.
var _aim:=-1.
var _last_channel:=-1
var _last_step:=-1
var _last:=""

static func build(_a,root:Node3D,q:int,_height:Callable) -> Node3D:
    if root.has_node("GreatStormStation"):
        var prior:=root.get_node("GreatStormStation")
        prior.set_quality(q)
        return prior
    var kit:=load(KIT) as Resource
    if not kit or not kit.has_meta("meshes") or not kit.has_meta("solids"):
        push_error("Storm Frontier • baked Impulse station missing")
        return null
    var hub:=new()
    hub.name="GreatStormStation"
    root.add_child(hub)
    hub._mount(kit)
    hub.set_quality(q)
    hub.set_station({"phase":"idle","channel":-1})
    return hub

static func quality(_app,root:Node3D,q:int) -> void:
    var hub:=root.find_child("GreatStormStation",true,false)
    if hub:hub.set_quality(q)

func _mount(kit:Resource)->void:
    var shell:=StaticBody3D.new()
    shell.name="ImpulseEnvelope"
    shell.collision_mask=0
    shell.collision_layer=1
    add_child(shell)
    for dimensions:Array in kit.get_meta("solids"):
        var shape:=BoxShape3D.new()
        shape.size=Vector3(dimensions[3],dimensions[4],dimensions[5])
        var form:=CollisionShape3D.new()
        form.position=Vector3(dimensions[0],dimensions[1],dimensions[2])
        form.shape=shape
        shell.add_child(form)
    _mat=ShaderMaterial.new()
    _mat.shader=load(FINISH)
    _mat.resource_name="ИМПУЛЬС / глазурь, закалённый графит, тёплая медь"
    _mat.set_shader_parameter(&"patina",ImageTexture.create_from_image(kit.get_meta("grain")))
    var pane:=ShaderMaterial.new()
    pane.shader=load(GLASS)
    pane.resource_name="ИМПУЛЬС / обзорный пояс"
    var batches:Dictionary=kit.get_meta("meshes")
    for key:String in batches:
        var piece:=MeshInstance3D.new()
        piece.name=key
        piece.mesh=batches[key]
        piece.material_override=pane if key=="Glass" else _mat
        piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        match key:
            "StormEye","Armillary","Inclination":piece.position=HEART
            "HearthSeed","FluxWheels":piece.position=BED
            "Needle":piece.position=Vector3(9.55,1.232,-8.462)
            "Shutter":
                piece.position=Vector3(10.858,1.233,-5.11)
                piece.rotation.y=-PI/2.
            "Capsule":piece.position=Vector3(10.901,1.231,-7.25)
        add_child(piece)
        _parts[key]=piece
    for anchor:Array in DOCKS:
        var port:=Marker3D.new()
        port.name=anchor[0]
        port.position=anchor[1]
        port.rotation.y=anchor[2]
        add_child(port)
        if anchor.size()>3:
            var offset:=Vector3(0.,.39,-.13).rotated(Vector3.UP,float(anchor[2]))
            var pitch:=.00219
            if anchor[0]=="StormCondense":pitch=.00173
            if anchor[0]=="StormPrepare":pitch=.00189
            _label(anchor[0]+"Title",port.position+offset,anchor[2],pitch,anchor[3],7.1,"ffe5ac")
    get_node("StormHubTap").rotation.x=-PI/2.
    get_node("StormCrown").rotation.x=-PI/2.
    _label("StationTitle",Vector3(0.,4.112,-15.054),0.,.00857,"И М П У Л Ь С",39.,"ffe2a8")
    _label("DispatcherWest",Vector3(7.324,2.882,-6.045),-PI/2.,.00436,"ДИСПЕТЧЕРСКАЯ",20.,"fff0c1")
    _label("DispatcherSouth",Vector3(9.667,2.882,-3.867),0.,.00436,"ДИСПЕТЧЕРСКАЯ",20.,"fff0c1")
    _screen=_label("LiveCircuit",Vector3(9.088,2.196,-8.393),0.,.00238,"",7.8,"cefffe")
    _readout=_label("BranchAndCharge",Vector3(7.97,1.299,-8.477),0.,.00184,"",6.2,"cefffe")
    _pressure=_label("BankCharge",Vector3(0.,1.02,-17.945),0.,.00253,"",12.,"baf9ff")
    _label("TechnicalBay",Vector3(0.,2.684,-24.19),0.,.00302,"ТЕХНИЧЕСКИЙ БЛОК",7.4,"ffe9c2")
    _dispatch=_light("WarmSurveyLamp",Vector3(9.23,2.561,-6.48),"ffb46b",1.24,3.8)
    _cell=_light("AccumulatorGlow",BED+Vector3(0.,.503,.376),"74c4f6",.58,4.6)

func _label(key:String,at:Vector3,yaw:float,scale_px:float,title:String,reach:float,tone:String)->Label3D:
    var l:=Label3D.new()
    l.name=key
    l.text=title
    l.position=at
    l.rotation.y=yaw
    l.pixel_size=scale_px
    l.font_size=56
    l.outline_size=5
    l.modulate=Color(tone)
    l.outline_modulate=Color("111e31")
    l.double_sided=false
    l.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
    l.visibility_range_end=reach
    l.visibility_range_end_margin=.37
    add_child(l)
    return l

func _light(key:String,at:Vector3,tone:String,energy:float,reach:float)->OmniLight3D:
    var l:=OmniLight3D.new()
    l.name=key
    l.position=at
    l.light_color=Color(tone)
    l.light_energy=energy
    l.omni_range=reach
    l.omni_attenuation=1.644
    l.shadow_enabled=false
    l.distance_fade_enabled=true
    l.distance_fade_begin=6.4
    l.distance_fade_length=3.0
    add_child(l)
    return l

func set_quality(q:int)->void:
    _q=clampi(q,0,2)
    if not _mat:return
    _mat.set_shader_parameter(&"tier",_q)
    for part:MeshInstance3D in _parts.values():
        part.lod_bias=[.37,.68,1.][_q]
    for k in ["DispatchInstruments","Shutter","Needle","Capsule"]:
        _parts[k].visibility_range_end=[8.6,12.5,17.4][_q]
        _parts[k].visibility_range_end_margin=.68
    for k in ["MachineShop","FluxWheels"]:
        _parts[k].visibility_range_end=[12.3,17.9,22.7][_q]
        _parts[k].visibility_range_end_margin=1.1
    _dispatch.visible=_q>0
    _cell.visible=_q>1
    _parts.Glass.visible=_q>0

func set_wetness(amount:float)->void:
    if _mat and is_finite(amount):_mat.set_shader_parameter(&"wetness",clampf(amount,0.,1.))

func set_station(snapshot:Dictionary)->void:
    if not _mat:return
    var mode:=str(snapshot.get("phase",_mode))
    var channel:=int(snapshot.get("channel",_last_channel))
    if channel not in [0,1]:channel=-1
    var step:=int(snapshot.get("step",-1))
    if step not in [0,1,2,3,4,5]:step=STAGE.get(mode,0)
    var now_pulsing:=bool(snapshot.get("pulsing",_pulsing if mode==_mode else false))
    var now_ready:=bool(snapshot.get("ready",mode=="ready"))
    var strength:=clampf(float(snapshot.get("load",_pending)),0.,1.)
    var heating:=bool(snapshot.get("condensing",mode=="condense"))
    if snapshot.has("wetness"):set_wetness(snapshot.wetness)
    if not is_finite(strength):strength=0.
    if mode==_mode and channel==_last_channel and step==_last_step and strength==_pending and heating==_heat and now_ready==_ready and now_pulsing==_pulsing:return
    _last_channel=channel
    _last_step=step
    _pending=strength
    _heat=heating
    # Taken stock disappears; never play a second delivery in reverse.
    if _ready and not now_ready:_lift=0.
    if (now_pulsing and not _pulsing) or (now_ready and not _ready) or (mode=="capture" and mode!=_mode):
        _beat=0.
    _pulsing=now_pulsing
    _ready=now_ready
    _mode=mode
    _engaged=1. if _heat or _pulsing or mode=="capture" else (.59 if mode=="stabilize" else (.21 if mode=="armed" or _ready else 0.))
    var amount:=roundi(_pending*100.)
    var key:=mode+":"+str(step)+":"+str(channel)+":"+str(amount)
    if _last!=key:
        _last=key
        _mat.set_shader_parameter(&"stage",float(step))
        _mat.set_shader_parameter(&"channel",float(channel))
        var line:String=["—","А","Б"][channel+1]
        _screen.text="%s\n%s  ·  %d%%" % [TITLE.get(mode,"СТАНЦИЯ"),line,amount]
        _readout.text="%s  %d%%" % [line,amount]
        _pressure.text="ЗАПАС   %d%%" % amount
    set_process(true)
    if _aim<0.:_show(0.)

func _show(dt:float)->void:
    _level=move_toward(_level,_pending,dt*.949)
    _drive=move_toward(_drive,_engaged,dt*1.35)
    _seal=move_toward(_seal,1. if _ready else 0.,dt*1.74)
    _lift=move_toward(_lift,1. if (_heat or _ready) else 0.,dt*1.58)
    if _beat>=0.:
        _beat+=dt
        if _beat>2.34:_beat=0. if _pulsing else -1.
    _mat.set_shader_parameter(&"head",22.6-_beat*10.75 if _beat>=0. else -100.)
    _mat.set_shader_parameter(&"charge",_level)
    _mat.set_shader_parameter(&"running",_drive)
    _cell.light_energy=.569+.473*_level
    _angle=wrapf(_angle+dt*_drive,-TAU*200.,TAU*200.)
    _parts.StormEye.rotation.y=_angle*.39
    _parts.Armillary.rotation.y=-_angle*.79
    _parts.Inclination.rotation.z=(_angle*.43)+.138
    _parts.FluxWheels.rotation.y=_angle*1.29
    _parts.HearthSeed.rotation.y=-_angle*.71
    _parts.HearthSeed.scale.y=.61+.373*_level
    _parts.Needle.rotation.z=2.77-3.57*_level
    _parts.Shutter.position.y=1.233+smoothstep(0.,1.,_seal)*.172
    _parts.Capsule.rotation.y=_angle*2.83
    _parts.Capsule.scale=Vector3.ONE*(.079+.829*_lift)
    _parts.Capsule.visible=_lift>.015
    _parts.Capsule.position=Vector3(10.809+.066*smoothstep(0.,1.,_seal),1.232,lerpf(-7.25,-5.11,smoothstep(.06,.918,_seal)))
    _aim=_level
    if _level==_pending and _engaged==0. and _drive==0. and _beat<0. and _seal==0. and _lift==0.:
        set_process(false)

func _process(delta:float)->void:
    _sample+=delta
    if _sample<[.0416,.024,.0][_q]:return
    _show(minf(_sample,.1667))
    _sample=0.
