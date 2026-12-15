extends Node3D
## ID7 · Three Tides. Only local biology and pose rendering. No inventory,
## collision, awards, inherited global clock, swimming override or store loads.
const ID := "SunkenEcology"
const KIT := "res://scripts/sun_ecology_reef.res"
const SURFACE := preload("res://scripts/sun_ecology.gdshader")
const PLANKTON := preload("res://scripts/sun_ecology_motes.gdshader")
const BEDS := [Vector3(15.72,-1.23,-24.35),Vector3(-15.63,.08,-18.30),Vector3(14.83,-1.85,-20.18)]
# Dry and wet layers are batched by sight line rather than individual species.
const LAYERS := {
    "Rosebank":0,"PlumBank":0,"BlueChapel":0,
    "TideStreet":1,"WestEstuary":1,"EastEstuary":1,"BellCanal":1,
    "RosebankClose":2,"BlueChapelClose":2,"TideStreetClose":2,
}
const RANGE := [[10.6,14.8,21.5],[7.7,11.5,16.0],[3.4,6.2,9.6],[6.8,10.6,15.1]]
const VIEW := [7.25,10.9,15.2]
# Merchant phenotype, x,z, orbit radii, orientation, length, angular speed,
# preferred depth, maximum inhabitants by grade. Habitat caps are local, not
# catch quotas. Every market species has an animated free-swimming counterpart.
const SHOALS := [
    [1,-10.98,8.88,.44,.38,-.68,.206,1.23,.151,3,5,7],
    [2,-11.98,10.22,.58,.46,.37,.316,.65,.241,1,2,4],
    [3,-9.95,8.12,.196,.187,-.23,.427,1.45,.156,1,2,3],
    [4,-13.22,11.18,.63,.58,-.23,.417,.82,.213,1,2,2],
    [5,10.83,8.50,.80,.53,-.14,.465,.93,.382,2,3,5],
    [6,12.10,9.02,.616,.38,.12,.752,.56,.675,1,1,1],
    [7,13.54,9.23,.51,.24,.08,.269,.83,.39,1,2,4],
    [8,9.94,7.94,.25,.30,.53,.222,.67,.43,1,2,2],
    [9,17.36,-22.38,.385,.465,.36,.218,1.06,.187,2,4,6],
    [10,15.93,-20.13,.33,.29,-.47,.287,.77,.241,1,2,2],
    [11,18.94,-20.93,.47,.416,.63,.342,.86,.29,1,2,3],
    [12,17.05,-19.86,.428,.25,.04,.431,.53,.314,1,2,2],
    [7,16.10,-15.45,.209,.324,.10,.223,.83,.793,2,3,4],
    [7,-15.53,-18.88,.554,.164,-.04,.178,.61,.234,2,3,5],
    [1,3.76,-16.02,.364,.21,-.01,.205,.96,.191,1,2,4],
    [13,21.12,-16.91,.211,.681,.04,.475,.43,1.32,1,2,3],
]
const HALF := [.0,.191,.33,.14,.302,.278,.193,.384,.51,.477,.31,.281,.461,.569]
const PLUMES := [
    Vector3(16.83,.74,-23.57),Vector3(17.91,.79,-20.71),Vector3(-15.66,.64,-18.90),
    Vector3(16.22,.35,-15.38),Vector3(20.95,.79,-17.74),Vector3(12.57,.42,8.16)
]

class Shoal:
    var batch: MultiMeshInstance3D
    var p:Vector2
    var radii:Vector2
    var angle:float
    var size_m:float
    var species:int
    var speed:float
    var depth:float
    var offset:float
    var cap:Vector3i
    var fins:Array[Vector4]=[]
    var awake:=false

var _sea:Node
var _bed:Callable
var _cam:Camera3D
var _sun:DirectionalLight3D
var _paint:ShaderMaterial
var _dots:ShaderMaterial
var _schools:Array[Shoal]=[]
var _growth:Array[MeshInstance3D]=[]
var _clouds:Array[MultiMeshInstance3D]=[]
var _lids:Array[MeshInstance3D]=[]
var _gems:Array[MeshInstance3D]=[]
var _grade:=-1
var _visual:=.0
var _now:=-1.
var _look:=Vector3(900.,900.,900.)
var _illumination:=-1.
var _last_forward:=Vector3.ZERO

