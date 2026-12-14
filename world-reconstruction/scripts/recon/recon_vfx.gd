extends MultiMeshInstance3D

# One level-owned, depth-tested quad batch. No particles, live lights, global
# uniforms, timers or imported textures. The same small program is used by
# every district. Preferring reduced motion or fast mode omits the overlay.
const NODE := &"LandmarkWeather"
const IDS := [1,2,3,5,6,7,8,9,10,11]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
enum { RILL, FACET, MINUTE, STEAM, SPINDRIFT, CINDER, SPRAY, RAIN, SAP, BEACON, STAR }

const PROGRAM := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled, skip_vertex_transform;
uniform vec2 moment = vec2(0.);
varying vec2 tile;
varying vec4 v_lume;
varying flat float motif;
void vertex() {
    // All four parameters are nonnegative, half-precision-safe fractions.
    // Rates are integral counts per 64 seconds. Seamless at the clock wrap.
    float phase = INSTANCE_CUSTOM.x;
    float age = fract(phase + moment.x * INSTANCE_CUSTOM.y);
    int kind = int(floor(INSTANCE_CUSTOM.z*16.+.5));
    float seed = INSTANCE_CUSTOM.w;
    vec3 site = MODEL_MATRIX[3].xyz;
    vec2 span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
    tile = VERTEX.xy*2.;
    float arc = age*(1.-age)*4.;
    float fade = arc;
    vec2 offset = VERTEX.xy*span;
    motif = 0.;
    if (kind==0 || kind==7) {
        // Physical XZ-plane contacts, not camera-facing rings.
        motif = kind==0 ? 1. : 2.;
        site.xz += offset*(.18+.82*age);
        offset = vec2(0.);
        fade = smoothstep(0.,.11,age)*(1.-age*age);
    } else if (kind==1 || kind==10) {
        motif = 3.;
        float wave = max(0.,cos(age*6.283185));
        fade = .10 + .90*wave*wave*wave*wave;
        offset *= .65+.35*fade;
    } else if (kind==2) {
        // Follow the actual minute hand. No second, free-running clock.
        float delta = abs(fract(phase - moment.y + .5)-.5);
        fade = .045+.955*(1.-smoothstep(.0,.053,delta));
        motif = 3.;
    } else if (kind==3) {
        site += vec3(.42*age*age, (.48+.39*seed)*age, -.46*age);
        offset *= .33+1.05*age;
        fade *= 1.-age;
    } else if (kind==4) {
        site += vec3(age*1.76, .12*arc+.035*seed, -.16*age);
        offset *= .56+.67*arc;
    } else if (kind==5) {
        site += vec3((seed-.38)*age*.66, (.72+seed*.69)*age, .57*age);
        offset *= 1.-age*.54;
        fade = smoothstep(0.,.16,age)*(1.-age*age);
    } else if (kind==6) {
        // Spray follows the tide, not a resampled approximation of the sea.
        site += vec3((.16+seed*.46)*age, moment.y+arc*(.051+.53*seed), age*(seed-.5)*.63);
        offset *= .56+.59*arc;
    } else if (kind==8) {
        // Illuminated streaks on the two flanking resin runs.
        site.y -= age*3.93;
        site.z += .14*age+.13*cos(age*10.)+.27*age*age;
        offset.y *= .62+.86*age;
    } else {
        motif = 4.;
        fade = .29+.71*arc*arc;
    }
    vec3 pos = (VIEW_MATRIX*vec4(site,1.)).xyz;
    float range_fade = smoothstep(.60,1.42,-pos.z)*(1.-smoothstep(27.,43.,-pos.z));
    v_lume = vec4(COLOR.rgb, COLOR.a*fade*range_fade);
    // Protect the near plane from a giant half-transparent billboard and
    // collapse distant sprites before rasterisation. No depth or screen reads.
    VERTEX = pos + vec3(offset*step(.002,v_lume.a),0.);
}
void fragment() {
    vec2 a = abs(tile);
    float d = dot(tile,tile);
    float w = max(0.,1.-d);
    float mask = w*w;
    if (motif==1.) {
        float tear = sin(tile.x*19.+tile.y*7.);
        float crest = abs(d-.59+.16*tile.x*tile.y+.084*tear);
        mask = (1.-smoothstep(.024,.184,crest))*smoothstep(-.03,.34,tile.y);
        mask *= .28+.57*smoothstep(-.53,.81,tear+tile.x*.62);
        mask += .15*w*w;
    } else if (motif==2.) {
        mask = (1.-smoothstep(.025,.19,abs(d-.58)))*(.33+.67*smoothstep(.01,.29,a.x));
        mask += .47*(1.-smoothstep(.01,.09,abs(d-.21)));
    } else if (motif==3.) {
        float rays = 1.-smoothstep(.005,.102,min(a.x,a.y));
        mask = min(1.,.28*mask*w+w*rays);
    } else if (motif==4.) {
        mask = w*(.45*w + .55*(1.-smoothstep(.028,.28,a.y)));
    }
    ALBEDO = v_lume.rgb;
    ALPHA = mask*v_lume.a;
}
"""
static var program: Shader
var _host
var _id: int
var _geometry_tier: int
var _paint: ShaderMaterial
var _regular: Array = []
var _extra: Array = []
var _regular_count := 0

static func apply(app, id: int, q: int) -> void:
    if id not in IDS or not is_instance_valid(app.level) or not is_instance_valid(app.world): return
    if not app.level.has_node(NodePath(NODE)):
        var fx = new()
        fx.name = NODE
        fx._host = app
        fx._id = id
        fx._geometry_tier = q
        fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        fx.extra_cull_margin = 2.4
        app.level.add_child(fx)
    adjust_quality(app,id,q)

static func adjust_quality(app, id: int, q: int) -> void:
    if not is_instance_valid(app.level): return
    var fx = app.level.get_node_or_null(NodePath(NODE))
    if fx and fx._id==id:
        fx._grade(q if not app._held_quiet else 0)

func _grade(q: int) -> void:
    if q>0 and multimesh==null: _build()
    visible = q>0 and multimesh!=null
    set_process(visible)
    if not visible: return
    multimesh.visible_instance_count = _regular_count if q==1 else multimesh.instance_count
    _sync()

func _process(_delta: float) -> void:
    if is_instance_valid(_host) and _host.active() and int(_host.s.world)==_id: _sync()

func _sync() -> void:
    if not is_instance_valid(_host.world): return
    var value := 0.
    if _id==7 and is_instance_valid(_host.world.harbor_water):
        value = _host.world.harbor_water.position.y
    elif _id==3 and not _host.world.main_dial.is_empty():
        value = fposmod(-_host.world.main_dial[0].rotation.z/TAU,1.)
    _paint.set_shader_parameter(&"moment",Vector2(fmod(_host.world.effect_time.local,64.),value))

# The prefix contains a complete effect for normal quality, not one end of
# a sequence. Only secondary glints and thinner wakes use the high tail.
func _add(kind:int, p:Vector3, w:float, h:float, tint:Color, phase:float, cycles:int, seed:float, extra:=false) -> void:
    var basis := Basis.from_scale(Vector3(w,h,1.))
    var params := Color(fposmod(phase,1.),cycles/64.,kind/16.,fposmod(seed,1.))
    var list := _extra if extra else _regular
    list.append([Transform3D(basis,p),tint,params])

func _build() -> void:
    match _id:
        1: _rills()
        2: _geode()
        3: _dial()
        5: _rime()
        6: _firebox()
        7: _breakers()
        8: _puddles()
        9: _resin()
        10: _dock()
        11: _atlas()
    if _regular.is_empty(): return
    _regular_count = _regular.size()
    _regular.append_array(_extra)
    var data := MultiMesh.new()
    data.transform_format = MultiMesh.TRANSFORM_3D
    data.use_colors = true
    data.use_custom_data = true
    data.mesh = QuadMesh.new()
    data.instance_count = _regular.size()
    for i in data.instance_count:
        var row: Array = _regular[i]
        data.set_instance_transform(i,row[0])
        data.set_instance_color(i,row[1])
        data.set_instance_custom_data(i,row[2])
    multimesh = data
    _regular.clear()
    _extra.clear()
    if program==null:
        program = Shader.new()
        program.code = PROGRAM
    _paint = ShaderMaterial.new()
    _paint.shader = program
    _paint.resource_name = "Landmark weather / %02d" % _id
    _paint.render_priority = 1
    material_override = _paint

# The two contact elevations follow the terrain-corrected, oval pools.
# Existing sprays, waterfall sheets and lily pads retain their own materials.
func _rills() -> void:
    for source:Vector3 in [Vector3(-19.,.391,-2.61),Vector3(-7.6,.255,-11.72)]:
        for i in 7:
            var p:=source+Vector3((i-3)*.295+.046*cos(i),0,.05+.21*absf(sin(i*1.68)))
            _add(RILL,p,.98+.21*sin(i),.94+.23*cos(i*3.12),Color("c4fff3a9"),i*.381,39+i%3,0.)
            _add(RILL,p+Z*.069+X*.05,1.22,1.39,Color("9bebed7c"),i*.381+.49,39+i%3,0.,true)

# Match land_2's tipped cleavages using its angular lattice. No readback of
# mesh buffers and no scatter where the reduced quarry omits a crystal.
func _geode() -> void:
    var front:=Vector3(.69,0,.724).normalized()
    var along:=Y.cross(front)
    var rays:=18 if _geometry_tier==0 else 26
    for i in rays:
        if _geometry_tier==0 and i%3==1: continue
        var t:=TAU*i/rays
        var d:=along*(6.34*cos(t)-1.48*sin(t))+Y*(5.34*sin(t))
        var rho:=1.+.087*sin(t*3.+.4)+.083*sin(t*4.)+.044*cos(t*7.)
        var radius:=rho*.48+.026*sin(t*6.+1.152)
        var forward:=-.32+.18*sin(2*t+1.38)+.104*cos(i*2.7+5.76)
        var base:=Vector3(-19.64,7.72,-6.2)+d*radius+d.normalized()*.14+front*forward
        var axis:=(-d.normalized()+front*.46+Y*.11).normalized()
        var lat:=axis.cross(X if absf(axis.z)>.92 else Z).normalized()
        var length:=1.35+.68*cos(4.*t+1.9)+.32*sin(i*2.9)
        var r:=.24+.109*cos(t*5.1)
        var p:=base+axis*length+(lat*.14+lat.cross(axis)*.22)*r+front*.067
        _add(FACET,p,.72,.83,Color("ffc7ffcb") if i%3 else Color("96f4ffce"),i*.368,9+i%4,0.,i%2==1)

func _dial() -> void:
    for i in 60:
        var t:=TAU*i/60.
        var p:=Vector3(0,5.3,-11.625)+Vector3(sin(t),cos(t),0)*3.69
        var wide:=i%5==0
        _add(MINUTE,p,.48 if wide else .26,.49 if wide else .33,Color("ffd59fda"),i/60.,0,0.,not wide and i%2==1)

func _rime() -> void:
    # Vented louvres on the rear cabin, not steam from snow or bare ground.
    var vents:=Transform3D(Basis(Y,-.19),Vector3(8.7,0,2.13))*Transform3D(Basis(Y,PI),Vector3(0,0,-3.14))
    for j in 3:
        for i in 4:
            var p:=vents*Vector3((j-1)*.988+.1*sin(i),1.62+.11*cos(i),.19)
            _add(STEAM,p,.67,.67,Color("bdd9e85e"),i*.25+j*.133,19+j,cos(i+j),i%2==1)
    for s:float in [-1.,1.]:
        for i in 10:
            var p:=Vector3(s*(2.62+.21*sin(i))-.86,.178+.04*sin(i),7.81+.85*cos(i*2.1))
            _add(SPINDRIFT,p,.41+.17*cos(i),.028+.036*absf(sin(i)),Color("fcffff8b"),i*.413,42+i%5,sin(i),i%2==1)

func _firebox() -> void:
    # The two facades of the casting lock. No changes to the slag flume,
    # chimney exhaust, water wheel or cooling cistern.
    for s:float in [-1.,1.]:
        for j in 6:
            for i in 4:
                var seed:=fposmod((i*3+j)*.283+s*.127,1.)
                var p:=Vector3(s*4.29+(j-2.5)*.369,1.36+.88*seed,-17.87)
                _add(CINDER,p,.055+.039*seed,.13+.14*seed,Color("ff9856df") if i%2 else Color("ffe28cd8"),j*.413+seed,31+j,seed,i>=2)

func _breakers() -> void:
    # Airborne salt only. There are no new planes at sea level, nor are the
    # harbour's already moving tide, mooring foam and lock materials edited.
    for j in 3:
        var site:=Vector3(-21.92,0.,4.22-4.19*j)
        for i in 16:
            var seed:=fposmod(i*.61803+.231*j,1.)
            var p:=site+Vector3(.083*seed,.034,.63*cos(i*2.347+j*1.3))
            var phase:=.29*sin(i*2.013+j*1.12)+j*.34
            if i%3==0:
                _add(SPRAY,p,.39+.32*seed,.13+.14*seed,Color("a7e6ea5e"),phase,30+j,.16*seed,i%2==1)
            else:
                _add(SPRAY,p,.027+.036*seed,.038+.06*seed,Color("ccf3f5b5"),phase,30+j,seed,i%2==1)

func _puddles() -> void:
    var pools:=_host.level.find_child("RainPuddles",true,false) as MultiMeshInstance3D
    if not pools or not pools.multimesh: return
    var tr:Transform3D=_host.level.global_transform.affine_inverse()*pools.global_transform
    for i in pools.multimesh.instance_count:
        var at:=tr*pools.multimesh.get_instance_transform(i)
        var p:=at*Vector3(.13*cos(i),.004,.088*sin(i*1.384))
        _add(RAIN,p,.41,.42,Color("c8deff80"),i*.387,46+i%8,0.,i%3==1)
        if i%2==0:
            _add(RAIN,at*Vector3(-.237,.004,.094),.261,.265,Color("b5defa77"),i*.117,56,0.,true)

func _resin() -> void:
    for s:float in [-1.,1.]:
        for j in 2:
            var p:=Vector3(-13.49+s*(.56+.21*j),4.11,-25.23-.8+.071*j+.468)
            for i in 6:
                _add(SAP,p,.051+.027*cos(i),.264+.15*sin(i*1.24),Color("ffdc7ac6"),i/6.+j*.374+s*.251,13+j,0.,i%2==1)
        # One small meniscus in each receiving vessel.
        for i in 2:
            _add(RAIN,Vector3(-13.49+s*1.42,.823,-24.19),.54,.56,Color("ffcd75c6"),i*.5+s*.12,21,0.,i==1)

func _dock() -> void:
    # Crane switch lamps and eight navigation markers on the distant wheel.
    for s:float in [-1.,1.]:
        for j in 2:
            _add(BEACON,Vector3(-18.53+s*3.54,2.911+.39*j,5.264),.71,.405,Color("6fe9eb93") if j else Color("ffae6491"),j*.5,19,0.)
    var wheel:=Transform3D(Basis.from_euler(Vector3(-.11,-.56,-.28)),Vector3(21.75,8.48,-43.1))
    for j in 8:
        var p:=wheel*Vector3(5.92*cos(TAU*j/8.),5.92*sin(TAU*j/8.),1.082)
        _add(BEACON,p,1.67,.67,Color("ffc06aba"),-j*.125,9,0.,j%2==1)

func _atlas() -> void:
    var chart:=Transform3D(Basis(Y,.35),Vector3(-13.95,2.19,-2.81))
    var prev:=Vector3.ZERO
    var points:=[Vector2(-1.09,.34),Vector2(-.72,.69),Vector2(-.22,.6),Vector2(.2,.17),Vector2(.83,.33),Vector2(.55,-.28),Vector2(.96,-.72),Vector2(.14,-.94),Vector2(-.67,-.51)]
    for i in points.size():
        var pos:Vector2=points[i]
        var p:=chart*Vector3(pos.x,pos.y,.14)
        _add(STAR,p,.42,.55,Color("ffdfabc9") if i%3==0 else Color("a0e5ffd5"),-i*.103,10,0.)
        if i:
            for j in range(1,4):
                _add(STAR,prev.lerp(p,j*.25),.113,.113,Color("beeaf699"),-(i-1+j*.25)*.103,10,0.,true)
        prev=p
