extends Node3D
## Окно фёна · local storm clock, for the deferred ID8 level only.
## Neither the visual phase nor the effects level grants items or opens a
## gate. The station owns its 4.5 / 5.5 second windows, including on resume.
const SKY:=preload("res://scripts/stf_atmosphere_foehn.gdshader")
const FORKS:=preload("res://scripts/stf_atmosphere_fork.gd")
const RAVINE:=preload("res://scripts/stf_atmosphere_ravine.gd")
const KEY:="StormAtmosphere"
const PERIOD:=192.
const AIR:=[&"sky",&"fog_enabled",&"fog_density",&"fog_light_color",&"fog_sky_affect",
    &"fog_sun_scatter",&"ambient_light_color",&"ambient_light_energy",&"tonemap_exposure"]
const SUN:=[&"basis",&"light_energy",&"light_color",&"light_specular",&"shadow_bias",
    &"shadow_normal_bias",&"shadow_blur",&"shadow_opacity",&"directional_shadow_max_distance",
    &"directional_shadow_mode",&"directional_shadow_split_1",&"directional_shadow_fade_start"]
const AXIS:=Vector2(.93969,.34202)
const SOLAR:=Vector3(-.4064,.455,-.7923)
# Public, read-only views for the field guide and the sonic landscape.
var phase:=36.
var weather_name:="Облачно"
var wind:=.214
var wind_speed:=AXIS
var wetness:=.34
var storm:=0.
var rain:=0.
var shelter:=0.
var effect_level:=1
var flash:=0.
var horizon:=Color("adbecb")
var _time:=36.
var _stamp:=0.
var _last_air:=-99.
var _last_motion:=-99.
var _step:=0.
var _q:=1
var _tier:=-1
var _app:Node
var _cam:Camera3D
var _env:Environment
var _lamp:DirectionalLight3D
var _old_env:Dictionary={}
var _old_key:Dictionary={}
var _sky:Sky
var _mat:ShaderMaterial
var _data:Image
var _live:ImageTexture
var _fork:=FORKS.new()
var _plume:=RAVINE.new()
var _motion:Node

static func apply(app,q:int)->void:
    if not is_instance_valid(app.level) or not app.s or int(app.s.world)!=8:return
    if not app.world or not app.world.new_storm or not is_instance_valid(app.sun) or not app.env:return
    var meteo:Node=app.level.get_node_or_null(KEY)
    if not meteo:
        meteo=new()
        meteo.name=KEY
        if not meteo._mount(app):
            meteo.free()
            return
        app.level.add_child(meteo)
    meteo.set_quality(q)

static func _field(what:String,w:int,h:int)->ImageTexture:
    var path:="res://scripts/stf_atmosphere_"+what+".bin"
    var d:=Image.new()
    if not FileAccess.file_exists(path) or d.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
    if d.get_width()!=w or d.get_height()!=h:return null
    d.generate_mipmaps()
    return ImageTexture.create_from_image(d)

func _mount(app:Node)->bool:
    var summits:=_field("summits",2560,448)
    var shear:=_field("shear",384,384)
    if summits==null or shear==null:
        push_error("Storm Frontier: cloud fields missing or damaged")
        return false
    _app=app
    _cam=app.cam
    _env=app.env
    _lamp=app.sun
    _stamp=float(app.clock)
    for k in AIR:_old_env[k]=_env.get(k)
    for k in SUN:_old_key[k]=_lamp.get(k)
    _mat=ShaderMaterial.new()
    _mat.resource_name="Окно фёна / своды и наковальни"
    _mat.shader=SKY
    # Texels change, resource binding does not. This avoids forcing a
    # new sky radiance cube and probe on every animation frame.
    _data=Image.create(5,1,false,Image.FORMAT_RGBAF)
    _live=ImageTexture.create_from_image(_data)
    _mat.set_shader_parameter(&"summits",summits)
    _mat.set_shader_parameter(&"shear",shear)
    _mat.set_shader_parameter(&"isobars",_live)
    _sky=Sky.new()
    _sky.radiance_size=Sky.RADIANCE_SIZE_32
    _sky.process_mode=Sky.PROCESS_MODE_QUALITY
    _sky.sky_material=_mat
    _env.sky=_sky
    effect_level=int(app.world.storm_environment.effects_level(app))
    _plume.mount(self,shear)
    _fork.mount(self,app.level)
    return true

func _exit_tree()->void:
    if not is_instance_valid(_env) or _env.sky!=_sky:return
    for p in _old_env:_env.set(p,_old_env[p])
    if is_instance_valid(_lamp):
        for p in _old_key:_lamp.set(p,_old_key[p])

func _current()->bool:
    return is_instance_valid(_app) and is_instance_valid(_lamp) and is_instance_valid(_cam) and \
        is_instance_valid(_env) and _env.sky==_sky and _app.s and int(_app.s.world)==8 and \
        is_instance_valid(_app.level) and get_parent()==_app.level and _app.world!=null

