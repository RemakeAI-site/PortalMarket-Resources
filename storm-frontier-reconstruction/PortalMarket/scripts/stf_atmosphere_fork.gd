extends RefCounted
## A fork is recalculated once per event. The tiny strips project in the
## shader; there are no individual scripted segments, colliders or timers.
const PROGRAM:=preload("res://scripts/stf_atmosphere_filament.gdshader")
const SCRIPTED:= [
    # second; end / named roof; leading cloud; span; amplitude
    [9.3,Vector3(-38,6,-28),Vector3(-22,38,-36),1.88,.41],
    [35.55,Vector3(26,-2,-49),Vector3(42,35,-48),1.86,.68],
    [55.6,"StormIsleSouth",Vector3(6,42,38),1.64,.52],
    [71.8,"StormIsleWest","StormIsleSouth",1.71,.51],
    [85.2,"StormIsleWest",Vector3(-32,35,-32),1.97,.68],
    [95.3,Vector3(51,7,23),Vector3(38,33,12),2.16,.65],
    [105.6,"StormCrown",Vector3(-34,44,-27),1.84,.96],
    [115.55,Vector3(16,-4,-35),Vector3(39,34,-50),1.91,.99],
    [125.6,"StormIsleEast",Vector3(31,35,-32),1.86,.74],
    [141.8,Vector3(33,8,31),Vector3(18,26,48),1.57,.62],
    [163.7,Vector3(-36,21,-45),Vector3(-3,28,-56),1.89,.38],
]
var _tip:Dictionary
var _wire:MeshInstance3D
var _ring:MeshInstance3D
var _spark:OmniLight3D
var _bolt:ShaderMaterial
var _wave:ShaderMaterial
var _age:=-1e4
var _setup_start:=-1e4
var _touch:=-1e4
var _fired:=-1e4
var _last:int=-9999
var _shape:=Vector2i(-9999,-1)
var _choice:=0
var _serial:=0
var _press:=0.
var _event:=-9999
var _from:=Vector3.ZERO
var _to:=Vector3.ZERO
var _roll:=RandomNumberGenerator.new()
var _points:=PackedVector3Array()
var _tangents:=PackedVector3Array()
var _uv:=PackedVector2Array()
var _beam:=PackedVector2Array()
var _idx:=PackedInt32Array()
var _claim:=false
var _gain:=0.
var _elapsed:=0.
var _absent:=false
var active_light:=0.
var echo:=Color(0,0,0,0)
var focus:=Color(0,0,0,0)
var receiver:=-1
var flash_kind:=""

func mount(actor:Node3D,level:Node3D)->void:
    for key:String in ["StormCrown","StormIsleWest","StormIsleEast","StormIsleSouth","StormStrikeA","StormStrikeB"]:
        var p:=level.find_child(key,true,false) as Marker3D
        if p: _tip[key]=p.global_position
    _tip["StormCrown"]=_tip.get("StormCrown",Vector3(.84,21.99,-19.4))
    _tip["StormStrikeA"]=_tip.get("StormStrikeA",Vector3(11.9183,8.41,4.3539))
    _tip["StormStrikeB"]=_tip.get("StormStrikeB",Vector3(16.2911,13.1555,1.3273))
    _bolt=ShaderMaterial.new()
    _bolt.shader=PROGRAM
    _bolt.render_priority=5
    _wave=ShaderMaterial.new()
    _wave.shader=PROGRAM
    _wave.set_shader_parameter(&"echo",true)
    _wave.render_priority=5
    _wire=_body(actor,"Дуги",_bolt)
    _ring=_body(actor,"След разряда",_wave)
    var arc:=PackedVector3Array()
    for i in 49:
        var a:=TAU*float(i)/48.
        arc.append(Vector3(cos(a),.04*sin(3.*a),sin(a)))
    _stroke(arc,.82,.91,0.,1.,false)
    _ring.mesh=_finish()
    _ring.extra_cull_margin=4.
    _spark=OmniLight3D.new()
    _spark.name="Ответный свет"
    _spark.shadow_enabled=false
    _spark.light_color=Color("78c9ff")
    _spark.light_specular=.79
    _spark.omni_range=7.6
    _spark.omni_attenuation=1.38
    _spark.hide()
    actor.add_child(_spark)

