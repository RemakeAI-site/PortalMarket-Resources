extends Node3D
## Copper 06 • Cinder Sky. The key, local weather, wind and forecast belong
## to the disposable level only. No writes to clocks, progress or inventory.
## C11 reads storm/dust/shelter [0..1], wind_speed (x,z m/s) and phase.
const SKY_PROGRAM := preload("res://scripts/cpr_atmosphere_cinder.gdshader")
const TABLE := "res://scripts/cpr_atmosphere_dry.bin"
const KEY := "CopperAtmosphere"
const PERIOD := 270.
const LIGHT := [&"basis",&"light_color",&"light_energy",&"light_specular",
    &"directional_shadow_mode",&"directional_shadow_max_distance",&"directional_shadow_split_1",
    &"directional_shadow_fade_start",&"shadow_bias",&"shadow_normal_bias",&"shadow_blur",&"shadow_opacity"]
const AIR := [&"sky",&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure",
    &"fog_enabled",&"fog_light_color",&"fog_density",&"fog_sky_affect",&"fog_sun_scatter"]
# x,z,half-width,half-depth. Eaves protect the repair bay, dispatch, power
# hall and casting floor. The open inspection walk ABOVE the hall is exterior.
const ROOFS := [Vector4(-9.50,-.60,5.72,3.57),Vector4(17.9,-1.75,3.27,3.45),Vector4(5.5,-17.26,4.74,4.19)]
const CEILING := [3.72,4.46,4.81]
const ESE := Vector2(.976,.216)
const WIND := Vector4(28.,48.,73.,88.)
const SILT := Vector4(61.,86.,121.,141.)
const SQUALL := Vector4(106.,114.,117.,125.)
const GOLD := Vector4(141.,173.,186.,211.)
const RED := Vector4(181.,209.,220.,253.)

var phase := 0.
var wind_speed := Vector2.ZERO
var storm := 0.
var dust := 0.
var shelter := 0.
var golden := 0.
var dusk := 0.
var _clock := 0.
var _step := 0.
var _grade := 1
var _tier := -1
var _quiet := false
var _sun: DirectionalLight3D
var _env: Environment
var _cam: Camera3D
var _forge: Node
var _sky: Sky
var _cloud: ShaderMaterial
var _weather: Image
var _packet: ImageTexture
var _air: ImageTexture
var _old_light := {}
var _old_env := {}

static func apply(app, q:int) -> void:
    if not is_instance_valid(app.level) or not app.env or not is_instance_valid(app.sun): return
    var rig:Node = app.level.get_node_or_null(KEY)
    if not rig:
        rig = new()
        rig.name = KEY
        if not rig._install(app):
            rig.free()
            return
        app.level.add_child(rig)
    rig.set_quality(q)

static func _read(obj:Object, fields:Array) -> Dictionary:
    var result := {}
    for k in fields: result[k] = obj.get(k)
    return result

func _exit_tree() -> void:
    if not is_instance_valid(_env) or _env.sky != _sky: return
    for k in _old_env: _env.set(k,_old_env[k])
    if is_instance_valid(_sun):
        for k in _old_light: _sun.set(k,_old_light[k])

func _install(app) -> bool:
    var bytes := FileAccess.get_file_as_bytes(TABLE)
    if bytes.size()!=131072:
        push_error("Copper 06: missing 256x256 dry windfield")
        return false
    var tex := Image.create_from_data(256,256,false,Image.FORMAT_RG8,bytes)
    tex.generate_mipmaps()
    _air = ImageTexture.create_from_image(tex)
    _env = app.env
    _sun = app.sun
    _quiet = app._held_quiet
    _cam = app.cam
    _forge = app.level.find_child("GreatCopperForge",true,false)
    _old_light = _read(_sun,LIGHT)
    _old_env = _read(_env,AIR)
    # Keeping material bindings static avoids invalidating the convolved
    # sky on each gust. The only streamed data is two nearest RGBA texels.
    _weather = Image.create(2,1,false,Image.FORMAT_RGBAF)
    _packet = ImageTexture.create_from_image(_weather)
    _cloud = ShaderMaterial.new()
    _cloud.shader = SKY_PROGRAM
    _cloud.resource_name = "06 • lee of the west mesas"
    _cloud.set_shader_parameter(&"forecast",_packet)
    _cloud.set_shader_parameter(&"windfield",_air)
    _sky = Sky.new()
    _sky.radiance_size = Sky.RADIANCE_SIZE_32
    _sky.process_mode = Sky.PROCESS_MODE_QUALITY
    _sky.sky_material = _cloud
    _env.sky = _sky
    _install_local(app.world)
    return true

