extends Node3D
## Лакуна · Янтарный Сад · ID 9
## Display only. The game holds each tap's stage, stock and restoration time.
## Does not advance cultivation, grant items, load on the menu, or alter lighting.
const NODE_ID:=&"AmberResin"
const KIT:="res://scripts/amg_resin_lacuna.res"
const FINISH:="res://scripts/amg_resin.gdshader"
const LENS:="res://scripts/amg_resin_lens.gdshader"
const NAME_PAIRS:=[&"AmberResinTap",&"AmberRareTap"]
const STAGE:=[&"idle",&"placed",&"filling",&"ready",&"cooldown"]
const FILL_RATE:=Vector4(4.1,1.83,6.3,4.2)
var _coats:Array[ShaderMaterial]=[]
var _poses:=[Vector4.ZERO,Vector4.ZERO]
var _targets:=[Vector4.ZERO,Vector4.ZERO]
var _nozzles:Array[Node3D]=[]
var _grade:=-1
var _weather:=Vector2(.33,.21)

static func _xyz(a:Array)->Vector3:
    return Vector3(a[0],a[1],a[2])

static func _pin(parent:Node3D,id:String,p:Vector3,axes:Basis=Basis.IDENTITY)->Marker3D:
    var node:=Marker3D.new()
    node.name=id
    node.transform=Transform3D(axes,p)
    parent.add_child(node)
    return node

static func _block(body:StaticBody3D,foot:Vector3,r:float,h:float)->void:
    var shape:=CollisionShape3D.new()
    var column:=CylinderShape3D.new()
    column.height=h
    column.radius=r
    shape.shape=column
    shape.position=foot+Vector3.UP*(.5*h)
    body.add_child(shape)

static func build(_a,root:Node3D,q:int,sample:Callable)->Node3D:
    if not is_instance_valid(root): return null
    if root.has_node(NodePath(NODE_ID)): return root.get_node(NodePath(NODE_ID))
    var kit:=load(KIT) as Resource
    var shell:=load(LENS) as Shader
    var lacquer:=load(FINISH) as Shader
    if not kit or not shell or not lacquer or not kit.has_meta(&"shapes") or not kit.has_meta(&"weather"):
        push_error("Amber resin layer unavailable")
        return null
    var body:=new()
    body.name=NODE_ID
    var pins:Dictionary=kit.get_meta(&"pins")
    var img:=Image.create_from_data(192,192,false,Image.FORMAT_RGBA8,kit.get_meta(&"weather"))
    img.generate_mipmaps()
    var marbling:=ImageTexture.create_from_image(img)
    for i in 6:
        var coat:=ShaderMaterial.new()
        coat.resource_name="Lacuna · "+["Stone","Lake lens","Flute","Flute lens","Reliquary","Reliquary lens"][i]
        coat.shader=lacquer if i%2==0 else shell
        coat.set_shader_parameter(&"lacquer",marbling)
        coat.set_shader_parameter(&"action",Vector4.ZERO)
        coat.set_shader_parameter(&"weather",body._weather)
        body._coats.append(coat)
    var geology:=StaticBody3D.new()
    geology.name="ResinOutcrops"
    geology.collision_layer=1
    geology.collision_mask=0
    body.add_child(geology)
    for a:Array in pins.blocks:
        _block(geology,_xyz(a),a[3],a[4])
    for i in 2:
        var info:Dictionary=pins.taps[i]
        var p:=_xyz(info.p)
        var stance:=_xyz(info.approach)
        if sample.is_valid():
            p.y=float(sample.call(p.x,p.z))
            stance.y=float(sample.call(stance.x,stance.z))
        var front:=_xyz(info.axis)
        var frame:=Basis(Vector3.UP.cross(front),Vector3.UP,front).orthonormalized()
        var seat:=_pin(body,"CollectorSeat"+str(i),p,frame)
        body._nozzles.append(seat)
        # A low plinth stops a walking capsule. The upper support is set
        # back behind the open bowl so a layer-2 use target wins a 1|2 ray.
        _block(geology,p-front*.08,.449,.68)
        _block(geology,p-front*.312,.326,2.38)
        var marker:=_pin(body,NAME_PAIRS[i],p+frame*_xyz(info.hit)+front*.14,frame)
        marker.set_meta(&"tap",i)
        marker.set_meta(&"approach",stance)
        _pin(body,String(NAME_PAIRS[i])+"Approach",stance,frame)
    _pin(body,"AmberSpillMouth",Vector3(-13.20,7.10,-24.80))
    _pin(body,"AmberGrotto",Vector3(-16.00,.14,-21.58))
    _pin(body,"AmberLacuna",Vector3(-13.65,.204,-20.35))
    var shapes:Dictionary=kit.get_meta(&"shapes")
    for id:String in shapes:
        var mesh:ArrayMesh=shapes[id]
        var tap:=int(mesh.get_meta(&"station"))
        var mi:=MeshInstance3D.new()
        mi.name=id
        mi.mesh=mesh
        mi.position=mesh.get_meta(&"pivot")
        mi.material_override=body._coats[2*(tap+1)+int(mesh.get_meta(&"alpha"))]
        mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id=="Larimar" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mi.extra_cull_margin=.15
        if tap<0: body.add_child(mi)
        else: body._nozzles[tap].add_child(mi)
    body.set_quality(q)
    root.add_child(body)
    body.set_process(false)
    return body

