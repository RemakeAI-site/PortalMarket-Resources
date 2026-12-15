extends Node3D
## The North Spit light, loaded only by the Sunken Harbor pack.
## A real continuous helicoid carries the player's feet. Its straight brass
## nosings are a visual surface, not 70 separate step colliders.
const BASE := Vector3(-17.75,0.0,-0.85)
const PLINTH := .022
const GALLERY := 10.50
const LAMP := 12.36
const TURN := 28
const STAIR_COUNT := 70
const START := 2
const WELL := 17
const STEP := TAU/TURN
const SPINDLE := .742
const INSIDE := 1.796
const BALUSTRADE := 2.609
const FORMS := "res://scripts/sun_lighthouse_optics.res"
var _restored := false
var _tier := 1
var _power:=0.
var _parts:Dictionary={}
var _material:ShaderMaterial
var _signal:ShaderMaterial
var _rotor:Node3D
var _lamp:OmniLight3D
var _motor:MeshInstance3D
var _near:=true
var _tick:=0.
var _view_state:=-1

static func build(_a,root:Node3D,q:int,_height:Callable) -> Node3D:
    var prior:=root.get_node_or_null("GreatLighthouse")
    if prior:
        prior.set_quality(q)
        return prior
    var tower:=new()
    tower.name="GreatLighthouse"
    tower.position=BASE
    root.add_child(tower)
    tower._structure()
    tower._art()
    tower.set_quality(q)
    return tower

static func quality(_app,root:Node3D,q:int) -> void:
    var tower:=root.get_node_or_null("GreatLighthouse")
    if tower: tower.set_quality(q)

func set_restored(value:bool) -> void:
    _restored=value

func is_restored() -> bool:
    return _restored

func _polar(y:float,r:float,a:float)->Vector3:
    return Vector3(sin(a)*r,y,cos(a)*r)

func _rise(i:float)->float:
    return lerpf(PLINTH,GALLERY,clampf(i/STAIR_COUNT,0.,1.))

