extends Node3D
## Sunken Harbor / The Pilot's Watch. A local maritime day, not a second
## tide clock. The existing 11/18s contract retains exclusive authority.
const KEY := "SunkenAtmosphere"
const SKY_PROGRAM := preload("res://scripts/sun_atmosphere_sounding.gdshader")
const RAIN_PROGRAM := preload("res://scripts/sun_atmosphere_rain.gdshader")
const BANK := "res://scripts/sun_atmosphere_passage.bin"
const GAUZE := "res://scripts/sun_atmosphere_gauze.bin"
const PERIOD := 288.
const EAST := Vector2(.95534,.29552)
const STREAKS := [160,384,672]
const AIR_FIELDS := [&"sky",&"ambient_light_color",&"ambient_light_energy",&"fog_enabled",
    &"fog_light_color",&"fog_density",&"fog_sky_affect",&"fog_sun_scatter",&"tonemap_exposure"]
const LIGHT_FIELDS := [&"basis",&"light_color",&"light_energy",&"light_specular",&"shadow_opacity",
    &"shadow_normal_bias",&"shadow_bias",&"shadow_blur",&"directional_shadow_mode",
    &"directional_shadow_max_distance",&"directional_shadow_split_1",&"directional_shadow_fade_start"]
# Actual fixture positions from the wave-one hold, slip, sailmakers, chart
# room, meridian loggia, tower and the pearl requested for the grotto.
# A tiny pool is shared. Only the player's immediate source(s) need point light.
const LIGHTS := [
    [Vector3(17.50,2.57,-4.61),"ffb45f",.77,3.18],
    [Vector3(18.78,2.13,-5.79),"ffcc84",.41,2.49],
    [Vector3(-9.69,2.42,-6.68),"ffbc68",.76,3.95],
    [Vector3(-5.84,2.42,-6.68),"ffce7a",.61,3.73],
    [Vector3(5.59,2.49,-5.75),"ffab64",.64,3.75],
    [Vector3(9.49,2.49,-5.75),"ffd08b",.69,3.98],
    [Vector3(-2.19,2.66,-25.84),"ffc179",.58,3.15],
    [Vector3(2.19,2.66,-25.84),"ffc179",.58,3.15],
    [Vector3(-15.63,-.24,-18.30),"62ffed",.49,2.03],
    [Vector3(-11.49,2.79,4.23),"ffbb74",.49,3.69],
    [Vector3(10.35,1.86,3.23),"ffbe77",.47,3.01],
    [Vector3(-17.75,1.83,.09),"ffce84",.34,2.25],
    [Vector3(15.04,1.84,.46),"ffc881",.42,2.79]
]

# Read-only public observables for fishing odds, rigging and audio.
var phase := 0.
var weather_name := "Морское утро"
var tide_name := "Отлив"
var tide_remaining := 11
var tide_rising := false
var wind := .21
var wind_speed := EAST
var storm := 0.
var rain := 0.
var night := 0.
var mist := 0.
var shelter := 0.
var submerged := 0.
var horizon := Color("fbe4bc")
var sky_top := Color("216bac")
var key_direction := Vector3.UP
var _app: Node
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _ocean: Node
var _sky: Sky
var _cloud: ShaderMaterial
var _chart: Image
var _packet: ImageTexture
var _rain: MultiMeshInstance3D
var _storm_material: ShaderMaterial
var _pool: Array[OmniLight3D]=[]
var _lamps: Array[int]=[-1,-1]
var _dials: Array[Dictionary]=[]
var _old_air: Dictionary={}
var _old_light: Dictionary={}
var _old_stamp := 0.
var _elapsed := 0.
var _step := 0.
var _grade := 0
var _ticket := -1
var _quiet := false
var _tier := -1

static func apply(app,q:int) -> void:
    if not is_instance_valid(app.level) or not is_instance_valid(app.sun) or not app.env: return
    if not app.s or int(app.s.world)!=7 or not app.world or not app.world.new_sunken:return
    var n:Node=app.level.get_node_or_null(KEY)
    if not n:
        n=new()
        n.name=KEY
        if not n._mount(app):
            n.free()
            return
        app.level.add_child(n)
    n.set_quality(q)