func set_quality(q:int)->void:
    q=clampi(q,0,2)
    if q==_grade:return
    _grade=q
    for mi:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
        var tier:=int(mi.mesh.get_meta(&"tier",0))
        mi.visibility_range_end_margin=.75
        mi.lod_bias=[.48,.78,1.21][q]
        if tier==1: mi.visibility_range_end=[8.5,12.5,17.1][q]
        elif tier==2: mi.visibility_range_end=[5.3,7.5,10.5][q]
        elif int(mi.mesh.get_meta(&"station"))>=0: mi.visibility_range_end=[19.,23.,29.][q]
        if mi.name==&"Larimar":
            mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if q==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    for mat in _coats:mat.set_shader_parameter(&"fine",q>0)
    set_meta(&"quality",q)

static func quality(_app,root:Node3D,q:int)->void:
    if not is_instance_valid(root):return
    var actor:=root if root.name==NODE_ID else root.get_node_or_null(NodePath(NODE_ID)) as Node3D
    if actor and actor.has_method("set_quality"):actor.set_quality(q)

func set_weather(wind:float,wetness:float)->void:
    if not is_finite(wind) or not is_finite(wetness):return
    var next:=Vector2(clampf(wind,0.,1.),clampf(wetness,0.,1.))
    if next.distance_squared_to(_weather)<.0001:return
    _weather=next
    for mat in _coats:mat.set_shader_parameter(&"weather",_weather)

func set_tap(index:int,phase:String,fill:float=0.)->void:
    if index<0 or index>1 or not is_finite(fill):return
    var stage:=STAGE.find(StringName(phase))
    if stage<0:return
    # dock, liquid, travelling pearl, signal. Never infer a reward from a level.
    var target:=Vector4.ZERO
    if stage==1:target=Vector4(1.,0.,0.,0.)
    elif stage==2:target=Vector4(1.,clampf(fill,0.,1.),1.,0.)
    elif stage==3:target=Vector4(1.,1.,0.,1.)
    elif stage==4:target=Vector4(0.,0.,0.,-1.)
    if target==_targets[index]:return
    _targets[index]=target
    set_process(true)

func set_cultivation(snapshot:Dictionary)->void:
    var taps:Variant=snapshot.get("resin")
    if taps is Array:
        for i in mini(2,taps.size()):
            var row:Variant=taps[i]
            if not row is Dictionary:continue
            var f:Variant=row.get("fill",0.)
            if (f is float or f is int) and row.get("phase") is String:
                set_tap(i,row.phase,float(f))

func _process(delta:float)->void:
    var moving:=false
    var move:=FILL_RATE*clampf(delta,0.,.09)
    for i in 2:
        var pose:Vector4=_poses[i]
        var target:Vector4=_targets[i]
        if pose==target:continue
        for j in 4:pose[j]=move_toward(pose[j],target[j],move[j])
        _poses[i]=pose
        _coats[i*2+2].set_shader_parameter(&"action",pose)
        _coats[i*2+3].set_shader_parameter(&"action",pose)
        moving=moving or pose!=target
    if not moving:set_process(false)