static func build(_a, root:Node3D, q:int, height:Callable) -> void:
    if not is_instance_valid(root) or root.has_node(ID) or not height.is_valid():return
    var started:=Time.get_ticks_usec()
    var kit:=load(KIT) as Resource
    var sea:=root.get_node_or_null("SunkenOcean")
    if not is_instance_valid(sea) or not kit or not kit.has_meta("colonies"):
        push_error("Sunken ecology requires the local tide and colony pack")
        return
    var scene:=new()
    scene.name=ID
    root.add_child(scene)
    scene._mount(kit,sea,q,height)
    scene.set_meta(&"build_us",Time.get_ticks_usec()-started)

static func quality(app, root:Node3D, q:int) -> void:
    if not is_instance_valid(root):return
    var actor=root.get_node_or_null(ID)
    if not actor:return
    if app!=null:
        actor._cam=app.cam
        actor._sun=app.sun
    actor._set_quality(q)
    actor._advance(.0,true)

func _mount(kit:Resource,sea:Node,q:int,height:Callable) -> void:
    _bed=height
    _sea=sea
    var meshes:Dictionary=kit.get_meta("colonies")
    var tex:=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,kit.get_meta("pores"))
    tex.generate_mipmaps()
    _paint=ShaderMaterial.new()
    _paint.shader=SURFACE
    _paint.resource_name="Three Tides | living lime, nacre and iridescence"
    _paint.set_shader_parameter(&"pores",ImageTexture.create_from_image(tex))
    _dots=ShaderMaterial.new()
    _dots.shader=PLANKTON
    for key:String in LAYERS:_patch(self,meshes[key],LAYERS[key])
    for i:int in BEDS.size():_shell(meshes,i)
    var random:=RandomNumberGenerator.new()
    random.seed=708361
    for row:Array in SHOALS:
        var mesh:ArrayMesh=meshes["hf_%02d"%row[0] if row[0]<=12 else "Parasol"]
        _shoal(mesh,row,random)
    var plate:=QuadMesh.new()
    plate.size=Vector2.ONE
    for site:Vector3 in PLUMES:_plume(plate,site,random)
    _set_quality(q)
    _advance(.0,true)

func _patch(parent:Node3D,mesh:ArrayMesh,tier:int) -> MeshInstance3D:
    var g:=MeshInstance3D.new()
    g.name=mesh.resource_name
    g.mesh=mesh
    g.material_override=_paint
    g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    g.extra_cull_margin=.19
    g.visibility_range_end_margin=.47
    g.set_meta(&"tier",tier)
    parent.add_child(g)
    _growth.append(g)
    return g

func _shell(meshes:Dictionary,i:int) -> void:
    var p:Vector3=BEDS[i]
    var anchor:=Marker3D.new()
    anchor.name="SunShell%d"%i
    anchor.position=Vector3(p.x,float(_bed.call(p.x,p.z))+.16,p.z)
    anchor.set_meta(&"pearl_type",["ivory","azure","blush"][i])
    add_child(anchor)
    var base:=Node3D.new()
    base.name="Byssus"
    var dx:float=(float(_bed.call(p.x+.13,p.z))-float(_bed.call(p.x-.13,p.z)))/.26
    var dz:float=(float(_bed.call(p.x,p.z+.13))-float(_bed.call(p.x,p.z-.13)))/.26
    base.basis=Basis(Vector3.BACK,atan(dx*.78))*Basis(Vector3.RIGHT,-atan(dz*.78))*Basis(Vector3.UP,p.y)
    anchor.add_child(base)
    var lower:=_patch(base,meshes["Basin%d"%i],3)
    var upper:=_patch(base,meshes["Valve%d"%i],3)
    var gem:=_patch(base,meshes["Pearl%d"%i],3)
    for c in [lower,upper,gem]:c.position.z=-.257
    _lids.append(upper)
    _gems.append(gem)
    set_shell(i,0.,true)

# Driver #10 is the only authority on whether a pearl is available. A failed
# extraction, cancellation or reloading can reapply this exact pose directly.
func set_shell(index:int, opened:float, has_pearl:bool) -> void:
    if index<0 or index>=_lids.size() or not is_finite(opened):return
    _lids[index].rotation.x=-.066-1.185*clampf(opened,0.,1.)
    _gems[index].visible=has_pearl

