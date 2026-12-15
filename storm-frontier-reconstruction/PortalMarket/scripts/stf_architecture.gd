extends RefCounted
## STORM — lessee of the observation spur and western relay. No timers,
## item awards or global weather. Loaded by the ID8 expedition only.
const KEY:=&"StormWesternRange"
const MODEL:="res://scripts/stf_architecture_windward.res"
const FINISH:="res://scripts/stf_architecture_coat.gdshader"
const VISOR:="res://scripts/stf_architecture_glass.gdshader"

class Windward extends Node3D:
    var coat:ShaderMaterial
    var glass:ShaderMaterial
    var trim:Array[MeshInstance3D]=[]
    var micro:Array[MeshInstance3D]=[]
    var grade:=-1
    var applied_wetness:=-2.
    var shown_channel:=-2
    var shown_load:=-1.
    var pulse:=false

    func set_power(snapshot:Dictionary)->void:
        # Only mirror the parent display. Never start, advance or resume work.
        if not coat: return
        var strength:=float(snapshot.get("load",0.))
        if not is_finite(strength): strength=0.
        strength=clampf(strength,0.,1.)
        var channel:=clampi(int(snapshot.get("channel",-1)),-1,1)
        var running:=bool(snapshot.get("pulsing",false))
        if shown_channel!=channel:
            shown_channel=channel
            coat.set_shader_parameter(&"selected",float(channel))
        if absf(shown_load-strength)>.0001:
            shown_load=strength
            coat.set_shader_parameter(&"supply",strength)
        if running!=pulse:
            pulse=running
            coat.set_shader_parameter(&"in_transit",1. if pulse else 0.)

    func set_wetness(value:float)->void:
        if not is_finite(value): return
        var rain:=clampf(value,0.,1.)
        if absf(applied_wetness-rain)<.003: return
        applied_wetness=rain
        if coat: coat.set_shader_parameter(&"wetness",rain)
        if glass: glass.set_shader_parameter(&"wetness",rain)

    func set_quality(q:int)->void:
        q=clampi(q,0,2)
        if grade==q: return
        grade=q
        for obj:MeshInstance3D in trim: obj.visibility_range_end=[8.5,13.4,19.5][q]
        for obj:MeshInstance3D in micro:
            obj.visible=q!=0
            obj.visibility_range_end=[5.,6.15,9.0][q]
        if coat: coat.set_shader_parameter(&"fine",q>0)

static func _tile(room:Node3D,key:StringName)->ImageTexture:
    var img:=Image.new()
    var err:=img.load_png_from_buffer(room.get_meta(key))
    room.remove_meta(key)
    if err!=OK:
        push_error("Storm windward tile unavailable: "+str(key))
        return null
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

static func build(_a,root:Node3D,q:int,_height:Callable)->void:
    if not is_instance_valid(root) or root.has_node(NodePath(KEY)): return
    var start:=Time.get_ticks_usec()
    var packed:=load(MODEL) as PackedScene
    if not packed: return
    var room:=packed.instantiate() as Node3D
    var rig:=Windward.new()
    rig.name=KEY
    rig.coat=ShaderMaterial.new()
    rig.coat.shader=load(FINISH)
    rig.coat.resource_name="STF | Western ceramic shield and etched bronze"
    rig.glass=ShaderMaterial.new()
    rig.glass.shader=load(VISOR)
    rig.glass.resource_name="STF | Blue storm glazing"
    var patina:=_tile(room,&"patina")
    rig.coat.set_shader_parameter(&"wear",patina)
    rig.glass.set_shader_parameter(&"wear",patina)
    rig.coat.set_shader_parameter(&"signage",_tile(room,&"inscriptions"))
    for child:Node in room.get_children():
        if not (child is MeshInstance3D): continue
        var obj:=child as MeshInstance3D
        var tier:=int(obj.get_meta(&"tier",0))
        obj.material_override=rig.glass if tier==3 else rig.coat
        if tier==1:
            obj.visibility_range_end_margin=.72
            rig.trim.append(obj)
        if tier==2:
            obj.visibility_range_end_margin=.47
            rig.micro.append(obj)
    rig.add_child(room)
    rig.set_quality(q)
    rig.set_wetness(.35)
    rig.set_power({})
    root.add_child(rig)
    rig.set_meta(&"build_us",Time.get_ticks_usec()-start)

static func quality(_a,root:Node3D,q:int)->void:
    if not is_instance_valid(root): return
    var rig:=root.get_node_or_null(NodePath(KEY)) as Windward
    if rig: rig.set_quality(q)

## Optional helpers for foot location, rain shelter and room-tone.
## Coverage uses true footprint chamfers, not the whole lookout apron.
static func sheltered(x:float,z:float)->bool:
    var ax:=absf(x+8.90)
    var az:=absf(z+5.45)
    if ax<2.96 and az<2.15 and ax+az<4.52: return true
    ax=x+17.32
    az=z+16.90
    return ax>=-2.082 and ax<=2. and az>=-2.114 and az<=2.092 and \
            ax+az>=-2.90 and ax-az>=-2.924 and ax-.826*az<2.504 and az+.455*ax<2.521

static func deck_y(x:float,z:float)->float:
    var ax:=x+8.90
    var az:=z+5.45
    if absf(ax)<=2.981 and absf(az)<=2.15: return .07
    if absf(ax)<.95 and az>2.15 and az<2.595: return .07-.075*(az-2.13)/.465
    if absf(az)<.81 and ax< -2.981 and ax> -3.423: return .07-.075*(-ax-2.94)/.483
    if x>=-19.779 and x<=-13.10 and z>=-19.47 and z<=-13.235:
        if sheltered(x,z): return 1.81
        if x>=-15.32 and x< -14.621 and absf(z+16.40)<.9235:
            return 1.81-.202*(x+15.332)/.711
        return 1.6
    return -99.

