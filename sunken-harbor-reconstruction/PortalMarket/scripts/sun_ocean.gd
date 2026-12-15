extends Node3D
## Sunken Harbor 07 / Windward Sound
## Mounted in the harbour lazy pack. No global clock, saved fields, physics,
## subviewports, scene texture or unbounded emitters. The old staff mechanic
## owns its original 11/18 s window. Clock is fed by ExpeditionFrontier.
const SEA := preload("res://scripts/sun_ocean.gdshader")
const CAST := preload("res://scripts/sun_ocean_cast.gdshader")
const WAKE := preload("res://scripts/sun_ocean_wake.gdshader")
const SPRAY := [Vector2(-10.95,12.67),Vector2(8.36,10.81),Vector2(20.27,-25.39),Vector2(-14.85,-6.26),Vector2(-21.79,7.59),Vector2(-11.44,-20.44),Vector2(14.89,-11.07)]
const CHART := "res://scripts/sun_ocean_chart.bin"
const FATHOM := "res://scripts/sun_ocean_fathom.bin"
const ID := "SunkenOcean"
const SKY := Color("3d92cc")
const LINE := Color("cfe3e0")
const KEY := Color("ffebbd")
const SUN := Vector3(-.49,.45,-.747)
const PERIOD := 720.
const SPEED := Vector4(137.,189.,274.,326.) * (TAU/PERIOD)
const X := Vector4(.606,-.352,1.358,.962)
const Z := Vector4(.410,.891,-.524,2.232)
const ENERGY := Vector4(.49,.26,.157,.093)
var wind := .28
var storm := 0.
var clock := 0.
var tide := -.418
var _phase := 0.
var _visual := 0.
var _grade := -1
var _sheet: MeshInstance3D
var _surface: ShaderMaterial
var _wet: ShaderMaterial
var _chart: ImageTexture
var _spectrum: ImageTexture
var _shelf:Callable
var _piles: Array[Vector3]=[]
var _stamp_cache:Image
var _bursts: Array[MeshInstance3D]=[]
var _wake: MultiMeshInstance3D
var _wake_surface: ShaderMaterial
var _hulls: Array[Node3D]=[]
var _beads: ArrayMesh
var _brightness:=1.
var _camera:Camera3D
var _last_probe:=-1

static func sea_level(t: float) -> float:
    var phase:=fposmod(t,18.)
    return -.418+.35*smoothstep(9.1,13.2,phase)*(1.-smoothstep(15.,18.,phase))

static func build(_a,root:Node3D,q:int,height:Callable)->void:
    if not is_instance_valid(root) or root.has_node(ID):return
    var water:=new()
    water.name=ID
    root.add_child(water)
    water._mount(root,q,height)

static func quality(app,root:Node3D,q:int)->void:
    if not is_instance_valid(root):return
    var water=root.get_node_or_null(ID)
    if not water:return
    water._tier(q)
    if app!=null and app.s!=null:
        water._camera=app.cam
        water.update_clock(float(app.s.time))
    water._bind_wakes(root)

func _field(path:String,n:int)->Image:
    if not FileAccess.file_exists(path):return null
    var data:=Image.new()
    if data.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
    if data.get_width()!=n or data.get_height()!=n:return null
    if data.get_format()!=Image.FORMAT_RGBA8:data.convert(Image.FORMAT_RGBA8)
    return data