func set_quality(q:int) -> void:
    _grade = clampi(q,0,2)
    _env.sky = _sky
    _env.fog_enabled = true
    _env.fog_sky_affect = .014
    _env.fog_sun_scatter = .018
    _env.tonemap_exposure = .958
    _sun.light_specular = .362
    _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if _grade>1 else DirectionalLight3D.SHADOW_ORTHOGONAL
    _sun.directional_shadow_max_distance = 32. if _grade>1 else 21.
    _sun.directional_shadow_split_1 = .297
    _sun.directional_shadow_fade_start = .787
    _sun.shadow_opacity = .79
    _sun.shadow_normal_bias = 1.08
    _sun.shadow_bias = .055
    _sun.shadow_blur = 1.91
    seek(_clock)

static func shelter_at(p:Vector3) -> float:
    var result := 0.
    for i in ROOFS.size():
        var roof:Vector4 = ROOFS[i]
        var edge := maxf(absf(p.x-roof.x)-roof.z,absf(p.z-roof.y)-roof.w)
        result = maxf(result,1.-smoothstep(-.58,.57,maxf(edge,p.y-float(CEILING[i]))))
    return result

static func _pulse(t:float,r:Vector4) -> float:
    return smoothstep(r.x,r.y,t)-smoothstep(r.z,r.w,t)

# Closed-form integral of smoothstep. Advection stays continuous through
# every speed change and across the seam; seek(116) reproduces the same wind.
static func _area(t:float,a:float,b:float) -> float:
    if t<=a: return 0.
    if t>=b: return t-(a+b)*.5
    var u := (t-a)/(b-a)
    return (b-a)*u*u*u*(1.-.5*u)

static func _travel(t:float,r:Vector4,cycles:float) -> float:
    return cycles*(r.z+r.w-r.x-r.y)*.5+_area(t,r.x,r.y)-_area(t,r.z,r.w)

func seek(seconds:float) -> void:
    if not is_finite(seconds) or not is_instance_valid(_sun) or not _env or _env.sky!=_sky: return
    # The existing browser governor may turn the directional shadow map
    # off independently of the quality menu. Obey it; never force it on.
    var quality := _grade if _sun.shadow_enabled else 0
    if quality!=_tier:
        _tier = quality
        _cloud.set_shader_parameter(&"tier",_tier)
        _local_grade()
    _clock = seconds
    var t := fposmod(seconds,PERIOD)
    phase = t
    var cycles := floorf(seconds/PERIOD)
    var gale := _pulse(t,WIND)
    var haze := _pulse(t,SILT)
    storm = _pulse(t,SQUALL)
    dust = .069+.155*gale+.438*haze+.491*storm
    golden = _pulse(t,GOLD)
    dusk = _pulse(t,RED)
    var speed := 1.49+1.72*gale+.83*haze+3.91*storm+.23*cos(seconds*.47)
    var span := 1.49*seconds+1.72*_travel(t,WIND,cycles)+.83*_travel(t,SILT,cycles)+3.91*_travel(t,SQUALL,cycles)+(.23/.47)*sin(seconds*.47)
    wind_speed = ESE*speed
    if _quiet: span*=.12
    var pos := _cam.global_position if is_instance_valid(_cam) and _cam.is_inside_tree() else Vector3.ZERO
    shelter = shelter_at(pos)
    var slope := clampf(golden*.624+dusk,0.,1.)
    var ray := Vector3(-.954-.123*slope,.784-.566*slope+.049*golden,-1.).normalized()
    _weather.set_pixel(0,0,Color(golden,dusk,dust,storm))
    _weather.set_pixel(1,0,Color(ray.x,ray.y,ray.z,span))
    _packet.update(_weather)
    _sun.basis = Basis.looking_at(-ray,Vector3.UP)
    _sun.light_color = Color("ffe0b9").lerp(Color("ffb067"),golden).lerp(Color("ff6848"),dusk)
    _sun.light_energy = (1.067-.366*dusk-.131*golden-.178*haze-.462*storm)*(1.-shelter*(.32 if _tier else .52))
    _env.ambient_light_color = Color("afc9db").lerp(Color("acacc6"),golden).lerp(Color("a199bd"),dusk).lerp(Color("d5d3c9"),.49*shelter)
    _env.ambient_light_energy = .693-.103*dusk+.021*storm+.019*shelter
    _env.fog_light_color = Color("a88f83").lerp(Color("da8c61"),golden).lerp(Color("ab5961"),dusk).lerp(Color("ce9467"),haze*.47+storm*.47)
    _env.fog_density = (.00595+.0048*haze+.0142*storm+.0013*dusk)*(1.-.81*shelter)
    _local_update(pos,span)

func _process(delta:float) -> void:
    _step += delta
    if _step<(.048 if _tier==0 or _quiet else .032): return
    seek(_clock+_step)
    _step=0.

