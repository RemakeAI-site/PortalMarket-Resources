extends Node3D
## Долина цветочных облаков, ID 9. A visual clock sampled from the regular
## active-scene clock: never set shop time, gates, crop stages, cash or save.
const FIELD:=preload("res://scripts/amg_atmosphere_field.gd")
const SKY:=preload("res://scripts/amg_atmosphere_sky.gdshader")
const KEY:=&"AmberAtmosphere"
const PERIOD:=192.
const AIR:=[&"sky",&"fog_enabled",&"fog_density",&"fog_light_color",&"fog_sky_affect",
    &"fog_sun_scatter",&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure"]
const LAMP:=[&"basis",&"light_energy",&"light_color",&"light_specular",&"shadow_bias",
    &"shadow_normal_bias",&"shadow_blur",&"shadow_opacity",&"directional_shadow_max_distance",
    &"directional_shadow_mode",&"directional_shadow_split_1",&"directional_shadow_fade_start"]
# Local bounce. No shadowed omnies; spatial falloff anchored to the actual
# seed dome, royal transept, vault skylight and low crossing, not the camera.
const SCONCES:=[
    ["ReadingRoom",Vector3(-15.27,3.54,-1.38),"ffcf87",6.23,.186],
    ["GlassButterfly",Vector3(14.03,3.11,-3.56),"ffdc98",4.81,.171],
    ["RootLantern",Vector3(-3.49,-1.24,-19.71),"ffb365",4.235,1.116],
    ["RainWell",Vector3(-.69,-1.12,-19.12),"75e4d7",4.886,1.242],
    ["SapGlow",Vector3(-13.13,3.84,-19.84),"ffb748",5.68,.612],
    ["NightOrchid",Vector3(15.75,2.52,-23.48),"70dfed",5.2,.302]]
var phase:="Золотистое утро"
var wind:=.187
var wetness:=.15
var light:=.74
var dusk:=0.
var rain:=0.
var shelter:=0.
var _local:=0.
var _stamp:=0.
var _grade:=2
var _tier:=-1
var _quiet:=false
var _lit:=0
var _age:=0.
var _signal:=-10.
var _app:Node
var _cam:Camera3D
var _env:Environment
var _sun:DirectionalLight3D
var _was:Dictionary={}
var _key:Dictionary={}
var _sky:Sky
var _mat:ShaderMaterial
var _values:Image
var _state:ImageTexture
var _lamps:Array[OmniLight3D]=[]
var _effects:RefCounted

static func apply(app,q:int)->void:
    if not is_instance_valid(app) or not is_instance_valid(app.level) or not app.s or int(app.s.world)!=9:return
    if not app.world or not app.world.new_amber or not app.env or not is_instance_valid(app.sun):return
    var meteo:Node=app.level.get_node_or_null(NodePath(KEY))
    if not meteo:
        meteo=new()
        meteo.name=KEY
        if not meteo._bind(app):
            meteo.free()
            return
        app.level.add_child(meteo)
    meteo.set_grade(q)

static func _plate(stem:String,w:int,h:int)->ImageTexture:
    var path:="res://scripts/amg_atmosphere_"+stem+".bin"
    var d:=Image.new()
    if not FileAccess.file_exists(path) or d.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
    if d.get_width()!=w or d.get_height()!=h:return null
    d.generate_mipmaps()
    return ImageTexture.create_from_image(d)

func _bind(app:Node)->bool:
    var t:=Time.get_ticks_usec()
    var frieze:=_plate("arak",2048,288)
    var banks:=_plate("coronets",2048,384)
    var voile:=_plate("velvet",256,256)
    if not frieze or not banks or not voile:
        push_error("Amber Garden: missing / corrupt sky masks")
        return false
    _app=app;_cam=app.cam;_env=app.env;_sun=app.sun
    _stamp=float(app.clock)
    for k in AIR:_was[k]=_env.get(k)
    for k in LAMP:_key[k]=_sun.get(k)
    # A stable texture binding avoids rebuilding the radiance cube whenever
    # a phase or a camera coordinate changes. 96 bytes/update for this sky.
    _values=Image.create(6,1,false,Image.FORMAT_RGBAF)
    _state=ImageTexture.create_from_image(_values)
    _mat=ShaderMaterial.new()
    _mat.shader=SKY
    _mat.resource_name="Цветочные облака · фриз двух рощ"
    _mat.set_shader_parameter(&"wilds",frieze)
    _mat.set_shader_parameter(&"banks",banks)
    _mat.set_shader_parameter(&"veil",voile)
    _mat.set_shader_parameter(&"table",_state)
    _sky=Sky.new()
    _sky.radiance_size=Sky.RADIANCE_SIZE_32
    _sky.process_mode=Sky.PROCESS_MODE_QUALITY
    _sky.sky_material=_mat
    _env.sky=_sky
    for row:Array in SCONCES:
        var lamp:=OmniLight3D.new()
        lamp.name=row[0]
        lamp.position=row[1]
        lamp.light_color=Color(row[2])
        lamp.omni_range=row[3]
        lamp.omni_attenuation=1.48
        lamp.light_specular=.241
        lamp.shadow_enabled=false
        lamp.visible=false
        _lamps.append(lamp)
        add_child(lamp)
    _effects=FIELD.new()
    _effects.mount(self,app.level,voile)
    set_meta(&"build_us",Time.get_ticks_usec()-t)
    return true

func _exit_tree()->void:
    if not is_instance_valid(_env) or _env.sky!=_sky:return
    for k in _was:_env.set(k,_was[k])
    if is_instance_valid(_sun):
        for k in _key:_sun.set(k,_key[k])

func _current()->bool:
    return is_instance_valid(_app) and is_instance_valid(_cam) and is_instance_valid(_sun) \
        and is_instance_valid(_env) and _env.sky==_sky and _app.s and int(_app.s.world)==9 \
        and is_instance_valid(_app.level) and get_parent()==_app.level and _app.world!=null

func set_grade(q:int)->void:
    if not _current():return
    _grade=clampi(q,0,2)
    _env.fog_enabled=true
    _env.fog_sky_affect=.0
    _env.fog_sun_scatter=.0
    _env.tonemap_exposure=.985
    # The global web governor can disable shadows; do not override it.
    _sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if _grade==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
    _sun.directional_shadow_max_distance=30. if _grade==2 else 19.
    _sun.directional_shadow_split_1=.289
    _sun.directional_shadow_fade_start=.727
    _sun.shadow_blur=2.28
    _sun.shadow_bias=.046
    _sun.shadow_normal_bias=.904
    _sun.light_specular=.51
    _render(true)

func seek(seconds:float)->void:
    if not _current() or not is_finite(seconds):return
    _local=clampf(seconds,-65536.,65536.)
    _stamp=float(_app.clock)
    _age=.0
    _render(true)

func snapshot()->Dictionary:
    return {"phase":phase,"elapsed":fposmod(_local,PERIOD),"wind":wind,"wetness":wetness,
        "rain":rain,"light":light,"dusk":dusk,"shelter":shelter,"lights":_lit,
        "energy":_sun.light_energy,"ambient":_env.ambient_light_energy,"fog":_env.fog_density,
        "grade":_tier,"quiet":_quiet}

static func _pass(t:float,a:float,b:float,c:float,d:float)->float:
    return smoothstep(a,b,t)-smoothstep(c,d,t)
static func _integral(t:float,a:float,b:float)->float:
    if t<=a:return .0
    if t>=b:return t-(a+b)*.5
    var n:=(t-a)/(b-a)
    return n*n*n*(1.-n*.5)*(b-a)
static func _distance(t:float,a:float,b:float,c:float,d:float)->float:
    var r:=fposmod(t,PERIOD)
    return _integral(r,a,b)-_integral(r,c,d)+floorf(t/PERIOD)*.5*(c+d-a-b)
static func _sheltered(p:Vector3)->Vector2:
    var west:=maxf(maxf(absf(p.x+15.65)-5.46,absf(p.z+.84)-4.62),p.y-6.46)
    var east:=maxf(maxf(absf(p.x-14.30)-3.35,p.z+1.08),maxf(-6.94+maxf(.0,p.x-12.625)*.5015-p.z,p.y-4.34))
    var vault:=maxf(maxf(absf(p.x+3.89)-1.51,absf(p.z+19.58)-2.11),p.y+.51)
    var under:=maxf(maxf(absf(p.x-1.6)-1.21,absf(p.z+19.4)-3.71),p.y-.71)
    return Vector2(1.-smoothstep(-.43,.34,minf(west,east)),1.-smoothstep(-.48,.5,minf(vault,under)))

func _bounce(eye:Vector3)->void:
    _lit=0
    for i in _lamps.size():
        var lamp:=_lamps[i]
        var d:=eye.distance_to(lamp.position)
        var radius:float=SCONCES[i][3]
        var k:=1.-smoothstep(radius*.94,radius*1.72,d)
        if _tier==0:
            # One soft key under cover. Keep only the nearest side in the
            # short transition between the two low cave pools.
            if i>=4:k=0.
            elif i==2:k*=1.-smoothstep(-2.87,-2.14,eye.x)
            elif i==3:k*=smoothstep(-2.14,-1.41,eye.x)
        if i==5:k*=dusk
        if i>=2 and i<=3:k*=1.-smoothstep(.42,1.98,eye.y)
        if i==4:k*=smoothstep(-.66,.47,eye.y)
        if k>.004 and _lit<(1 if _tier==0 else 2):
            lamp.visible=true
            lamp.light_energy=float(SCONCES[i][4])*k*(1.+dusk*.264)
            _lit+=1
        else:lamp.visible=false

func _render(force:bool)->void:
    _quiet=_app._held_quiet
    var tier:=_grade if _sun.shadow_enabled else 0
    if _tier!=tier:
        _tier=tier
        _mat.set_shader_parameter(&"tier",tier)
    var t:=fposmod(_local,PERIOD)
    var morning:=1.-_pass(t,2.,35.,180.,192.)
    var noon:=_pass(t,8.,37.,109.,145.)
    var mist:=_pass(t,72.,96.,103.,123.)
    var breeze:=_pass(t,98.,118.,123.,137.)
    var gold:=_pass(t,118.,144.,148.,164.)
    var afterglow:=_pass(t,168.,181.,184.,192.)
    dusk=_pass(t,145.,165.,171.,191.)
    rain=_pass(t,46.,56.,66.,76.)
    var overcast:=_pass(t,36.,54.,67.,83.)
    var wet:=_pass(t,46.,60.,70.,112.)
    var gust:=_pass(t,34.,50.,55.,74.)
    wind=.168+.08*noon+.347*gust+.124*mist+.536*breeze+.048*sin(t*TAU/24.)
    wetness=.065+.135*morning+.873*wet
    light=.743+.237*noon-.356*overcast-.541*dusk-.131*gold-.073*mist
    var run:=.168*_local+.08*_distance(_local,8.,37.,109.,145.)+.347*_distance(_local,34.,50.,55.,74.)
    run+=.124*_distance(_local,72.,96.,103.,123.)+.536*_distance(_local,98.,118.,123.,137.)
    run+=.048*(24./TAU)*(1.-cos(t*TAU/24.))
    if t<19. or t>=183.:phase="Золотистое утро"
    elif t<48.:phase="Солнечный день"
    elif t<74.:phase="Тёплый дождь"
    elif t<87.:phase="Солнечный просвет"
    elif t<110.:phase="Цветочная дымка"
    elif t<132.:phase="Ветровой перенос"
    elif t<155.:phase="Медовый закат"
    elif t<178.:phase="Ночное цветение"
    else:phase="Предрассветная роса"
    var eye:=_cam.global_position
    var covers:=_sheltered(eye)
    shelter=maxf(covers.x,covers.y)
    var width:=.58-1.211*_pass(t,3.,144.,153.,190.)
    var altitude:=.607+.321*noon-.228*gold-.196*afterglow
    var sun:=Vector3(width,altitude,-.621).normalized()
    _sun.basis=Basis.looking_at(-sun,Vector3.UP)
    var honey:=.48*morning+.28*mist+.83*gold+.29*afterglow
    var sunlight:=Color("fff0d6").lerp(Color("ffc989"),.476*morning)
    sunlight=sunlight.lerp(Color("dbedf5"),overcast).lerp(Color("ffb365"),gold)
    _sun.light_color=sunlight.lerp(Color("98c5ef"),dusk)
    _sun.light_energy=(.835+.042*noon-.316*overcast-.082*mist-.103*gold-.482*dusk)*(1.-.232*covers.x-.704*covers.y)
    _sun.shadow_opacity=.692-.218*overcast-.178*dusk
    var fill:=Color("d6e5e3").lerp(Color("accce1"),noon*.64)
    fill=fill.lerp(Color("b2c7d7"),overcast).lerp(Color("bdc9dc"),gold)
    fill=fill.lerp(Color("849fcd"),dusk).lerp(Color("fce5cd"),covers.x*.27)
    _env.ambient_light_color=fill.lerp(Color("87bfc0"),covers.y*.58)
    _env.ambient_light_energy=.574+.028*overcast-.024*gold-.051*dusk+(.118*dusk-.058)*covers.y+.021*covers.x
    var horizon:=Color("fce3bd").lerp(Color("ceebec"),noon)
    horizon=horizon.lerp(Color("c3d4d5"),overcast).lerp(Color("f8ceb9"),mist)
    horizon=horizon.lerp(Color("ffb970"),gold).lerp(Color("756897"),dusk)
    var deep:=Color("2879a5").lerp(Color("1d6b9f"),noon)
    deep=deep.lerp(Color("476c86"),overcast).lerp(Color("4a5a89"),gold).lerp(Color("17254f"),dusk)
    var air:=.53*morning+.56*rain+.94*mist+.18*dusk+.17*gold
    _env.fog_light_color=horizon.lerp(Color("749f98"),.42).lerp(Color("4c637e"),dusk*.55)
    _env.fog_density=(.00546+.0063*air+.00124*overcast)*(1.-.47*shelter)
    _values.set_pixel(0,0,Color(sun.x,sun.y,sun.z,light))
    horizon.a=air
    deep.a=overcast
    _values.set_pixel(1,0,horizon)
    _values.set_pixel(2,0,deep)
    _values.set_pixel(3,0,Color(dusk,honey,mist,wind))
    _values.set_pixel(4,0,Color(eye.x,eye.y-1.65,eye.z+8.,0.))
    var motion:=.207 if _quiet else 1.
    _values.set_pixel(5,0,Color(run*.00271*motion,run*.000852*motion,0.,0.))
    _state.update(_values)
    _bounce(eye)
    _effects.show(_local*motion,run*motion,sun,wind,dusk,rain,morning,mist,breeze,_tier,_quiet)
    if force or absf(_local-_signal)>.169:
        _app.world.amber_environment.show_weather(_app,wind*motion,wetness)
        _app.world.amber_environment.show_light(_app,light,dusk)
        _signal=_local

func _process(_delta:float)->void:
    if not _current():return
    var now:=float(_app.clock)
    var dt:=clampf(now-_stamp,.0,.45)
    _stamp=now
    if dt<=.0:return
    _age+=dt
    if _age<(.032 if _tier==0 or _quiet else .015):return
    _local+=_age
    _age=0.
    _render(false)