func _mount(root:Node3D,q:int,height:Callable)->void:
    _shelf=height
    var atlas:=_field(CHART,512)
    if not atlas:
        # Compatibility with partial authoring exports before shore rebake.
        atlas=Image.create(128,128,false,Image.FORMAT_RGBA8)
        for i in 128:
            for j in 128:
                var x:=j*.5-31.75
                var z:=i*.5-39.75
                var h:=float(height.call(x,z)) if height.is_valid() else -4.
                atlas.set_pixel(j,i,Color(sqrt(clampf(-h*.25,0.,1.)),0.,0.,.27))
    var surf:=_field(FATHOM,256)
    if not surf:
        surf=Image.create(4,4,false,Image.FORMAT_RGBA8)
        surf.fill(Color(.5,.5,.18,.49))
    surf.generate_mipmaps()
    atlas.generate_mipmaps()
    _chart=ImageTexture.create_from_image(atlas)
    _spectrum=ImageTexture.create_from_image(surf)
    _surface=ShaderMaterial.new()
    _surface.shader=SEA
    _surface.resource_name="Windward Sound | refracted reef & capillary train"
    _surface.render_priority=-6
    _surface.set_shader_parameter(&"chart",_chart)
    _surface.set_shader_parameter(&"short_waves",_spectrum)
    _sheet=MeshInstance3D.new()
    _sheet.name="WindwardSound"
    _sheet.material_override=_surface
    _sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _sheet.custom_aabb=AABB(Vector3(-1120.,-2.,-1130.),Vector3(2240.,18.,2240.))
    add_child(_sheet)
    if root.has_meta(&"sunken_wet_sand"):
        _wet=root.get_meta(&"sunken_wet_sand") as ShaderMaterial
    _tier(q)
    set_weather(wind,storm)
    update_clock(0.)

func _tier(q:int)->void:
    q=clampi(q,0,2)
    if q==_grade:return
    _grade=q
    if _wake:
        _wake.visible=q>0
        _wake_surface.set_shader_parameter(&"cutoff",[18.,25.,35.][q])
    var grid:=PlaneMesh.new()
    grid.size=Vector2(2.,2.)
    grid.subdivide_depth=[63,87,111][q]
    grid.subdivide_width=grid.subdivide_depth
    _sheet.mesh=grid
    _surface.set_shader_parameter(&"grade",q)

func set_weather(wind_strength:float,storm_strength:float,sky:Color=SKY,horizon:Color=LINE,sun_direction:Vector3=SUN,sun_color:Color=KEY)->void:
    wind=clampf(wind_strength,0.,1.)
    storm=clampf(storm_strength,0.,1.)
    if not _surface:return
    _brightness=clampf(.26+horizon.g*.93,.33,1.09)
    if _wake_surface:_wake_surface.set_shader_parameter(&"illumination",_brightness)
    _surface.set_shader_parameter(&"air_top",sky)
    _surface.set_shader_parameter(&"air_line",horizon)
    _surface.set_shader_parameter(&"key_light",sun_color)
    _surface.set_shader_parameter(&"key_dir",sun_direction.normalized() if not sun_direction.is_zero_approx() else SUN.normalized())
    _surface.set_shader_parameter(&"ocean",Vector4(_phase,tide,wind,storm))

func update_clock(t:float,dt:float=0.)->void:
    if not is_finite(t):return
    # Game ticks are 12 Hz; predict only within the current tick. No wall-time
    # source can keep the tide running when the game was paused or unloaded.
    if dt>0. and t>=clock and t-clock<.34:
        _visual=clampf(_visual+minf(dt,.25),t,t+.08333)
    else:_visual=t
    clock=t
    _phase=fposmod(_visual,PERIOD)
    var h:=sea_level(_visual)
    if _wet and (h!=tide or dt<=0.):_wet.set_shader_parameter(&"tide",h)
    tide=h
    if _surface:_surface.set_shader_parameter(&"ocean",Vector4(_phase,tide,wind,storm))
    _advance_effects()

func water_height(x:float,z:float)->float:
    var fetch:=smoothstep(0.,13.,maxf(absf(x)-22.5,absf(z+8.5)-22.))
    var swell:=lerpf(.028+.018*wind+.014*storm,.32+.27*wind+.29*storm,fetch)
    swell*=1.-smoothstep(33.,52.,maxf(absf(x),absf(z+8.)))
    var phase:=x*X+z*Z-SPEED*_phase
    var s:=Vector4(sin(phase.x),sin(phase.y),sin(phase.z),sin(phase.w))
    return tide+swell*.9009009*(s+.22*s*s-Vector4.ONE*.11).dot(ENERGY)