func _quad(data:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
    data.append(a);data.append(c);data.append(b)
    data.append(a);data.append(d);data.append(c)

func _fence(data:PackedVector3Array,r:float,t:float,u:float,y:float,h:float)->void:
    _quad(data,_polar(y,r,t),_polar(y,r,u),_polar(h,r,u),_polar(h,r,t))

func _post(data:PackedVector3Array,r:float,r2:float,t:float,y:float,h:float)->void:
    _quad(data,_polar(y,r,t),_polar(y,r2,t),_polar(h,r2,t),_polar(h,r,t))

func _flat(data:PackedVector3Array,inner:float,outer:float,t:float,u:float,y:float)->void:
    _quad(data,_polar(y,inner,t),_polar(y,outer,t),_polar(y,outer,u),_polar(y,inner,u))

func _hull(body:StaticBody3D,tag:String,shape:Shape3D,y:=0.0)->void:
    var form:=CollisionShape3D.new()
    form.name=tag
    form.shape=shape
    form.position.y=y
    body.add_child(form)

func _column(body:StaticBody3D,tag:String,r:float,y:float,h:float)->void:
    var shape:=CylinderShape3D.new()
    shape.radius=r
    shape.height=h-y
    _hull(body,tag,shape,(y+h)*.5)

func _surface(body:StaticBody3D,tag:String,points:PackedVector3Array)->void:
    var surface:=ConcavePolygonShape3D.new()
    surface.backface_collision=true
    surface.set_faces(points)
    _hull(body,tag,surface)

func _structure()->void:
    var body:=StaticBody3D.new()
    body.name="NorthSpitArchitecture"
    body.collision_mask=0
    add_child(body)
    _column(body,"Mosaic",2.333,-.32,PLINTH)
    _column(body,"Drive",SPINDLE,-.12,GALLERY+3.)
    var wall:=PackedVector3Array()
    var flight:=PackedVector3Array()
    var deck:=PackedVector3Array()
    var guards:=PackedVector3Array()
    var turn_end:=START+STAIR_COUNT
    for i:int in TURN:
        var t:=i*STEP
        var u:=t+STEP
        # A physical, open door. Windows are guarded by glazed frames.
        var sill:=2.215 if i<START or i>=TURN-START else -.19
        _fence(wall,INSIDE,t,u,sill,GALLERY)
        _fence(wall,2.320,t,u,sill,2.33)
        if i in [START,TURN-START]:
            _post(wall,INSIDE,2.320,t,-.15,2.215)
        _fence(guards,BALUSTRADE,t,u,GALLERY-.19,GALLERY+1.065)
        var slot:=posmod(turn_end-1-i,TURN)<WELL
        _flat(deck,INSIDE if slot else .69,2.66,t,u,GALLERY)
        if slot:
            _fence(guards,INSIDE,t,u,GALLERY-.083,GALLERY+1.012)
    _post(guards,.68,INSIDE,(turn_end-WELL)*STEP,GALLERY-.07,GALLERY+1.016)
    # Under-stair keeper's cabinet closes the low wedge. Neither the first
    # landing nor the upper well has a kneecap-height collision lip.
    _post(guards,.68,INSIDE,(START+15)*STEP,-.12,_rise(15)-.16)
    # The handrails have gently banked footings. They bring a capsule
    # skimming the sides back to the pitch line instead of pinning it
    # between a sloping triangle and a vertical wall.
    var section:=[Vector2(.740,.154),Vector2(.896,.118),Vector2(1.122,0),Vector2(1.272,0),Vector2(1.411,0),Vector2(1.664,.180),Vector2(1.829,.214)]
    for i:int in range(-2,STAIR_COUNT+2):
        var t:float=(i+START)*STEP
        var u:float=t+STEP
        var k:=minf(1.,minf(i+2,STAIR_COUNT+2-i)*.5)
        var l:=minf(1.,minf(i+3,STAIR_COUNT+1-i)*.5)
        for s:int in range(1,section.size()):
            var a:Vector2=section[s-1]
            var b:Vector2=section[s]
            _quad(flight,_polar(_rise(i)+a.y*k,a.x,t),_polar(_rise(i)+b.y*k,b.x,t),_polar(_rise(i+1)+b.y*l,b.x,u),_polar(_rise(i+1)+a.y*l,a.x,u))
    for i in range(20,23):
        _fence(guards,1.485,i*STEP,(i+1)*STEP,.015,.856)
    for edge in [20,23]:_post(guards,1.485,INSIDE,edge*STEP,.015,.856)
    _surface(body,"Walls",wall)
    _surface(body,"Helix",flight)
    _surface(body,"ObservationDeck",deck)
    _surface(body,"Ironwork",guards)
    for mark:Array in [["RestorationMount",Vector3(0.,1.18,.64)],["Doorstep",Vector3(0.,.044,2.354)],["UpperGallery",_polar(GALLERY+.08,2.22,1.57)],["LanternPivot",Vector3.UP*LAMP]]:
        var anchor:=Marker3D.new()
        anchor.name=mark[0]
        anchor.position=mark[1]
        add_child(anchor)

func _art()->void:
    var kit:=load(FORMS) as Resource
    if not kit:
        push_error("Great Lighthouse missing North Spit geometry")
        return
    var batches:Dictionary=kit.get_meta("meshes")
    _material=ShaderMaterial.new()
    _material.resource_name="North Spit / sea salt, teak & weathered keys"
    _material.shader=preload("res://scripts/sun_lighthouse_finish.gdshader")
    _material.set_shader_parameter(&"relief",ImageTexture.create_from_image(kit.get_meta("grain")))
    _rotor=Node3D.new()
    _rotor.position.y=LAMP
    _rotor.name="LanternBeam"
    _rotor.rotation.y=-.46
    add_child(_rotor)
    for key:String in batches:
        var piece:=MeshInstance3D.new()
        piece.name=key
        piece.mesh=batches[key]
        piece.material_override=_material
        piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if key in ["Fresnel","FarLens"]:_rotor.add_child(piece)
        else:add_child(piece)
        _parts[key]=piece
    _motor=_parts.Governor
    _rays()
    _lamp=OmniLight3D.new()
    _lamp.name="KeeperLight"
    _lamp.light_color=Color("ffc382")
    _lamp.light_energy=.72
    _lamp.omni_range=3.35
    _lamp.omni_attenuation=1.36
    _lamp.shadow_enabled=false
    _lamp.position=Vector3(0.,LAMP,0.)
    add_child(_lamp)
    _label("NorthSpitName",Vector3(0.,3.203,2.342),.00426,"ВЕЛИКИЙ МАЯК","ffedc4",24.)
    _label("NorthSpitInscription",Vector3(0.,2.963,2.342),.00239,"С Е В Е Р Н А Я   К О С А","edc278",16.)

func _label(tag:String,at:Vector3,scale_px:float,title:String,color:String,reach:float)->void:
    var line:=Label3D.new()
    line.name=tag
    line.position=at
    line.pixel_size=scale_px
    line.text=title
    line.font_size=56
    line.modulate=Color(color)
    line.outline_size=2
    line.outline_modulate=Color("11262d")
    line.double_sided=false
    line.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
    line.visibility_range_end=reach
    line.visibility_range_end_margin=.73
    add_child(line)

func _rays()->void:
    var shape:=SurfaceTool.new()
    shape.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side:float in [1.,-1.]:
        for j:int in 14:
            for k:int in [0,2,1,0,3,2]:
                var theta:float=(j+(1 if k==1 or k==2 else 0))*TAU/14.
                var end:=k>1
                var x:=cos(theta)
                var y:=sin(theta)
                var r:=2.37 if end else .363
                var p:=Vector3(side*x*r,y*r-(1.351 if end else .0),side*(41.5 if end else .721))
                var n:=Vector3(side*x,y,-.048*side).normalized()
                shape.set_normal(n)
                shape.add_vertex(p)
    var shafts:=MeshInstance3D.new()
    shafts.name="LongBeaconVolumetric"
    shafts.mesh=shape.commit()
    shafts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _signal=ShaderMaterial.new()
    _signal.resource_name="Longshore haze / dual sector sweep"
    _signal.shader=preload("res://scripts/sun_lighthouse_sweep.gdshader")
    shafts.material_override=_signal
    _rotor.add_child(shafts)

func set_quality(q:int)->void:
    _tier=clampi(q,0,2)
    if not _material:return
    _material.set_shader_parameter(&"tier",_tier)
    _signal.set_shader_parameter(&"reach",[.72,.88,1.][_tier])
    for part:MeshInstance3D in _parts.values():
        part.lod_bias=[.46,.76,1.0][_tier]
    _parts.ShadowSpire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    _parts.ShadowSpire.visible=_tier>0
    _lamp.visible=_tier>0
    _view_state=-1
    _layers()

func _layers()->void:
    # Keep the exact same apertures and powered optic from the far quarter.
    # Only the foreground needs the relay contacts and the keeper's books.
    var camera:=get_viewport().get_camera_3d() if is_inside_tree() else null
    var eye:Vector3=to_local(camera.global_position) if camera else Vector3(0.,1.6,3.)
    var dxz:=Vector2(eye.x,eye.z).length_squared()
    var foot:=dxz+(eye.y-1.59)*(eye.y-1.59)
    var above:=dxz+(eye.y-11.75)*(eye.y-11.75)
    _near=dxz<239.
    var shell:bool=dxz<([42.,86.,133.][_tier]+(9. if _view_state&1 else 0.))
    var crown:bool=above<([34.,66.,101.][_tier]+(7. if _view_state&2 else 0.))
    var drive:bool=dxz<([12.,23.,38.][_tier]+(2. if _view_state&4 else 0.)) and eye.y<11.55
    var archive:bool=foot<([15.,28.,45.][_tier]+(4. if _view_state&8 else 0.))
    var complete:bool=foot<([39.,73.,110.][_tier]+(4. if _view_state&16 else 0.))
    var state:=int(shell)+2*int(crown)+4*int(drive)+8*int(archive)+16*int(complete)
    if _view_state==state:return
    _view_state=state
    for k in ["Ashlar","Shutters"]:_parts[k].visible=shell
    for k in ["FarBody","FarCasements"]:_parts[k].visible=not shell
    for k in ["Fresnel","Lookout","LanternHouse"]:_parts[k].visible=crown
    for k in ["FarLens","FarGallery"]:_parts[k].visible=not crown
    for k in ["Engine","Governor"]:_parts[k].visible=drive
    # The actual last treads, not a proxy, are needed while looking down.
    _parts.KeeperStair.visible=drive or crown
    _parts.FarDrive.visible=not drive
    _parts.FarStair.visible=not (drive or crown)
    _parts.KeeperStudy.visible=archive
    _parts.TideScars.visible=complete

func _process(dt:float)->void:
    if not _material or not is_visible_in_tree():return
    _layers()
    _tick+=dt
    if not _near and _tick<.034:return
    var t:=minf(.13,_tick)
    _tick=0.
    var target:=1. if _restored else 0.
    if _power!=target:
        _power=move_toward(_power,target,t*.897)
        _material.set_shader_parameter(&"power",_power)
        _signal.set_shader_parameter(&"power",_power)
        _lamp.light_energy=.72+_power*.68
    _rotor.rotation.y=wrapf(_rotor.rotation.y-(.393+.226*_power)*t,-PI,PI)
    if _near:_motor.rotation.y=wrapf(_motor.rotation.y+(.442+.326*_power)*t,-PI,PI)