# Windward lips are anchored to the terrain, deliberately absent beneath
# the three roofs. Near the railway one follows the arroyo below the deck.
const LIPS := [
    Vector4(-8.41,6.91,3.34,.46),Vector4(-2.89,4.67,5.17,.37),
    Vector4(3.81,8.17,5.97,.53),Vector4(6.22,3.47,5.61,.33),
    Vector4(9.37,.33,4.34,.44),Vector4(13.91,4.24,5.33,.39),
    Vector4(-18.97,4.35,3.97,.66),Vector4(-3.56,-3.91,6.81,.42),
    Vector4(-16.32,-8.97,4.01,.59),Vector4(-8.69,-8.31,5.11,.47),
    Vector4(-11.36,-15.42,5.24,.67),Vector4(-14.81,-21.53,4.77,.53),
    Vector4(-8.1,-24.79,6.06,.81),Vector4(4.38,-11.86,6.82,.52),
    Vector4(8.42,-7.94,4.17,.34),Vector4(11.36,-14.07,8.42,.94),
    Vector4(-19.06,-10.78,5.57,.78),Vector4(-7.80,-18.52,4.48,.35)
]
const COUNT := [284,679,1116]
# Existing source positions: C04 door soffits, C05 task lights, C06 gallery
# entries and C07 tap. Distance gates bound the illuminated geometry set.
const FIXTURES := [
    [Vector3(-12.45,2.61,3.28),"ffbd78",.55,3.95],
    [Vector3(-7.15,2.61,3.28),"ffd38e",.53,3.95],
    [Vector3(17.7,2.97,1.98),"adddd1",.58,4.32],
    [Vector3(-12.32,3.28,-1.77),"ffda9c",.73,4.58],
    [Vector3(-7.12,3.28,-1.31),"ffdbac",.66,4.58],
    [Vector3(17.49,3.97,-2.64),"afe7e2",.69,5.11],
    [Vector3(4.32,4.43,-17.76),"ffe2be",.74,5.81],
    [Vector3(15.87,2.30,-6.91),"ffcb86",.58,3.47],
    [Vector3(15.87,2.30,-19.09),"ffcb86",.58,3.47],
    [Vector3(5.49,3.61,-12.98),"ffac54",.61,4.62]
]
var _grains:MultiMeshInstance3D
var _stream:MeshInstance3D
var _vent:MultiMeshInstance3D
var _sand:ShaderMaterial
var _lee:ShaderMaterial
var _plume:ShaderMaterial
var _heat:ShaderMaterial
var _vapours:Array[MeshInstance3D]=[]
var _worklights:Array[SpotLight3D]=[]
var _kiln:OmniLight3D
var _low_power:=false

func _batch(label:String,count:int,mat:ShaderMaterial,bounds:AABB) -> MultiMeshInstance3D:
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=QuadMesh.new()
    mm.instance_count=count
    var rng:=RandomNumberGenerator.new()
    rng.seed=615901
    for i in count:
        mm.set_instance_transform(i,Transform3D.IDENTITY)
        mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    mm.custom_aabb=bounds
    var node:=MultiMeshInstance3D.new()
    node.name=label
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.multimesh=mm
    node.material_override=mat
    add_child(node)
    return node

func _install_local(world) -> void:
    _low_power=OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
    _sand=ShaderMaterial.new()
    _sand.shader=preload("res://scripts/cpr_atmosphere_grit.gdshader")
    for i in ROOFS.size():
        _sand.set_shader_parameter(["west","east","north"][i],ROOFS[i])
    _sand.set_shader_parameter(&"roof_top",Vector3(CEILING[0],CEILING[1],CEILING[2]))
    _grains=_batch("WindborneQuartz",COUNT[2],_sand,AABB(Vector3(-26,0,-35),Vector3(52,7,53)))
    _lee=ShaderMaterial.new()
    _lee.shader=preload("res://scripts/cpr_atmosphere_lee.gdshader")
    _lee.set_shader_parameter(&"windfield",_air)
    _make_streams(world)
    _plume=ShaderMaterial.new()
    _plume.shader=preload("res://scripts/cpr_atmosphere_breath.gdshader")
    _plume.set_shader_parameter(&"windfield",_air)
    _vent=_batch("WestWorkshopRelief",11,_plume,AABB(Vector3(-15.5,6.92,-5.),Vector3(12.,6.,6.)))
    _vent.visibility_range_end=30.
    _vent.visibility_range_end_margin=1.
    _heat=ShaderMaterial.new()
    for i in 2:
        var plume:=MeshInstance3D.new()
        var quad:=QuadMesh.new()
        quad.size=Vector2(1.77,1.68) if i==0 else Vector2(2.73,2.19)
        plume.name="CastThermals" if i==0 else "HighTapThermals"
        plume.position=Vector3(4.14,2.22,-19.18) if i==0 else Vector3(4.12,6.89,-20.04)
        plume.mesh=quad
        plume.material_override=_heat
        plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        plume.visible=false
        add_child(plume)
        _vapours.append(plume)
    for i in FIXTURES.size():
        var e:Array=FIXTURES[i]
        var lamp:=SpotLight3D.new()
        lamp.name="Downlight%02d"%i
        lamp.position=e[0]
        lamp.rotation.x=-PI*.5
        lamp.light_color=Color(e[1])
        lamp.spot_range=e[3]
        lamp.spot_angle=46.
        lamp.spot_attenuation=1.12
        lamp.spot_angle_attenuation=.82
        lamp.shadow_enabled=false
        lamp.light_specular=.24
        lamp.visible=false
        add_child(lamp)
        _worklights.append(lamp)
    _kiln=OmniLight3D.new()
    _kiln.name="TapLight"
    _kiln.position=Vector3(4.42,2.00,-19.05)
    _kiln.light_color=Color("ff842c")
    _kiln.omni_range=2.32
    _kiln.light_specular=.29
    _kiln.omni_attenuation=1.17
    _kiln.shadow_enabled=false
    _kiln.visible=false
    add_child(_kiln)