func register_pile(x:float,z:float,radius:float=.13)->void:
    if not _chart or not is_finite(x) or not is_finite(z) or not is_finite(radius) or radius<=0.:return
    var point:=Vector3(x,z,radius)
    if point in _piles:return
    _piles.append(point)
    if _piles.size()==1:call_deferred("_stamp_piles")

func _stamp_piles()->void:
    if not is_inside_tree() or not _chart:return
    var image:=_field(CHART,512) if not _stamp_cache else _stamp_cache
    if not image:
        _piles.clear()
        return
    _stamp_cache=image
    image.clear_mipmaps()
    var size:=image.get_width()
    var scale:=size/64.
    for point in _piles:
        var p:=Vector2(point.x,point.y+8.)
        if maxf(absf(p.x),absf(p.y))>23.75:continue
        var radius:=clampf(point.z,.04,1.8)
        var centre:=(p+Vector2.ONE*32.)*scale
        var span:=ceili((radius+.85)*scale)
        for i in range(int(centre.x)-span,int(centre.x)+span+1):
            for j in range(int(centre.y)-span,int(centre.y)+span+1):
                var d:=(centre.distance_to(Vector2(i+.5,j+.5))/scale-radius)
                var c:=image.get_pixel(i,j)
                c.g=maxf(c.g,clampf(1.-d/.72,0.,1.))
                image.set_pixel(i,j,c)
    _piles.clear()
    image.generate_mipmaps()
    if image.get_width()==_chart.get_width():_chart.update(image)

func _build_burst()->ArrayMesh:
    # Disconnected quads, indexed by UV2. A single material gives the spray
    # and reaction rings one draw even when twenty beads are in flight.
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 21:
        for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
            st.set_uv(uv)
            st.set_uv2(Vector2(i,0.))
            st.add_vertex(Vector3(uv.x-.5,0.,uv.y-.5))
    return st.commit()

func splash(p:Vector3,strength:float=1.)->void:
    if not p.is_finite() or not is_finite(strength) or strength<=0.:return
    var slot:MeshInstance3D
    for fx in _bursts:
        if not fx.visible:
            slot=fx
            break
    if not slot:
        if _bursts.size()<3:
            slot=MeshInstance3D.new()
            slot.name="LandingRipple%d"%_bursts.size()
            if not _beads:_beads=_build_burst()
            slot.mesh=_beads
            slot.custom_aabb=AABB(Vector3(-1.9,-.3,-1.9),Vector3(3.8,1.4,3.8))
            slot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            var material:=ShaderMaterial.new()
            material.shader=CAST
            material.render_priority=-3
            slot.material_override=material
            _bursts.append(slot)
            add_child(slot)
        else:
            slot=_bursts[0]
            for fx in _bursts:
                if float(fx.get_meta(&"birth"))<float(slot.get_meta(&"birth")):slot=fx
    slot.position=p
    slot.set_meta(&"birth",_visual)
    slot.set_meta(&"force",clampf(strength,.27,1.7))
    slot.visible=true
    _burst_tick(slot)

func _burst_tick(slot:MeshInstance3D)->void:
    var age:=_visual-float(slot.get_meta(&"birth"))
    if age<0. or age>=1.34:
        slot.hide()
        return
    var p:=slot.position
    slot.position.y=water_height(p.x,p.z)
    var packet:=Vector4(age,float(slot.get_meta(&"force")),[6.,13.,20.][_grade],_brightness)
    slot.material_override.set_shader_parameter(&"packet",packet)