static func _field(path:String,w:int,h:int) -> ImageTexture:
    var data:=Image.new()
    if not FileAccess.file_exists(path) or data.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
        return null
    if data.get_width()!=w or data.get_height()!=h:return null
    data.generate_mipmaps()
    return ImageTexture.create_from_image(data)

func _mount(app) -> bool:
    var bank:=_field(BANK,1792,224)
    var thin:=_field(GAUZE,256,256)
    if not bank or not thin:
        push_error("Sunken Harbor: missing sky fields")
        return false
    _app=app
    _sun=app.sun
    _cam=app.cam
    _env=app.env
    _ocean=app.world.sunken_ocean
    _quiet=app._held_quiet
    _old_stamp=float(app.clock)
    for k in LIGHT_FIELDS: _old_light[k]=_sun.get(k)
    for k in AIR_FIELDS: _old_air[k]=_env.get(k)
    if is_instance_valid(app.recon_activity):
        for id:String in ["beacon","ivolga"]:
            var site:Dictionary=app.recon_activity.sites.get(id,{})
            if not site.is_empty():
                _dials.append(site)
                site.label.position.y+=.074
    _chart=Image.create(6,1,false,Image.FORMAT_RGBAF)
    _packet=ImageTexture.create_from_image(_chart)
    _cloud=ShaderMaterial.new()
    _cloud.shader=SKY_PROGRAM
    _cloud.resource_name="The Pilot's Watch / virga over the capes"
    _cloud.set_shader_parameter(&"passage",bank)
    _cloud.set_shader_parameter(&"gauze",thin)
    _cloud.set_shader_parameter(&"weather",_packet)
    _sky=Sky.new()
    _sky.radiance_size=Sky.RADIANCE_SIZE_32
    _sky.process_mode=Sky.PROCESS_MODE_QUALITY
    _sky.sky_material=_cloud
    _env.sky=_sky
    _dress_rain()
    for i in 2:
        var lamp:=OmniLight3D.new()
        lamp.name="LanternPool%d"%i
        lamp.shadow_enabled=false
        lamp.light_specular=.218
        lamp.omni_attenuation=1.27
        lamp.hide()
        add_child(lamp)
        _pool.append(lamp)
    return true

func _exit_tree() -> void:
    # On immediate return to the store, restore every field this rig owns,
    # including shadow split and fog knobs that older worlds never touch.
    if not is_instance_valid(_env) or _env.sky!=_sky: return
    for k in _old_air: _env.set(k,_old_air[k])
    if is_instance_valid(_sun):
        for k in _old_light: _sun.set(k,_old_light[k])
    for site in _dials:
        if is_instance_valid(site.label):
            site.label.position.y-=.074
            site.label.text=site.base_text

func _dress_rain() -> void:
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=QuadMesh.new()
    mm.instance_count=STREAKS[2]
    var rng:=RandomNumberGenerator.new()
    rng.seed=70824
    for i in mm.instance_count:
        mm.set_instance_transform(i,Transform3D.IDENTITY)
        mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    mm.custom_aabb=AABB(Vector3(-36,-5,-45),Vector3(72,29,74))
    _storm_material=ShaderMaterial.new()
    _storm_material.shader=RAIN_PROGRAM
    _storm_material.render_priority=3
    _storm_material.set_shader_parameter(&"tint",Color("d4efff"))
    _rain=MultiMeshInstance3D.new()
    _rain.name="PassingShower"
    _rain.multimesh=mm
    _rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _rain.material_override=_storm_material
    _rain.hide()
    add_child(_rain)

func set_quality(q:int) -> void:
    _grade=clampi(q,0,2)
    _env.sky=_sky
    _env.fog_enabled=true
    _env.fog_sky_affect=0.
    _env.fog_sun_scatter=0.
    _env.tonemap_exposure=1.
    _sun.light_specular=.349
    _sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if _grade>1 else DirectionalLight3D.SHADOW_ORTHOGONAL
    _sun.directional_shadow_max_distance=34. if _grade>1 else 22.
    _sun.directional_shadow_split_1=.291
    _sun.directional_shadow_fade_start=.788
    _sun.shadow_normal_bias=1.04
    _sun.shadow_bias=.051
    _sun.shadow_blur=1.86
    seek(_elapsed)

static func _window(t:float,a:float,b:float,c:float,d:float)->float:
    return smoothstep(a,b,t)-smoothstep(c,d,t)