func set_quality(q:int)->void:
    if not _current():return
    _q=clampi(q,0,2)
    _env.fog_enabled=true
    _env.fog_sky_affect=0.
    _env.fog_sun_scatter=0.
    _env.tonemap_exposure=.985
    _lamp.basis=Basis.looking_at(-SOLAR.normalized(),Vector3.UP)
    _lamp.light_specular=.584
    # Never re-enable shadows after the web governor has disabled them.
    _lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if _q==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
    _lamp.directional_shadow_max_distance=34. if _q==2 else 21.
    _lamp.directional_shadow_split_1=.306
    _lamp.directional_shadow_fade_start=.791
    _lamp.shadow_bias=.06
    _lamp.shadow_normal_bias=1.054
    _lamp.shadow_blur=1.98
    _paint(false,true)

func set_effect_level(value:int)->void:
    if not _current():return
    var level:=clampi(value,0,1 if _app._held_quiet else 2)
    if level==effect_level:return
    effect_level=level
    _paint(false,false)

func forecast(channel:int=0)->Dictionary:
    var valid:=_current() and channel in [0,1]
    return {"channel":channel,"ready":valid,"eta":4.5 if channel==0 else 5.5,"wind":wind,
        "wetness":wetness,"rain":rain,"storm":storm,"phase":weather_name}

func suggest(channel:int,remaining:float)->void:
    if not _current() or channel not in [0,1] or not is_finite(remaining):return
    _fork.suggest(channel,remaining)
    _paint(false,false)

func capture(channel:int)->void:
    if not _current() or channel not in [0,1]:return
    _fork.capture(channel)
    _paint(true,false)

func seek(seconds:float)->void:
    # Deterministic preview for the normal game camera; never advances the
    # shop, saves, progress, avatar, actual station or automatic thunder.
    if not _current() or not is_finite(seconds):return
    _time=clampf(seconds,-65536.,65536.)
    _stamp=float(_app.clock)
    _step=0.
    _paint(false,true)

static func _wave(t:float,a:float,b:float,c:float,d:float)->float:
    return smoothstep(a,b,t)-smoothstep(c,d,t)
static func _integral(t:float,a:float,b:float)->float:
    if t<=a:return 0.
    if t>=b:return t-(a+b)*.5
    var r:=(t-a)/(b-a)
    return (b-a)*r*r*r*(1.-r*.5)

func _front()->Vector3:
    var t:=fposmod(_time,PERIOD)
    phase=t
    var sweeping:=_wave(t,44.,65.,128.,149.)
    var gust:=_wave(t,60.,68.,71.,82.)
    var squall:=_wave(t,109.,115.,119.,126.)
    var shower:=_wave(t,70.,82.,125.,137.)
    var onset:=_wave(t,73.,95.,131.,152.)
    var climb:=_wave(t,88.,103.,125.,142.)
    var light:=_wave(t,13.,32.,38.,62.)+.97*_wave(t,130.,148.,152.,175.)
    var arm:=_wave(t,20.,34.,40.,55.)
    wind=.235+.374*sweeping+.218*gust+.301*squall+.042*sin(t*TAU/24.)
    wind_speed=AXIS*(.70+5.8*wind)
    storm=.112+.176*arm+.438*onset+.337*climb+.113*squall
    rain=.256*shower+.236*climb+.508*squall
    wetness=.31+.03*arm+.234*_wave(t,72.,90.,133.,178.)+.261*_wave(t,86.,108.,136.,157.)+.195*_wave(t,109.,115.,127.,145.)
    if t>=161.:weather_name="После грозы"
    elif t>=136.:weather_name="Солнечный просвет"
    elif t>=125.:weather_name="Уходящий фронт"
    elif t>=112.:weather_name="Ливень"
    elif t>=98.:weather_name="Гроза"
    elif t>=86.:weather_name="Фронт близко"
    elif t>=74.:weather_name="Лёгкий дождь"
    elif t>=52.:weather_name="Сильный ветер"
    elif t>=18.:weather_name="Свет в облаках"
    else:weather_name="Облачно"
    # Travel is the closed-form integral of wind; no jitter across a phase
    # boundary. The near drops and far shelf do not share a slide speed.
    var turns:=floorf(_time/PERIOD)
    var crossing:=_integral(t,44.,65.)-_integral(t,128.,149.)+84.*turns
    var lateral:=_integral(t,60.,68.)-_integral(t,71.,82.)+12.5*turns
    var squalling:=_integral(t,109.,115.)-_integral(t,119.,126.)+10.5*turns
    var air:=_time*.235+.374*crossing+.218*lateral+.301*squalling+.042*(24./TAU)*(1.-cos(t*TAU/24.))
    return Vector3(light,.70*_time+5.8*air,arm)

static func _roof(eye:Vector3,centre:Vector2,half:Vector2,ceiling:float)->float:
    var gap:=(Vector2(eye.x,eye.z)-centre).abs()-half
    return 1.-smoothstep(-.26,.224,maxf(maxf(gap.x,gap.y),eye.y-ceiling))

