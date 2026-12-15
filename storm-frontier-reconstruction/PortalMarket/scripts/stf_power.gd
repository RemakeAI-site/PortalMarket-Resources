extends RefCounted
## STORM FRONTIER, ID8 · Перо и венец. A visual listener only.
## No inventory, station activation, save, game clock or lightning control.
## This deliberately leaves «Стекло из молнии» / bank II entirely intact.
const CAST := "res://scripts/stf_power_foundry.res"
const FINISH := "res://scripts/stf_power.gdshader"
const KEY := "StormCollectors"

class Field:
    extends Node3D
    var coatings: Array[ShaderMaterial]=[]
    var drums: Array[Node3D]=[]
    var meters: Array[Node3D]=[]
    var targets := Vector2.ZERO
    var selected := Vector2.ZERO
    var levels := Vector2.ZERO
    var gates := Vector2.ZERO
    var slew := Vector2.ZERO
    var pulse := 0.
    var want_pulse := 0.
    var phase := "idle"
    var channel := -1
    var target := 0.
    var arc := 0.
    var showcase := 0.
    var protocol := -1
    var grade := 2

    func _number(arg: Variant, fallback: float) -> float:
        if arg is float or arg is int:
            if is_finite(float(arg)): return float(arg)
        return fallback

    func set_wetness(amount: float) -> void:
        if not is_finite(amount): return
        for mat in coatings:
            mat.set_shader_parameter(&"wetness",clampf(amount,0.,1.))

    func set_power(snapshot: Dictionary) -> void:
        # Display only, accepts either full snapshots or a changed field.
        var f:=str(snapshot.get("phase",phase)).strip_edges().to_lower()
        var picked:=int(_number(snapshot.get("channel",channel),-1.))
        if picked not in [0,1]: picked=-1
        var empty:=f in ["idle","off","stop","forecast","cancel","inactive"]
        var strength:=clampf(_number(snapshot.get("load",0. if empty else target),0.),0.,1.)
        var burst:=1. if snapshot.get("pulsing",f==phase and want_pulse>0.)==true else 0.
        if snapshot.has("wetness"): set_wetness(_number(snapshot.wetness,.52))
        var step_id:=int(_number(snapshot.get("step",-1),-1.))
        if step_id not in [0,1,2,3,4,5]: step_id=-1
        if f==phase and picked==channel and strength==target and burst==want_pulse and protocol==step_id: return
        protocol=step_id
        phase=f
        channel=picked
        target=strength
        want_pulse=burst
        # The visual order is independent of task ID, reward and cooldown.
        match f:
            "", "idle", "off", "stop", "cancel", "inactive", "forecast": arc=0.
            "prep", "prepare", "prepared", "armed", "waiting", "ready_to_catch": arc=1.
            "catch", "capture", "strike", "captured", "charge", "charging": arc=1.
            "stabilize", "stabilise", "stabilizing", "balance", "stable": arc=2.
            "condense", "condensing", "processing": arc=3.
            "finished", "complete", "completed", "done", "ready", "output", "claim": arc=4.
            "cooldown": arc=5.
            _: arc=clampf(ceilf(target*5.),1.,5.)
        if step_id>=0: arc=float(step_id)
        var on:=picked>=0 and (arc>0. or burst>0. or target>0.)
        selected=Vector2(1. if on and picked==0 else 0.,1. if on and picked==1 else 0.)
        targets=selected*strength
        if not on: want_pulse=0.
        var route:=Vector3(.357,.783,.99)
        if picked==1: route=Vector3(.697,.538,1.)
        for mat in coatings:
            mat.set_shader_parameter(&"route",route)
        set_process(true)

    func _process(elapsed: float) -> void:
        # Sleep completely off line. Two whorls share a single paced update
        # during capture; reset never snaps a hand or instantly brakes a rotor.
        var delta:=clampf(elapsed,0.,.08334)
        var old_pulse:=pulse
        var old_levels:=levels
        var old_gates:=gates
        var old_step:=showcase
        pulse=move_toward(pulse,want_pulse,delta*3.4)
        levels=levels.move_toward(targets,delta*1.72)
        gates=gates.move_toward(selected,delta*3.64)
        showcase=move_toward(showcase,arc,delta*12.)
        var drive:=0.
        if arc>0. and arc<4.: drive=.46+.64*target
        if pulse>0.: drive+=1.46*pulse
        slew=slew.move_toward(selected*drive,delta*3.)
        for n in 2:
            var mat:=coatings[n]
            if old_levels[n]!=levels[n]:
                mat.set_shader_parameter(&"charge",levels[n])
                meters[n].rotation.z=2.175-4.35*levels[n]
            if old_gates[n]!=gates[n]:
                mat.set_shader_parameter(&"active",gates[n])
            if old_gates[n]!=gates[n] or old_pulse!=pulse:
                mat.set_shader_parameter(&"wave",gates[n]*pulse)
            if old_step!=showcase:
                mat.set_shader_parameter(&"segment",showcase)
            if slew[n]>.0001: drums[n].rotate_y(slew[n]*delta*(1. if n==0 else -.731))
        var line:=coatings[2]
        if old_levels!=levels: line.set_shader_parameter(&"charge",maxf(levels.x,levels.y))
        if old_gates!=gates:
            line.set_shader_parameter(&"active",maxf(gates.x,gates.y))
            line.set_shader_parameter(&"from_a",gates.x)
        if old_pulse!=pulse: line.set_shader_parameter(&"wave",pulse)
        if slew.is_zero_approx() and pulse==want_pulse and levels==targets and gates==selected and showcase==arc:
            set_process(false)

    func set_quality(q: int) -> void:
        grade=clampi(q,0,2)
        for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
            var tier:=int(part.mesh.get_meta(&"tier",0))
            if tier==0: continue
            part.visibility_range_end_margin=.63
            if tier==1: part.visibility_range_end=[8.25,12.85,18.75][grade]
            elif tier==2: part.visibility_range_end=[3.78,5.83,8.29][grade]
        for mat in coatings:
            mat.set_shader_parameter(&"detail",float(grade>0))
        set_meta(&"quality",grade)