static func _under(eye:Vector3,centre:Vector2,size:Vector2,roof:float)->float:
    var edge:Vector2=(Vector2(eye.x,eye.z)-centre).abs()-size
    return 1.-smoothstep(-.37,.36,maxf(maxf(edge.x,edge.y),eye.y-roof))

static func _orbit(y:float,angle:float)->Vector3:
    var scale:=sqrt(maxf(.01,1.-y*y))
    return Vector3(sin(angle)*scale,y,-cos(angle)*scale)

# Integral of a smoothstep keeps the clouds advecting continuously through
# the wind-front. At the seam they do not jump backwards a day's travel.
static func _advance(t:float,a:float,b:float) -> float:
    if t<=a:return 0.
    if t>=b:return t-(a+b)*.5
    var z:=(t-a)/(b-a)
    return z*z*z*(1.-z*.5)*(b-a)

func _gauge() -> void:
    var p:=fposmod(float(_ocean.clock),18.)
    var legal:=p<11.
    tide_remaining=ceili((11. if legal else 18.)-p)
    tide_rising=p>=9.1 and p<13.2
    tide_name="Отлив" if legal else "Прилив"
    # Stations live on the poles, not in a second HUD. The existing scanner
    # ring and its caption carry the code, with a clear warning before 11s.
    var ticket:=floori(p)
    if ticket==_ticket:return
    _ticket=ticket
    var signal_color:=Color("76f0e5") if legal else Color("f39754")
    var subtitle:="%s · %d с"%[tide_name,tide_remaining]
    if ticket in [9,10]:
        signal_color=Color("ffca5e")
        subtitle="До прилива %d с"%tide_remaining
    elif ticket in [16,17]:
        signal_color=Color("afdcff")
        subtitle="До отлива %d с"%tide_remaining
    for site in _dials:
        if not is_instance_valid(site.label):continue
        site.label.text=site.base_text+"\n"+subtitle
        site.label.modulate=Color("fff4df").lerp(signal_color,.31)
        site.mat.emission=signal_color
        site.mat.albedo_color=signal_color.darkened(.47)

func _practicals(p:Vector3,opacity:float) -> void:
    var first:=-1
    var second:=-1
    var nearest:=49.
    var next:=49.
    if _tier>0:
        for i in LIGHTS.size():
            var d:=p.distance_squared_to(LIGHTS[i][0])
            if d<nearest:
                second=first
                next=nearest
                first=i
                nearest=d
            elif d<next:
                second=i
                next=d
    for i in 2:
        var slot:=first if i==0 else second
        var lamp:=_pool[i]
        if slot<0 or i>=_tier:
            lamp.hide()
            continue
        var record:Array=LIGHTS[slot]
        if _lamps[i]!=slot:
            lamp.position=record[0]
            lamp.light_color=Color(record[1])
            lamp.omni_range=record[3]
            _lamps[i]=slot
        var distance:=nearest if i==0 else next
        var falloff:=1.-smoothstep(11.,47.,distance)
        # Fade toward the tie line before swapping the single Q1 source.
        if _tier==1:falloff*=smoothstep(.04,1.87,next-nearest)
        var indoor:=slot<=8 or slot==11
        var visibility:=.88+.29*night if indoor else .31+.69*maxf(night,opacity)
        lamp.light_energy=float(record[2])*falloff*visibility
        lamp.visible=lamp.light_energy>.016

func _shower(t:float) -> void:
    _rain.visible=rain>.018 and submerged<.84 and shelter<.96
    if not _rain.visible:return
    var age:=(t-90.)*(.226 if _quiet else 1.)
    var advect:=age*1.33+(_advance(t,109.,114.)-_advance(t,118.,124.))*(.46 if _quiet else 1.84)
    var air:=Vector4(age,advect*EAST.x,advect*EAST.y,rain)
    var local:=Vector4(float(_ocean.tide),storm,maxf(shelter,submerged),1. if _quiet else 0.)
    _storm_material.set_shader_parameter(&"wind",air)
    _storm_material.set_shader_parameter(&"local_air",local)