func _body(actor:Node3D,title:String,mat:ShaderMaterial)->MeshInstance3D:
    var piece:=MeshInstance3D.new()
    piece.name=title
    piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    piece.material_override=mat
    piece.extra_cull_margin=1.5
    piece.hide()
    actor.add_child(piece)
    return piece

func _walk(tail:Vector3,head:Vector3,passes:int,turn:float)->PackedVector3Array:
    var path:=PackedVector3Array([tail,head])
    var axis:=(head-tail).normalized()
    var lateral:=axis.cross(Vector3.FORWARD if absf(axis.z)<.88 else Vector3.UP).normalized()
    var near:=lateral.cross(axis)
    var spread:=tail.distance_to(head)*turn
    for p in passes:
        var next:=PackedVector3Array()
        for i in path.size()-1:
            var a:=path[i]
            var b:=path[i+1]
            next.append(a)
            var across:=lateral*_roll.randf_range(-1.,1.)+near*_roll.randf_range(-.71,.71)
            next.append(a.lerp(b,_roll.randf_range(.338,.666))+across*spread)
        next.append(head)
        path=next
        spread*=.565
    return path

func _stroke(path:PackedVector3Array,width:float,strength:float,begin:float,end:float,taper:bool)->void:
    for i in path.size():
        var k:=float(i)/float(path.size()-1)
        var thick:=width*(1.-.78*pow(k,1.8) if taper else 1.)
        var power:=strength*(1.-smoothstep(.62,1.,k) if taper else 1.)
        var index:=_points.size()
        var direction:=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
        for side in [-1.,1.]:
            _points.append(path[i])
            _tangents.append(direction)
            _uv.append(Vector2(float(side),lerpf(begin,end,k)))
            _beam.append(Vector2(thick,power))
        if i>0:
            _idx.append_array(PackedInt32Array([index-2,index-1,index,index,index-1,index+1]))

func _finish()->ArrayMesh:
    var data:=[]
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=_points
    data[Mesh.ARRAY_NORMAL]=_tangents
    data[Mesh.ARRAY_TEX_UV]=_uv
    data[Mesh.ARRAY_TEX_UV2]=_beam
    data[Mesh.ARRAY_INDEX]=_idx
    var m:=ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    _points=PackedVector3Array()
    _tangents=PackedVector3Array()
    _uv=PackedVector2Array()
    _beam=PackedVector2Array()
    _idx=PackedInt32Array()
    return m

func _build(quality:int)->void:
    _roll.seed=140913+_event*37003
    var path:=_walk(_from,_to,5 if quality==0 else 6,.149)
    if flash_kind=="isles":
        # Climb out of both sockets before bridging the two western skerries.
        # Keep the traverse away from buildings and below the high storm deck.
        for i in range(1,path.size()-1):
            var k:=float(i)/float(path.size()-1)
            path[i].y=lerpf(_from.y,_to.y,k)+sin(PI*k)*(10.1+path[i].y*.451)
    _stroke(path,1.42,1.,.0,.95,false)
    var reach:=_from.distance_to(_to)
    var axis:=(_to-_from).normalized()
    for j in [5,8,12][quality]:
        var at:=_roll.randf_range(.08,.824)
        var root:=path[int(at*float(path.size()-1))]
        var vector:=Vector3(_roll.randf_range(-1.,1.),_roll.randf_range(-.74,.81),_roll.randf_range(-1.,1.))
        var offset:=(vector+axis*.71).normalized()*reach*_roll.randf_range(.064,.387)
        var side:=_walk(root,root+offset,3 if quality==0 else 4,.224)
        _stroke(side,_roll.randf_range(.43,.88),.67,at,minf(at+.32,1.),true)
        if quality==2 and j%2==0:
            var sprig:=side[side.size()/2]
            _stroke(_walk(sprig,sprig+offset*.44+vector*.49,3,.19),.38,.47,at+.08,at+.21,true)
    _wire.mesh=_finish()
    _shape=Vector2i(_event,quality)