static func _vec(vals:Array) -> Vector3:
    return Vector3(vals[0],vals[1],vals[2])

static func _mark(group: Node3D, label: String, p: Vector3, basis :=Basis.IDENTITY) -> Marker3D:
    var marker:=Marker3D.new()
    marker.name=label
    marker.transform=Transform3D(basis,p)
    group.add_child(marker)
    return marker

static func _foot(body: Node3D, r: float) -> void:
    var wall:=StaticBody3D.new()
    wall.name="CollectorBase"
    wall.collision_layer=1
    wall.collision_mask=1
    var hit:=CollisionShape3D.new()
    var shell:=CylinderShape3D.new()
    shell.height=3.79
    shell.radius=r
    hit.shape=shell
    hit.position.y=1.47
    wall.add_child(hit)
    body.add_child(wall)

static func _draw(name_str: String, figure: ArrayMesh, body: Node3D, coat: ShaderMaterial) -> MeshInstance3D:
    var graphic:=MeshInstance3D.new()
    graphic.name=name_str
    graphic.mesh=figure
    graphic.material_override=coat
    graphic.position=figure.get_meta(&"pivot")
    graphic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    graphic.set_meta(&"stf_power_cast",true)
    body.add_child(graphic)
    return graphic

static func build(_a,root: Node3D,q: int,height: Callable) -> Node3D:
    if not is_instance_valid(root): return null
    if root.has_node(KEY): return root.get_node(KEY)
    var kit:=load(CAST) as Resource
    var shader:=load(FINISH) as Shader
    if not kit or not shader or not kit.has_meta(&"shapes") or not kit.has_meta(&"weather"):
        push_error("Storm collector assets unavailable")
        return null
    var coat:=Image.create_from_data(192,192,false,Image.FORMAT_RGBA8,kit.get_meta(&"weather"))
    coat.generate_mipmaps()
    var etched:=ImageTexture.create_from_image(coat)
    var field:=Field.new()
    field.name=KEY
    var pins: Dictionary=kit.get_meta(&"pins")
    var shapes: Dictionary=kit.get_meta(&"shapes")
    for j in 3:
        var mat:=ShaderMaterial.new()
        mat.resource_name=["STF · Перо","STF · Венец","STF · Сплетение"][j]
        mat.shader=shader
        mat.set_shader_parameter(&"casting",etched)
        for key in ["charge","active","wave","segment","from_a"]:
            mat.set_shader_parameter(key,0.)
        field.coatings.append(mat)
    for j in 2:
        var tag:=("A" if j==0 else "B")
        var data: Dictionary=pins[tag]
        var p:=_vec(data.base)
        if height.is_valid(): p.y=height.call(p.x,p.z)
        var face:=_vec(data.front)
        var frame:=Basis(Vector3.UP.cross(face),Vector3.UP,face).orthonormalized()
        var body:=_mark(field,"StormCollector"+tag,p,frame)
        _foot(body,float(data.clearance))
        for suffix in ["Mast","Sockets","Service","Rotor","Vane"]:
            var node_id:=tag+"_"+str(suffix)
            var cluster:=_draw(node_id,shapes[node_id],body,field.coatings[j])
            if suffix=="Rotor": field.drums.append(cluster)
            elif suffix=="Vane":
                cluster.rotation.z=2.175
                field.meters.append(cluster)
        var dial:=_mark(field,"StormDial"+tag,p+frame*_vec(data.dial),frame)
        dial.set_meta(&"channel",j)
        # +Z here is the face normal. Owner of gameplay may add a small
        # layer-2 focus-only shape at this marker, outside the body collider.
        var approach:=p+frame*_vec(data.seat)
        if height.is_valid(): approach.y=height.call(approach.x,approach.z)
        _mark(field,"StormSeat"+tag,approach,frame)
        _mark(field,"StormStrike"+tag,p+frame*_vec(data.tip),frame)
    _mark(field,"StormGridTap",_vec(pins.B.reach[1]))
    _mark(field,"StormCableHead",_vec(pins.hub))
    _mark(field,"StormCableTail",_vec(pins.spire))
    _mark(field,"StormBridgeInlet",_vec(pins.B.reach[0]))
    _mark(field,"StormFeatherOutlet",_vec(pins.A.reach[0]))
    for key in ["Confluence","Crosskeys"]:
        _draw(key,shapes[key],field,field.coatings[2])
    field.set_quality(q)
    root.add_child(field)
    field.set_process(false)
    return field

static func quality(_app,root: Node3D,q: int) -> void:
    if not is_instance_valid(root): return
    var field:=root if root.name==KEY else root.get_node_or_null(KEY) as Node3D
    if field and field.has_method("set_quality"): field.set_quality(q)