func _shelter(p:Vector3)->Vector3:
    var dispatch:=_roof(p,Vector2(9.435,-6.505),Vector2(2.005,2.525),3.12)
    var hall:=_roof(p,Vector2(0.,-20.04),Vector2(5.47,4.86),5.)
    var porch:=_roof(p,Vector2(0.,11.55),Vector2(1.81,1.31),3.73)
    var relay:=_roof(p,Vector2(-8.90,-5.45),Vector2(2.96,2.15),2.63)
    relay*=1.-smoothstep(4.32,4.69,absf(p.x+8.90)+absf(p.z+5.45))
    var spur:=Vector2(p.x+17.32,p.z+16.9)
    var outlook:=_roof(p,Vector2(-17.36,-16.91),Vector2(2.04,2.10),4.31)
    var chamfer:=maxf(maxf(-spur.x-spur.y-2.90,spur.y-spur.x-2.924),
        maxf(spur.x-.826*spur.y-2.504,spur.y+.455*spur.x-2.521))
    outlook*=1.-smoothstep(-.20,.20,chamfer)
    var interior:=maxf(maxf(dispatch,relay),outlook)
    # The cave turns twice before the outlet. Follow the axis rather than
    # blacking out rain on the exposed south ledge or over the approach.
    var bend:=smoothstep(18.5,20.8,-p.z)-smoothstep(22.9,25.1,-p.z)
    var centre:=15.82+.82*bend-.72*smoothstep(23.1,25.2,-p.z)
    var cavern:=_roof(p,Vector2(centre,-21.28),Vector2(1.70+.87*bend,4.98),4.15)
    shelter=maxf(maxf(interior,hall),maxf(cavern,porch))
    return Vector3(interior,hall,cavern)

func _paint(live:bool,force:bool)->void:
    var tier:=_q if _lamp.shadow_enabled else 0
    if tier!=_tier:
        _tier=tier
        _mat.set_shader_parameter(&"tier",tier)
    if not is_instance_valid(_motion):
        _motion=_app.level.get_node_or_null("StormMotion")
    var sky:=_front()
    var eye:=_cam.global_position
    var covers:=_shelter(eye)
    _fork.update(_time,PERIOD,eye,tier,effect_level,_motion,live,shelter)
    flash=_fork.active_light
    var mobile:=.31 if _app._held_quiet else 1.
    var run:=sky.y*mobile
    var weather_weight:=storm
    var amber:=.145+.855*sky.x
    horizon=Color("acc6d9").lerp(Color("f4d0a6"),.37*sky.x)
    horizon=horizon.lerp(Color("8393af"),weather_weight)
    var slide:=sin((_time-36.)*TAU/178.)*.0241*mobile
    _data.set_pixel(0,0,Color(weather_weight,rain,amber,wind))
    _data.set_pixel(1,0,horizon)
    _data.set_pixel(2,0,_fork.echo)
    _data.set_pixel(3,0,_fork.focus)
    _data.set_pixel(4,0,Color(run*.00094,run*.00032,slide,0.))
    _live.update(_data)
    # The key follows the same narrow warm aperture in the angular field.
    # No postprocessed full-screen flashes. Cooler glints appear on the
    # receiver and wet facets, and a subtle fill reaches the nearest stones.
    var shade:=smoothstep(.27,1.,storm)
    var bare:=Color("ecdece").lerp(Color("ffdab0"),sky.x)
    _lamp.light_color=bare.lerp(Color("bfd6ef"),shade).lerp(Color("9ad4ff"),flash*.168)
    _lamp.light_energy=(.795+.117*sky.x-.261*shade+.071*flash)*(1.-.28*covers.x-.40*covers.y-.58*covers.z)
    _lamp.shadow_opacity=.706-.287*shade
    var fill:=Color("a7bcd5").lerp(Color("93aecf"),shade)
    fill=fill.lerp(Color("ffd097"),covers.x*.43).lerp(Color("8db4d8"),covers.y*.58)
    fill=fill.lerp(Color("72b5c8"),covers.z*.65)
    _env.ambient_light_color=fill.lerp(Color("b6dcfe"),flash*.125)
    _env.ambient_light_energy=.636+.023*shade+.044*flash+.019*covers.x-.079*covers.z
    _env.fog_light_color=horizon.lerp(Color("7689a4"),.206)
    _env.fog_density=(.0046+.002*storm+.0029*rain)*(1.-.40*shelter)
    _plume.show(_time*mobile,run,wind,storm,rain,shelter,flash,tier,effect_level,eye)
    if force or absf(_time-_last_air)>=.165:
        _app.world.storm_environment.show_weather(_app,wind,wetness)
        _last_air=_time
    if is_instance_valid(_motion) and (force or absf(_time-_last_motion)>=.18):
        if _motion.has_method("weather"):_motion.call("weather",wind,rain)
        _last_motion=_time

func _process(_delta:float)->void:
    if not _current():return
    var now:=float(_app.clock)
    var advance:=clampf(now-_stamp,0.,.45)
    _stamp=now
    if advance<=0.:return
    _step+=advance
    var moving:=_fork.receiver>=0 or flash>.002 or rain>.018 and effect_level>0
    var minimum:=.031 if _tier==0 or _app._held_quiet else (.014 if moving else .032)
    if _step<minimum:return
    _time+=_step
    _step=0.
    _paint(true,false)