func _bind_wakes(root:Node3D)->void:
    if _wake or not root.has_node("SunkenFleet"):return
    var strips:=MultiMesh.new()
    strips.transform_format=MultiMesh.TRANSFORM_3D
    var plane:=PlaneMesh.new()
    plane.size=Vector2.ONE
    plane.subdivide_width=4
    plane.subdivide_depth=9
    strips.mesh=plane
    var boats:=root.get_node_or_null("SunkenFleet")
    if boats:
        for n in boats.get_children():
            if n is Node3D and n.has_meta(&"sunken_wake") and _hulls.size()<2:_hulls.append(n)
    strips.instance_count=2+_hulls.size()
    # Current flows from west to east past both stationary skiffs.
    strips.set_instance_transform(0,_strip(Vector3(9.90,0.,1.92),1.58,Vector2(.98,2.98),false))
    strips.set_instance_transform(1,_strip(Vector3(-10.98,0.,1.78),1.42,Vector2(1.10,3.60),false))
    strips.custom_aabb=AABB(Vector3(-105.,-2.,-112.),Vector3(210.,3.8,210.))
    _wake=MultiMeshInstance3D.new()
    _wake.name="TideRaces"
    _wake.multimesh=strips
    _wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _wake_surface=ShaderMaterial.new()
    _wake_surface.shader=WAKE
    _wake_surface.render_priority=-4
    _wake_surface.set_shader_parameter(&"short_waves",_spectrum)
    _wake_surface.set_shader_parameter(&"cutoff",[18.,25.,35.][_grade])
    _wake_surface.set_shader_parameter(&"illumination",_brightness)
    _wake.material_override=_wake_surface
    _wake.visible=_grade>0
    add_child(_wake)
    _move_wakes()

func _strip(p:Vector3,yaw:float,dimensions:Vector2,travelling:bool)->Transform3D:
    var span:=Vector3(dimensions.x*3.6,1.,dimensions.y*1.43)
    var basis:=Basis(Vector3.UP,yaw+(PI if travelling else 0.))
    p.y=0.
    # PlaneMesh UV.y increases along local +Z, from contact to foam tail.
    p+=basis.z*dimensions.y*.77
    return Transform3D(basis.scaled_local(span),p)

func _move_wakes()->void:
    if not _wake or not _wake.visible:return
    _wake_surface.set_shader_parameter(&"ocean",Vector4(_phase,tide,wind,storm))
    for i in _hulls.size():
        var boat:=_hulls[i]
        var pose:=Transform3D(Basis.IDENTITY,Vector3(0.,0.,-220.))
        if is_instance_valid(boat) and boat.is_inside_tree() and boat.is_visible_in_tree():
            var heading:=boat.global_basis.z
            pose=_strip(boat.global_position,atan2(heading.x,heading.z),boat.get_meta(&"sunken_wake"),true)
        _wake.multimesh.set_instance_transform(2+i,pose)

func _advance_effects()->void:
    _move_wakes()
    for slot in _bursts:
        if slot.visible:_burst_tick(slot)
    if _grade==0 or not is_instance_valid(_camera) or not _camera.is_inside_tree() or not is_inside_tree():return
    # One short, local rock spray on high-energy crests. The probe is
    # distance-gated and never creates an unbounded stream of particles.
    var pulse:=floori(_visual*1.18)
    if pulse==_last_probe:return
    _last_probe=pulse
    var cam:=_camera.global_position
    for i in SPRAY.size():
        var spot:Vector2=SPRAY[posmod(i+pulse,SPRAY.size())]
        if Vector2(cam.x,cam.z).distance_squared_to(spot)>156.:continue
        var crest:=water_height(spot.x,spot.y)-tide
        if crest<.011-.006*storm:continue
        # An intertidal rock can stand on dry sand at ebb.
        if _shelf.is_valid() and float(_shelf.call(spot.x,spot.y))>tide+crest-.026:continue
        splash(Vector3(spot.x,tide,spot.y),.43+storm*.52+4.*crest)
        break