func _choose(t:float,period:float)->void:
    var stamp:=fposmod(t,period)
    var loops:=floori(t/period)
    var part:=t-_fired
    _claim=part>=0. and part<=1.93
    _absent=true
    if _claim:
        _event=-12000-_serial
        _to=_tip["StormStrikeA" if _choice==0 else "StormStrikeB"]
        _from=_to+Vector3(7.+4.*sin(_serial*2.9),23.,-9.+6.*cos(_serial*2.9))
        _gain=1.
        _elapsed=part/1.93
        _absent=false
        flash_kind="receiver"
        return
    if part>=0. and part<6.:return
    if t>=_setup_start and t<=_touch+.52:return
    var id:=0
    for record:Array in SCRIPTED:
        var when:float=stamp-float(record[0])
        if when>=0. and when<=float(record[3]):
            _event=loops*100+id
            _to=record[1] if record[1] is Vector3 else _tip.get(record[1],Vector3(-35,3,-40))
            _from=record[2] if record[2] is Vector3 else _tip.get(record[2],Vector3(-52,22,-12))
            if loops!=0 and record[2] is Vector3:
                _from+=Vector3(6.*sin(.57*_event),3.*cos(.9*_event),4.*cos(.35*_event))
            _gain=record[4]
            _elapsed=when/float(record[3])
            _absent=false
            flash_kind="far" if record[1] is Vector3 else (String(record[1]) if record[2] is Vector3 else "isles")
            return
        id+=1

func suggest(channel:int,remaining:float)->void:
    _choice=channel
    _setup_start=_age
    _touch=_age+clampf(remaining,.1,8.)
    _fired=-1e4

func capture(channel:int)->void:
    if _age>=_fired and _age-_fired<1.93:return
    if _age>_touch+3.1 or _age<_setup_start:_setup_start=_age
    _serial+=1
    _choice=channel
    _touch=_age
    _fired=_age

func _quiet()->void:
    flash_kind=""
    _wire.hide()
    _ring.hide()
    _spark.hide()
    active_light=0.
    echo=Color(0,0,0,0)

func update(t:float,period:float,viewer:Vector3,quality:int,mode:int,motion:Node,live:bool,shelter:float)->void:
    _age=t
    _press=0.
    receiver=-1
    if t>=_setup_start and t<=_touch+3.1:
        receiver=_choice
        var left:=_touch-t
        var duration:=4.5 if _choice==0 else 5.5
        _press=.26+.74*smoothstep(.0,1.,1.-maxf(left,0.)/duration)
        _press*=1.-smoothstep(.04,3.10,-left)
    if _press>.001:
        var hub:Vector3=_tip["StormStrikeA" if _choice==0 else "StormStrikeB"]
        var toward:=(hub+Vector3(3.66,6.,-2.)-viewer).normalized()
        # A visible steadily coloured cloud aperture even at zero flashes.
        if mode==0:_press=.62*(1.-smoothstep(.05,3.,t-_touch))
        focus=Color(toward.x,toward.y,toward.z,_press)
    else:
        focus=Color(0,0,0,0)
    _choose(t,period)
    if _absent:
        _quiet()
        return
    if _last!=_event and live:
        if is_instance_valid(motion) and motion.has_method("strike"):
            motion.call("strike",_to,_gain,_claim)
        _last=_event
    if mode==0:
        _quiet()
        return
    var fraction:=smoothstep(.0,.211,_elapsed)*(1.-smoothstep(.259,1.,_elapsed))
    var flare:=_gain*fraction
    active_light=flare*(1.-.89*shelter)*(.33 if mode==1 else 1.)
    var facing:=(_from-viewer).normalized()
    echo=Color(facing.x,facing.y,facing.z,active_light*.579)
    if _shape!=Vector2i(_event,quality):_build(quality)
    var amount:=(.7 if mode==1 else 1.)*(.60+.4*_gain)
    var arc:=Vector4(fraction,smoothstep(.0,.208,_elapsed)+.033,_elapsed,amount)
    _bolt.set_shader_parameter(&"pulse",arc)
    _wire.visible=flare>.0008
    var local:=_claim or flash_kind.begins_with("Storm") or flash_kind=="isles"
    _ring.visible=quality>0 and local and _elapsed>.067 and _elapsed<.887
    if _ring.visible:
        _ring.position=_to
        _wave.set_shader_parameter(&"pulse",arc)
    _spark.visible=quality>0 and local and active_light>.01
    if _spark.visible:
        _spark.position=_to+Vector3(0.,-.64 if _claim else .07,.38)
        _spark.light_energy=2.1*active_light