func _make_streams(world) -> void:
    var strip:=SurfaceTool.new()
    strip.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in LIPS.size():
        var row:Vector4=LIPS[i]
        for j in 11:
            var u:=float(j)*.1
            var p:=Vector2(row.x,row.y)+ESE*row.z*u
            var y:float=world.copper_height(p.x,p.y)
            for k in 2:
                strip.set_uv(Vector2(u,float(k)))
                strip.set_uv2(Vector2(.317*float(i),row.w))
                strip.add_vertex(Vector3(p.x,y-.052+row.w*float(k),p.y))
            if j>0:
                var n:=i*22+(j-1)*2
                for ix in [n,n+1,n+3,n,n+3,n+2]: strip.add_index(ix)
    _stream=MeshInstance3D.new()
    _stream.name="ArroyoLee"
    _stream.mesh=strip.commit()
    _stream.material_override=_lee
    _stream.extra_cull_margin=1.27
    _stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_stream)

func _local_grade() -> void:
    _grains.multimesh.visible_instance_count=COUNT[_tier] if not _quiet else 80
    _vent.multimesh.visible_instance_count=[4,8,11][_tier]
    _vent.visible=not _quiet
    _stream.visible=not _quiet
    _heat.shader=preload("res://scripts/cpr_atmosphere_heat.gdshader") if _tier>1 and not _low_power else preload("res://scripts/cpr_atmosphere_wisp.gdshader")
    _heat.set_shader_parameter(&"windfield",_air)

func _local_update(pos:Vector3,span:float) -> void:
    var time:=_clock*(.12 if _quiet else 1.)
    var flow:=Vector4(span,dust,storm,time)
    var tint:=Vector3(.992,.799,.583).lerp(Vector3(.813,.413,.274),dusk*.84+golden*.24)
    _sand.set_shader_parameter(&"flow",flow)
    _sand.set_shader_parameter(&"wind",wind_speed.x)
    _sand.set_shader_parameter(&"tint",tint)
    if _stream.visible:
        _lee.set_shader_parameter(&"flow",flow)
        _lee.set_shader_parameter(&"tint",tint)
    if _vent.visible:
        _plume.set_shader_parameter(&"flow",flow)
        _plume.set_shader_parameter(&"wind",wind_speed.x)
    # C07 is authoritative. No fabricated heat or ore when the tap is idle.
    var hot:=0.
    if is_instance_valid(_forge):
        hot=clampf(.74*float(_forge.get("_heat"))+.26*float(_forge.get("_tap")),0.,1.)
    for veil in _vapours:
        var eye:=pos-veil.position
        veil.visible=_tier>0 and not _quiet and hot>.11 and eye.z>.16 and eye.length_squared()<24.8 and ((veil.position.y<4.)==(pos.y<4.81))
        if veil.visible:
            _heat.set_shader_parameter(&"hot",hot*(1.-smoothstep(3.67,4.97,eye.length())))
            _heat.set_shader_parameter(&"clock_s",time)
    _kiln.visible=_tier>0 and hot>.01 and pos.distance_squared_to(_kiln.position)<25.
    if _kiln.visible:
        _kiln.light_energy=hot*.874*(1.-smoothstep(3.17,5.,pos.distance_to(_kiln.position)))
    for i in _worklights.size():
        var lamp:=_worklights[i]
        var distance:=pos.distance_to(lamp.position)
        lamp.visible=_tier>1 and distance<4.95
        if lamp.visible:
            var target:float=FIXTURES[i][2]
            lamp.light_energy=target*(1.-smoothstep(3.38,4.95,distance))*(1.+.217*dusk+.154*storm)