func _batch(key:String,shape:Mesh,count:int,material:ShaderMaterial) -> MultiMeshInstance3D:
    var g:=MultiMeshInstance3D.new()
    g.name=key
    g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    g.material_override=material
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    # GLES compatibility combines instance and vertex pigment. Supply a
    # neutral white to avoid zeroing the lateral stripes on custom-data draws.
    mm.use_colors=true
    mm.use_custom_data=true
    mm.mesh=shape
    mm.instance_count=count
    for k in count:mm.set_instance_color(k,Color.WHITE)
    g.multimesh=mm
    add_child(g)
    return g

func _shoal(mesh:ArrayMesh,row:Array,rng:RandomNumberGenerator) -> void:
    var s:=Shoal.new()
    s.species=row[0]
    s.p=Vector2(row[1],row[2])
    s.radii=Vector2(row[3],row[4])
    s.angle=row[5]
    s.size_m=row[6]
    s.speed=row[7]
    s.depth=row[8]
    s.cap=Vector3i(row[9],row[10],row[11])
    s.offset=rng.randf_range(0.,TAU)
    s.batch=_batch("Shoal%02d_%s"%[_schools.size(),mesh.resource_name],mesh,s.cap.z,_paint)
    s.batch.position=Vector3(s.p.x,0,s.p.y)
    s.batch.visible=false
    var bound:=maxf(s.radii.x,s.radii.y)*1.44+s.size_m*.96+.41
    s.batch.custom_aabb=AABB(Vector3(-bound,-3.6,-bound),Vector3(2.*bound,3.68,2.*bound))
    var school:=s.batch.multimesh
    var spacing:=minf(2.27,(TAU-.25)/s.cap.z)
    for j in s.cap.z:
        # Time lag along one curved track, lane, size and vertical phase.
        s.fins.append(Vector4(-j*spacing+rng.randf_range(-.04,.04),rng.randf_range(.69,1.18),rng.randf_range(.78,1.07),rng.randf()))
        school.set_instance_custom_data(j,Color(rng.randf(),rng.randf_range(5.77,9.17),0.,1.))
    _schools.append(s)

func _plume(plate:Mesh,site:Vector3,rng:RandomNumberGenerator) -> void:
    var g:=_batch("Plankton%d"%_clouds.size(),plate,26,_dots)
    var mm:=g.multimesh
    g.position=Vector3(site.x,0.,site.z)
    g.custom_aabb=AABB(Vector3(-1.4,-3.45,-1.4),Vector3(2.8,3.49,2.8))
    for j in mm.instance_count:
        var foam:=j%4==0
        var extent:=.113 if foam else site.y
        var dx:=rng.randf_range(-extent,extent)
        var dz:=rng.randf_range(-extent,extent)
        var h:float=_bed.call(site.x+dx,site.z+dz)
        mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3(dx,h+.098,dz)))
        var speed:=rng.randf_range(.21,.39) if foam else rng.randf_range(.035,.09)
        var diameter:=rng.randf_range(.024,.051) if foam else rng.randf_range(.006,.011)
        mm.set_instance_custom_data(j,Color(rng.randf(),speed,float(foam),diameter))
    _clouds.append(g)

func _set_quality(q:int) -> void:
    q=clampi(q,0,2)
    if q==_grade:return
    _grade=q
    _paint.set_shader_parameter(&"grade",q)
    for g in _growth:
        var tier:=int(g.get_meta(&"tier"))
        g.visibility_range_end=RANGE[tier][q]
    for g in _clouds:
        g.visibility_range_end=[4.1,6.6,9.65][q]
        g.multimesh.visible_instance_count=[6,15,26][q]
    for s in _schools:
        s.batch.multimesh.visible_instance_count=s.cap[q]
    _now=-1.

func _process(dt:float) -> void:_advance(dt,false)