func seek(seconds:float) -> void:
    if not is_finite(seconds) or not is_instance_valid(_sun) or not is_instance_valid(_ocean) or _env.sky!=_sky:return
    var tier:=_grade if _sun.shadow_enabled else 0
    if _tier!=tier:
        _tier=tier
        _cloud.set_shader_parameter(&"quality",tier)
        _rain.multimesh.visible_instance_count=STREAKS[tier] if not _quiet else 95
    _elapsed=seconds
    var t:=fposmod(seconds,PERIOD)
    phase=t
    var loops:=floorf(seconds/PERIOD)
    var high:=smoothstep(0.,69.,t)
    var west:=smoothstep(69.,175.,t)
    var set_:=smoothstep(176.,207.,t)
    var rise:=smoothstep(247.,PERIOD,t)
    var solar_y:=.392+.446*high-.739*west-.576*set_+.869*rise
    var az:=.646-.733*high-1.792*west-.697*set_-.873*smoothstep(207.,257.,t)-(TAU-4.095)*rise
    var sun:=_orbit(solar_y,az)
    var moon:=_orbit(-solar_y,az+PI)
    night=smoothstep(.031,.394,-solar_y)
    var lunar:=smoothstep(-.10,.238,-solar_y)
    var sunset:=_window(t,132.,173.,182.,206.)
    var dawn:=1.-smoothstep(0.,43.,t)+smoothstep(259.,PERIOD,t)
    var gold:=maxf(sunset,.574*dawn)
    var cloudy:=_window(t,72.,96.,122.,142.)
    mist=.732*_window(t,2.,13.,17.,34.)+.396*_window(t,76.,91.,94.,107.)+.366*_window(t,257.,273.,278.,288.)
    var breeze:=_window(t,64.,91.,126.,149.)
    var squall:=_window(t,109.,114.,118.,124.)
    var shower:=_window(t,96.,104.,122.,131.)
    rain=.39*shower+.61*squall
    storm=.34*shower+.66*squall
    wind=.213+.217*breeze+.554*squall+.043*sin(TAU*seconds/24.)
    wind_speed=EAST*(.72+wind*6.06)
    var travel:=seconds*1.52+.71*(60.*loops+_advance(t,64.,91.)-_advance(t,126.,149.))
    travel+=2.56*(9.50*loops+_advance(t,109.,114.)-_advance(t,118.,124.))
    if _quiet:travel*=.17
    var distant:=0. if _quiet else _window(t,110.75,111.57,111.8,113.66)
    if squall>.49:weather_name="Короткий шквал"
    elif rain>.10:weather_name="Дождь"
    elif cloudy>.57:weather_name="Пасмурно"
    elif night>.58:weather_name="Лунная ночь"
    elif sunset>.43:weather_name="Золотой закат"
    elif mist>.45:weather_name="Морской туман"
    elif dawn>.18:weather_name="Морское утро"
    else:weather_name="Солнечный день"

    var p:=_cam.global_position
    var cabin:=_under(p,Vector2(17.5,-4.52),Vector2(1.82,2.39),3.22)
    var shop:=maxf(_under(p,Vector2(-7.73,-6.68),Vector2(3.21,2.29),3.12),_under(p,Vector2(7.58,-5.985),Vector2(3.17,2.53),3.12))
    shop=maxf(shop,_under(p,Vector2(0.,-27.17),Vector2(3.48,1.91),3.43))
    var tower:=1.-smoothstep(1.67,2.26,maxf(Vector2(p.x+17.75,p.z+.85).length(),p.y-8.86))
    var grotto:=_under(p,Vector2(-15.19,-17.43),Vector2(2.39,2.78),3.96)
    var eaves:=_under(p,Vector2(-10.51,4.03),Vector2(1.64,.95),3.45)
    shelter=maxf(maxf(maxf(shop,tower),maxf(grotto,cabin)),eaves*.82)
    var waterline:=float(_ocean.water_height(p.x,p.z)) if p.y<.24 else -.55
    submerged=smoothstep(-.028,.163,waterline-p.y)
    var depth:=clampf(waterline-p.y,0.,1.6)*.625
    var vault:=maxf(cabin,maxf(shop,tower))
    var sheltered:=maxf(vault,grotto)
    # Blue morning, pale salt day, gold and violet west, indigo night. The
    # exact horizon is shared by sky, fog and wave shader (including Q0).
    sky_top=Color("135993").lerp(Color("205a95"),dawn).lerp(Color("323463"),sunset)
    sky_top=sky_top.lerp(Color("536b80"),cloudy).lerp(Color("203348"),squall).lerp(Color("061733"),night)
    horizon=Color("c4e4e8").lerp(Color("ffe1b1"),dawn).lerp(Color("ffb065"),sunset)
    horizon=horizon.lerp(Color("abc1cc"),cloudy).lerp(Color("748fa1"),squall).lerp(Color("526d91"),night)
    horizon=horizon.lerp(Color("dae3d9"),mist*.43)
    var middle:=Color("4ea6d8").lerp(Color("74b6da"),dawn).lerp(Color("d67577"),sunset)
    middle=middle.lerp(Color("7e97ae"),cloudy).lerp(Color("475f71"),squall).lerp(Color("17395f"),night)
    var below:=Color("197e89").lerp(Color("0e4058"),depth).lerp(Color("0b324f"),night*.64)
    horizon=horizon.lerp(below,submerged)
    sky_top=sky_top.lerp(below,submerged)
    var key:=Color("fff0d1").lerp(Color("ffdaa0"),dawn).lerp(Color("ffac5c"),sunset)
    key=key.lerp(Color("d8edfa"),cloudy).lerp(Color("b8dcf6"),night).lerp(Color("85e8ed"),submerged)
    # The key travels continuously around the arc instead of flipping 180°
    # on the frame at which the low sun gives way to the moon.
    key_direction=_orbit(maxf(absf(solar_y),.088),az+PI*lunar)
    _chart.set_pixel(0,0,Color(sky_top.r,sky_top.g,sky_top.b,gold))
    _chart.set_pixel(1,0,Color(horizon.r,horizon.g,horizon.b,night))
    _chart.set_pixel(2,0,Color(sun.x,sun.y,sun.z,travel))
    _chart.set_pixel(3,0,Color(moon.x,moon.y,moon.z,sunset))
    _chart.set_pixel(4,0,Color(cloudy,mist,squall,submerged))
    _chart.set_pixel(5,0,Color(middle.r,middle.g,middle.b,distant))
    _packet.update(_chart)
    var key_strength:=(1.-.70*cloudy)*(1.-.45*night)*(1.-.77*submerged)
    var crossing:=maxf(.075,1.-4.*lunar*(1.-lunar))
    _ocean.set_weather(wind,storm,sky_top,horizon,key_direction,key*key_strength*crossing)
    _sun.basis=Basis.looking_at(-key_direction,Vector3.UP)
    _sun.light_color=key
    _sun.light_energy=(.937+.047*dawn-.104*sunset-.364*cloudy-.215*squall-.47*night)*(.53+.47*crossing)
    _sun.light_energy*=1.-maxf(.33*shop,maxf(.72*cabin,.37*tower))
    _sun.light_energy*=1.-.51*grotto-.21*submerged
    _sun.shadow_opacity=(.767-.32*cloudy-.13*night)*(1.-.37*submerged)
    var fill:=Color("adc9de").lerp(Color("bdd6e9"),dawn).lerp(Color("c6a4c0"),sunset)
    fill=fill.lerp(Color("b7cfde"),cloudy).lerp(Color("83acd9"),night)
    fill=fill.lerp(Color("e4bd91"),vault*.47).lerp(Color("73d1c6"),grotto*.74).lerp(Color("59b6cc"),submerged)
    _env.ambient_light_color=fill
    _env.ambient_light_energy=.654+.039*dawn+.019*cloudy-.093*squall-.115*night-.097*cabin-.039*grotto+.055*submerged
    _env.fog_light_color=horizon
    var air:=.0053+.0031*gold+.024*mist+.004*cloudy+.012*squall+.0018*night
    _env.fog_density=lerpf(air*(1.-.59*sheltered),.126+.084*depth,submerged)
    _gauge()
    _practicals(p,cloudy)
    _shower(t)

func _process(_dt:float) -> void:
    # app.clock advances solely during active simulation, including the
    # live fishing page; the journal and pause do not steal weather time.
    if not is_instance_valid(_app):return
    var stamp:=float(_app.clock)
    var delta:=clampf(stamp-_old_stamp,0.,.42)
    _old_stamp=stamp
    if delta<=0.:return
    _step+=delta
    if _step<(.045 if _tier==0 or _quiet else .023):return
    seek(_elapsed+_step)
    _step=0.
