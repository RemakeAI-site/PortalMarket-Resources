extends RefCounted
## Янтарный Сад · Листовая станция. Load only from expedition ID 9.
## Everything below mirrors state owned by the cultivation controller. This
## node cannot create or consume items, start a timer, or touch a save.
const KEY:=&"AmberSeedHall"
const MODEL:="res://scripts/amg_architecture_leaf.res"
const FINISH:="res://scripts/amg_architecture_coat.gdshader"
const VISOR:="res://scripts/amg_architecture_glass.gdshader"

class SeedHall extends Node3D:
    var coat:ShaderMaterial
    var glass:ShaderMaterial
    var trim:Array[MeshInstance3D]=[]
    var micro:Array[MeshInstance3D]=[]
    var lens:MeshInstance3D
    var benches:MeshInstance3D
    var grade:=-1
    var meter:=Vector3(-1.,-1.,-1.)
    var hoods:=Vector3(-1.,-1.,-1.)
    var irrigating:=false
    var pollinating:=false
    var air:=Vector2(-1.,-1.)

    func set_cultivation(snapshot:Dictionary)->void:
        var beds:Variant=snapshot.get("plots",snapshot.get("beds",[]))
        var gauges:=Vector3.ZERO
        var lights:=Vector3.ZERO
        if beds is Array:
            for i in mini(3,beds.size()):
                if not beds[i] is Dictionary: continue
                var plot:Dictionary=beds[i]
                var level:=float(plot.get("moisture",plot.get("moist",0.)))
                gauges[i]=clampf(level,0.,1.) if is_finite(level) else 0.
                lights[i]=1. if bool(plot.get("light",false)) else 0.
        var water:=bool(snapshot.get("irrigating",false))
        var transfer:=bool(snapshot.get("pollinating",false))
        if not gauges.is_equal_approx(meter):
            meter=gauges
            coat.set_shader_parameter(&"moisture",meter)
        if not lights.is_equal_approx(hoods):
            hoods=lights
            coat.set_shader_parameter(&"lights",hoods)
        if irrigating!=water:
            irrigating=water
            coat.set_shader_parameter(&"running",water)
        if pollinating!=transfer:
            pollinating=transfer
            coat.set_shader_parameter(&"linking",transfer)

    func set_weather(wind:float,wetness:float)->void:
        if not is_finite(wind) or not is_finite(wetness): return
        var v:=Vector2(clampf(wind,-1.,1.),clampf(wetness,0.,1.))
        if air.distance_squared_to(v)<.000036: return
        air=v
        coat.set_shader_parameter(&"wind",v.x)
        coat.set_shader_parameter(&"wet",v.y)
        glass.set_shader_parameter(&"wet",v.y)

    func set_quality(q:int)->void:
        q=clampi(q,0,2)
        if q==grade:return
        grade=q
        for obj:MeshInstance3D in trim: obj.visibility_range_end=[6.7,10.7,15.2][q]
        for obj:MeshInstance3D in micro:
            obj.visible=q!=0
            obj.visibility_range_end=[4.,5.3,8.][q]
        if is_instance_valid(lens): lens.visibility_range_end=[4.5,6.6,8.][q]
        if is_instance_valid(benches): benches.visibility_range_end=[17.,23.,32.][q]
        coat.set_shader_parameter(&"fine",q>0)
        glass.set_shader_parameter(&"fine",q>0)

static func _tile(room:Node3D,key:StringName)->ImageTexture:
    var img:=Image.new()
    var err:=img.load_png_from_buffer(room.get_meta(key))
    room.remove_meta(key)
    if err!=OK:
        push_error("Missing glasshouse finish "+str(key))
        return null
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

static func build(_a,root:Node3D,q:int,_sample:Callable)->Node3D:
    if not is_instance_valid(root):return null
    var old:=root.get_node_or_null(NodePath(KEY)) as SeedHall
    if old:
        old.set_quality(q)
        return old
    var start:=Time.get_ticks_usec()
    var packed:=load(MODEL) as PackedScene
    if not packed:return null
    var kit:=packed.instantiate() as Node3D
    var rig:=SeedHall.new()
    rig.name=KEY
    rig.coat=ShaderMaterial.new()
    rig.coat.shader=load(FINISH)
    rig.coat.resource_name="Amber | ivory limestone, enamel, brass and drip channels"
    rig.glass=ShaderMaterial.new()
    rig.glass.shader=load(VISOR)
    rig.glass.resource_name="Amber | folded mint glass"
    var grain:=_tile(kit,&"patina")
    rig.coat.set_shader_parameter(&"grain",grain)
    rig.glass.set_shader_parameter(&"grain",grain)
    rig.coat.set_shader_parameter(&"signage",_tile(kit,&"inscriptions"))
    for child:Node in kit.get_children():
        if child is Marker3D:
            child.owner=null
            kit.remove_child(child)
            rig.add_child(child)
        if child is MeshInstance3D:
            var obj:=child as MeshInstance3D
            var tier:=int(obj.get_meta(&"tier",0))
            obj.material_override=rig.glass if tier==3 else rig.coat
            if tier==1:
                obj.visibility_range_end_margin=.72
                rig.trim.append(obj)
            if tier==2:
                obj.visibility_range_end_margin=.29
                rig.micro.append(obj)
            if child.name==&"SeedWorksWindows":rig.lens=obj
            if child.name==&"SeedWorksBody":
                rig.benches=obj
                obj.visibility_range_end_margin=.47
    rig.add_child(kit)
    rig.set_quality(q)
    rig.set_weather(.17,.05)
    rig.set_cultivation({})
    root.add_child(rig)
    rig.set_meta(&"build_us",Time.get_ticks_usec()-start)
    return rig

static func quality(_a,root:Node3D,q:int)->void:
    if not is_instance_valid(root):return
    var rig:=root as SeedHall
    if not rig:rig=root.get_node_or_null(NodePath(KEY)) as SeedHall
    if rig:rig.set_quality(q)

static func sheltered(x:float,z:float)->bool:
    return x>=10.95 and x<=17.65 and z<=-1.08 and z>=-6.94+maxf(0.,x-12.625)*(2.52/5.025)

## Top of the visible walkable surface; NAN if terrain remains authoritative.
static func deck(x:float,z:float)->float:
    if not is_finite(x) or not is_finite(z):return NAN
    if sheltered(x,z): return .19
    if absf(x-14.2)<=.918 and z>=-1.08 and z<=-.58:return .19-.094*(z+1.08)
    if absf(z+3.2)<=.918 and x>=10.45 and x<=10.95:return .19-.094*(10.95-x)
    if absf(x-9.375)<=1.205 and minf(absf(z+3.2),absf(z-1.50))<=.9225:
        return .149+.09*(1.-absf(x-9.375)/1.205)
    if x>=17.5 and x<=19.425 and z>=.491 and z<=5.198:return .965
    if x>=14.865 and x<=17.50 and absf(z-1.234)<=.74:return .14+.825*(x-14.865)/2.635
    if absf(x-12.075)<=1.0965 and absf(z-4.426)<=.803:return .46
    if absf(x-12.136)<=.734 and z>=2.527 and z<=3.629:return .14+.32*(z-2.527)/1.102
    return NAN