func _advance(dt:float,force:bool) -> void:
    if not is_instance_valid(_sea):return
    if not is_instance_valid(_cam):_cam=get_viewport().get_camera_3d()
    var eye:=_cam.global_position if is_instance_valid(_cam) else Vector3(0.,1.59,9.34)
    var t:=float(_sea.clock)
    # Interpolate the 12 Hz expedition clock within one tick, never over a
    # paused menu. No timestamp from the device or shader TIME is involved.
    if dt>0. and t>=_visual-.084 and t<_visual+.33:
        _visual=clampf(_visual+minf(dt,.25),t,t+.08333)
    else:_visual=t
    var day:=clampf(_sun.light_energy*1.18-.16,.05,1.) if is_instance_valid(_sun) else 1.
    if absf(day-_illumination)>.011:
        _illumination=day
        _paint.set_shader_parameter(&"daylight",day)
        _dots.set_shader_parameter(&"daylight",day)
    var forward:=-_cam.global_basis.z if is_instance_valid(_cam) else Vector3.FORWARD
    if not force and _visual==_now and eye.distance_squared_to(_look)<.000025 and forward.distance_squared_to(_last_forward)<.000025:return
    _last_forward=forward
    _now=_visual
    _look=eye
    var flow:=Vector4(fposmod(_visual,720.),float(_sea.tide),float(_sea.wind),float(_sea.storm))
    _paint.set_shader_parameter(&"current",flow)
    _dots.set_shader_parameter(&"current",flow)
    var p:=Vector2(eye.x,eye.z)
    # Reject schools in the blind sector before doing any per-body math.
    # The sphere extends beyond the whole ellipse (and both tide bounds).
    # Viewport geometry is read live for phone landscape / tablet rotation.
    var cone:=-1.
    if is_instance_valid(_cam) and _cam.projection==Camera3D.PROJECTION_PERSPECTIVE:
        var view:=get_viewport().get_visible_rect().size
        var ratio:=view.x/maxf(1.,view.y)
        if _cam.keep_aspect==Camera3D.KEEP_WIDTH:ratio=view.y/maxf(1.,view.x)
        var span:=tan(deg_to_rad(_cam.fov*.5))
        cone=1./sqrt(1.+span*span*(1.+ratio*ratio))
    for s in _schools:
        var radius:float=VIEW[_grade]+(.51 if s.awake else 0.)
        var alive:=s.p.distance_squared_to(p)<radius*radius and eye.y<8.
        if alive and cone>.0:
            var ray:=Vector3(s.p.x,-.26-s.depth,s.p.y)-eye
            var bounds:=.67+maxf(s.radii.x,s.radii.y)*1.33+s.size_m
            alive=forward.dot(ray)>=ray.length()*cone-bounds-(.32 if s.awake else .0)
        if alive!=s.awake:
            s.awake=alive
            s.batch.visible=alive
        if alive:_swim(s,p,_visual)

func _swim(s:Shoal,visitor:Vector2,t:float) -> void:
    var mm:=s.batch.multimesh
    var near:=s.p-visitor
    var phase:=t*s.speed+s.offset
    var fright:=1.-smoothstep(.31,1.57,near.length())
    if s.species==13:fright=0.
    for j in s.cap[_grade]:
        var fin:=s.fins[j]
        var theta:=phase+fin.x+.12*sin(.82*phase+fin.w*TAU)
        var dir:=Vector2.from_angle(theta)
        var tangent:=(dir.orthogonal()*s.radii).rotated(s.angle).normalized()
        var shift:=(dir*s.radii*fin.y).rotated(s.angle)
        # Maintains a group arc instead of random independent darts. Individuals
        # lean away from the visitor, retaining heading along the inside lane.
        if fright>.0:
            var avoid:=(near+shift).normalized()*fright
            shift+=avoid*(.117+.093*fin.w)
            tangent=(tangent+avoid*.57).normalized()
        var size:=s.size_m*fin.z
        var pad:float=size*HALF[s.species]+.022
        var pos:=s.p+shift
        var crest:float=_sea.water_height(pos.x,pos.y)-pad
        var floor_y:=float(_bed.call(pos.x,pos.y))+pad
        if floor_y>crest:
            # Pull into the deeper centre of this same school at low water.
            shift*=.42
            pos=s.p+shift
            crest=float(_sea.water_height(pos.x,pos.y))-pad
            floor_y=float(_bed.call(pos.x,pos.y))+pad
        var rest:=crest+pad-s.depth-fright*.039+sin(theta*1.8+fin.w*TAU)*.052
        if s.species==13:rest+=.21-.21*j+.065*sin(theta)
        var h:=clampf(rest,floor_y,maxf(crest,floor_y))
        var basis:=Basis(Vector3.UP,-tangent.angle())*Basis(Vector3.RIGHT,.12*sin(theta)+.043*fin.w)
        mm.set_instance_transform(j,Transform3D(basis.scaled(Vector3.ONE*size),Vector3(shift.x,h,shift.y)))
