extends Node3D
## The secret stockroom. Two unlit batches, no viewport, world assets, shadows
## or physics. There is a real hole in the back wall: the landscape continues
## several metres beyond the brass rim and shifts against it as the eye moves.

const EYE := Vector3(-0.74, -0.22, 6.4)
const RADIUS := 1.34
const FLOOR := -1.84
const OAK := Color("995f39")
const WALNUT := Color("472620")
const PETROL := Color("1d5046")
const BRASS := Color("ce8b40")
const GILT := Color("ffda85")
const LIGHT := Color("93fff2")
const DARK := Color("091722")

const SOLID_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
varying vec3 p;
varying vec3 pigment;
varying flat float kind;
uniform bool fine = true;
void vertex() {
    p=VERTEX;
    pigment=COLOR.rgb;
    kind=UV.x;
}
void fragment() {
    vec3 c=pigment;
    if (kind < 4.5 || kind>7.5) {
        float r=length(p.xy);
        float nearGate=max(0.0,r-1.42);
        float cyan=1.0/(0.33+7.0*nearGate*nearGate+3.1*p.z*p.z);
        vec3 lamp=vec3(abs(p.x)-1.985,p.y-.25,p.z-.71);
        float warm=1.0/(.33+1.67*dot(lamp,lamp));
        vec3 light=vec3(.36,.43,.49)+vec3(.52,.38,.21)*warm+vec3(.045,.29,.34)*cyan;
        float vignette=1.0-.54*smoothstep(2.6,6.6,abs(p.x));
        if (kind>7.5) {
            // Cloth roll: outline in geometry, recessed bolt and threads in the surface.
            float d=dot(UV2,UV2);
            float ridges=fine ? sin(74.*d)*.048 : 0.;
            c*=.93+UV2.y*.22+ridges-.16*step(.77,d);
            c=mix(c,vec3(.16,.08,.04),1.-smoothstep(.032,.068,d));
            c+=vec3(.07,.06,.03)*(1.-smoothstep(.0,.08,abs(d-.092)));
        } else if (kind<.5) {
            // Long grain follows posts or horizontal slats; cheap on the low preset.
            float a=p.x+p.y*.027+p.z*.079;
            if (fine) {
                float grain=163.0*a+3.1*sin(17.2*a+p.y*2.7)+sin(4.1*p.y+5.*p.z);
                c*=.97+.052*sin(grain)+.066*sin(39.0*a+sin(2.4*p.y));
            }
        } else if (kind<1.5) {
            float sheen=sin(5.5*p.x+2.3*p.y)+.65*cos(8.7*p.y-2.0*p.x);
            c*=.94+.28*sheen;
            c+=vec3(.29,.22,.11)*smoothstep(.85,1.55,sheen);
            light+=vec3(.29,.24,.20);
        } else if (kind<2.5) {
            if(fine)c*=.95+.045*cos(315.0*p.y)*sin(205.0*p.x);
        } else if (kind<3.5) {
            float plank=fine ? .96+.035*sin(72.0*p.x+1.5*sin(6.1*p.z)) : .96;
            float streak=fine ? .9+.07*sin(32.4*p.z+8.1*p.x)+.03*sin(113.0*p.z) : .90;
            float glint=1.0/(1.0+p.x*p.x*1.35+.23*p.z*p.z);
            if(fine)streak*=plank;
            c=c*plank*vec3(.5,.53,.54)+streak*glint*vec3(.015,.39,.45);
            float offset=abs(p.x)-1.96;
            c+=vec3(.47,.23,.09)*streak/(1.0+5.0*offset*offset+.53*p.z*p.z);
            light=vec3(1.);
        }
        c*=light*vignette;
        c+=cyan*vec3(.007,.035,.045)+vec3(.06,.018,.004)*warm;
        c*=1.0-.51*smoothstep(1.0,4.0,p.z);
        // Preserve the yellow and honey tones of even the brightest brass.
        c=c/(vec3(1.)+max(c-vec3(.54),vec3(0.))*.81);
    } else if(kind>6.5) {
        float low=1.-smoothstep(-2.6,.6,p.y);
        c=mix(c,vec3(.017,.20,.25),low*.43);
        c+=vec3(.035,.087,.085)*smoothstep(-.8,1.35,p.y);
    } else if(kind>5.5) {
        // Cold sky with a luminous horizon. No full-screen sky or postprocessing.
        vec2 s=UV2;
        float h=smoothstep(-.23,1.25,s.y);
        c=mix(vec3(.50,.95,.97),vec3(.025,.12,.34),h);
        c+=vec3(.12,.19,.19)/(.34+4.0*dot(s-vec2(-.34,.32),s-vec2(-.34,.32)));
        if(fine) {
            float veil=sin(s.x*2.7+s.y*3.1)*.19+s.y-.56;
            c+=vec3(.01,.16,.13)/(1.0+120.0*veil*veil);
            c+=vec3(.03,.16,.14)/(1.+600.*(veil+.15)*(veil+.15));
        }
    }
    ALBEDO=c;
}
"""
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
uniform float phase = 0.0;
uniform bool fine = true;
varying vec3 pigment;
varying float strength;
varying flat float mode;
void vertex() {
    pigment=COLOR.rgb;
    mode=UV2.x;
    strength=1.0;
    if(mode>1.5) {
        float id=UV2.y;
        VERTEX.xy+=vec2(.085*sin(id+phase*.47),.13*cos(id*1.47+phase*.42));
        strength=.54+.42*sin(id*3.5+phase*1.5);
    }
}
void fragment() {
    float a=0.;
    if(mode<.5 || mode>1.5){
        float falloff=max(0.,1.0-dot(UV,UV));
        a=falloff*falloff*falloff*strength;
    } else {
        float v=UV.y;
        float t=UV.x;
        float wave=sin(5.*t+phase*1.34)+.5*sin(9.*t-phase*.68);
        float z=v-.058*wave;
        a=.21/(1.+22.*v*v)+.74/(1.+1900.*z*z);
        if(fine) {
            float thread=v+.18+.085*sin(t*4.-phase*1.12)+.056*wave;
            a+=(.39+.29*cos(7.*t-phase))/(1.+3800.*thread*thread);
            a+=.21*(.5+.5*cos(t*3.-phase))/(1.+400.*(v-.14)*(v-.14));
        }
        a*=1.-smoothstep(.68,1.,abs(v));
    }
    ALBEDO=pigment;
    ALPHA=clamp(a,0.,1.);
}
"""

var _cam: Camera3D
var _previous: Camera3D
var _opaque: ShaderMaterial
var _glow: ShaderMaterial
var _quality := 1
var _reduced := false
var _clock := 0.0
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()
var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _extra := PackedVector2Array()
var _index := PackedInt32Array()
var _batch := false

func setup(q: int, reduced: bool) -> void:
    if is_instance_valid(_cam):
        set_quality(q)
        set_reduced_motion(reduced)
        return
    _previous = get_viewport().get_camera_3d()
    _quality = clampi(q,0,2)
    _reduced = reduced
    _rng.seed = 5729
    _cam = Camera3D.new()
    _cam.name = "StockroomEye"
    _cam.environment = Environment.new()
    _cam.environment.background_mode = Environment.BG_COLOR
    _cam.environment.background_color = Color("071412")
    add_child(_cam)
    _cam.make_current()
    _cam.keep_aspect = Camera3D.KEEP_HEIGHT
    get_viewport().size_changed.connect(_compose)
    _compose()
    _landscape()
    _cabinetry()
    _gate()
    # Front-most inserts and details were appended last. Draw them first so
    # the depth test rejects concealed walls/terrain before fragment shading.
    _index.reverse()
    _opaque = _finish("TheLastShop", SOLID_SHADER)
    _batch = true
    _effects()
    _glow = _finish("TheOtherSide", GLOW_SHADER)
    set_quality(q)
    set_reduced_motion(reduced)

func dismiss() -> void:
    set_process(false)
    hide()
    if is_inside_tree() and get_viewport().size_changed.is_connected(_compose):
        get_viewport().size_changed.disconnect(_compose)
    if is_instance_valid(_previous) and _previous.is_inside_tree() and _cam.current:
        _previous.make_current()
    queue_free()

func set_quality(q: int) -> void:
    _quality = clampi(q,0,2)
    for material: ShaderMaterial in [_opaque,_glow]:
        if material: material.set_shader_parameter("fine", _quality > 0)

func set_reduced_motion(yes: bool) -> void:
    _reduced = yes
    set_process(not yes)

func _compose() -> void:
    var rect := get_viewport().get_visible_rect().size
    if rect.y <= 0.0 or rect.x <= 0.0: return
    var aspect := rect.x/rect.y
    var upright := aspect < 1.0
    var compact := upright and get_window().size.y < 700
    var span := maxf(10.85 if compact else 9.38,4.46/aspect) if upright else maxf(5.22,6.73/aspect)
    var center := Vector2(.5,.205 if compact else .228) if upright else Vector2(.704,.448)
    var near_h := span*.15/EYE.length()
    _cam.set_frustum(near_h, Vector2((.5-center.x)*aspect,center.y-.5)*near_h, .15, 41.0)
    _pose()

func _pose() -> void:
    _cam.position = EYE + Vector3(.105*sin(_clock*.28),.035*sin(_clock*.37),.066*sin(_clock*.22))
    _cam.look_at(global_position)

func _process(delta: float) -> void:
    if not _glow or _reduced: return
    _elapsed += delta
    if _elapsed < (1.0/20.0 if _quality == 0 else 1.0/60.0): return
    _clock += minf(_elapsed,.15)
    _elapsed = 0.0
    _glow.set_shader_parameter("phase",_clock)
    if _quality > 0: _pose()

# Draw all opaque geometry in one call. No material swaps for individual goods.
func _finish(label: String, code: String) -> ShaderMaterial:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = _points
    arrays[Mesh.ARRAY_COLOR] = _colors
    arrays[Mesh.ARRAY_TEX_UV] = _uv
    arrays[Mesh.ARRAY_TEX_UV2] = _extra
    arrays[Mesh.ARRAY_INDEX] = _index
    var geo := ArrayMesh.new()
    geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var material := ShaderMaterial.new()
    material.shader = Shader.new()
    material.shader.code = code
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = geo
    visual.material_override = material
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visual.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    add_child(visual)
    _points = PackedVector3Array()
    _colors = PackedColorArray()
    _uv = PackedVector2Array()
    _extra = PackedVector2Array()
    _index = PackedInt32Array()
    return material

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,k := 0.0, seed_value := 0.0) -> void:
    var n := _points.size()
    _points.append(a); _points.append(b); _points.append(c); _points.append(d)
    _index.append(n); _index.append(n+1); _index.append(n+2)
    _index.append(n); _index.append(n+2); _index.append(n+3)
    _colors.append(col); _colors.append(col); _colors.append(col); _colors.append(col)
    var type := Vector2(k,seed_value)
    if _batch:
        _uv.append(Vector2(-1,-1)); _uv.append(Vector2(1,-1))
        _uv.append(Vector2(1,1)); _uv.append(Vector2(-1,1))
        _extra.append(type); _extra.append(type); _extra.append(type); _extra.append(type)
    else:
        _uv.append(type); _uv.append(type); _uv.append(type); _uv.append(type)
        _extra.append(Vector2.ZERO); _extra.append(Vector2.ZERO)
        _extra.append(Vector2.ZERO); _extra.append(Vector2.ZERO)

func _panel(x: float,y: float,z: float,w: float,h: float,col: Color,k := 0.0, seed_value := 0.0) -> void:
    var a := Vector3(x-w*.5,y-h*.5,z)
    var u := Vector3(w,0,0)
    var v := Vector3(0,h,0)
    _quad(a,a+u,a+u+v,a+v,col,k,seed_value)

func _box(center: Vector3, size: Vector3, col: Color,k := 0.0) -> void:
    var a := center-size*.5
    var u := Vector3(size.x,0,0)
    var v := Vector3(0,size.y,0)
    var e := Vector3(0,0,size.z)
    _quad(a+e,a+u+e,a+u+e+v,a+v+e,col,k)
    _quad(a+v,a+u+v,a+u+v+e,a+v+e,col.lightened(.13),k)
    _quad(a,a+e,a+e+u,a+u,col.darkened(.56),k)
    if center.x > -1.0: _quad(a,a+e,a+e+v,a+v,col.darkened(.31),k)
    if center.x < .1: _quad(a+u,a+u+e,a+u+e+v,a+u+v,col.darkened(.32),k)

func _rad(t: float,r: float,z: float) -> Vector3:
    return Vector3(cos(t)*r,sin(t)*r,z)

func _arc(inner: float,outer: float,z: float,zo: float,col: Color,k: float, start := 0.0, end := TAU, count := 88) -> void:
    for i in count:
        var a := lerpf(start,end,float(i)/count)
        var b := lerpf(start,end,float(i+1)/count)
        _quad(_rad(a,inner,z),_rad(b,inner,z),_rad(b,outer,zo),_rad(a,outer,zo),col,k)

func _triangle(a: Vector3,b: Vector3,c: Vector3,col: Color,k: float,uv_b := Vector2.ZERO,uv_c := Vector2.ZERO) -> void:
    var n := _points.size()
    _points.append(a); _points.append(b); _points.append(c)
    _index.append(n); _index.append(n+1); _index.append(n+2)
    _colors.append(col); _colors.append(col); _colors.append(col)
    var tag := Vector2(k,0)
    _uv.append(tag); _uv.append(tag); _uv.append(tag)
    _extra.append(Vector2.ZERO); _extra.append(uv_b); _extra.append(uv_c)

func _disc(x: float,y: float,z: float,r: float,col: Color,count := 10,k := 5.0) -> void:
    var center := Vector3(x,y,z)
    for i in count:
        var a := Vector2.from_angle(i*TAU/count)
        var b := Vector2.from_angle((i+1)*TAU/count)
        _triangle(center,center+Vector3(a.x*r,a.y*r,0),center+Vector3(b.x*r,b.y*r,0),col,k,a,b)

func _beyond(x: float,y: float,z: float) -> Vector3:
    return Vector3(x,y,0.0)+(EYE-Vector3(x,y,0.0))*(z/EYE.z)

func _farface(x: float,y: float,z: float,w: float,h: float,col: Color) -> void:
    var center := _beyond(x,y,z)
    var scale_factor := 1.0-z/EYE.z
    _panel(center.x,center.y,z,w*scale_factor,h*scale_factor,col,5.)

func _peak(x: float,y: float,z: float,w: float,h: float,col: Color) -> void:
    var a := _beyond(x-w*.55,y,z)
    var b := _beyond(x+w*.5,y,z)
    var tip := _beyond(x,y+h,z)
    var crease := _beyond(x+w*.115,y,z)
    _triangle(a,tip,crease,col,7.)
    _triangle(crease,tip,b,col.darkened(.24),7.)

func _landscape() -> void:
    var far := -19.0
    _quad(_beyond(-2.,-2.,far),_beyond(2.,-2.,far),_beyond(2.,2.,far),_beyond(-2.,2.,far),Color.WHITE,6.)
    _extra[0]=Vector2(-2,-2); _extra[1]=Vector2(2,-2); _extra[2]=Vector2(2,2); _extra[3]=Vector2(-2,2)
    for i in 77:
        var x := _rng.randf_range(-1.32,1.32)
        var y := _rng.randf_range(.04,1.32)
        var sz := _rng.randf_range(.002,.011)
        _farface(x,y,-17.,sz,sz,Color("d8ffff"))
        if i%10==0:
            _farface(x,y,-16.97,.003,.055,Color("d9ffff"))
            _farface(x,y,-16.96,.034,.003,Color("d9ffff"))
    var moon := _beyond(-.34,.45,-14.)
    _disc(moon.x,moon.y,moon.z,.7,Color("dcfcf8"),48)
    # The golden orbit on the title mark is also traced round the distant moon.
    for i in 45:
        var a := TAU*i/45.
        var b := TAU*(i+1)/45.
        var dz := -14.52 if i<23 else -13.91
        var p := _beyond(-.34+.35*cos(a),.45+.063*sin(a)+.11*cos(a),dz)
        var v := _beyond(-.34+.35*cos(b),.45+.063*sin(b)+.11*cos(b),dz)
        var width := Vector3(0,.015,0)
        _quad(p,v,v+width,p+width,Color("bde4dc"),5.)
    for j in 3:
        var color: Color = [Color("72c3d6"),Color("4095b5"),Color("235e86")][j]
        var z := -11.0+2.0*j
        for i in 16:
            var x := -.15*i+1.12+_rng.randf_range(-.07,.07)
            var h := .27+absf(x)*.41+_rng.randf_range(.04,.395)
            _peak(x,-.57-j*.08,z+.02*i,_rng.randf_range(.34,.94),h,color)
        _farface(0,-.96-j*.085,z,3.8,.82,color)
    # Distant floating cliffs and a small, inhabited clock observatory.
    for side: float in [-1.,1.]:
        var x := side*(.72 if side<0. else .87)
        var y := .64 if side<0. else .34
        _peak(x,y,-6.8,.28,-.19,Color("3d779a"))
        _peak(x+.04,y,-6.78,.11,.11,Color("497489"))
        _farface(x,y-.185,-6.76,.006,.33,Color("b3fff9"))
    _farface(0.,-.94,-5.7,3.3,1.26,Color("2185a4"))
    for i in 52:
        var x := _rng.randf_range(-1.,1.)
        var y := _rng.randf_range(-1.2,-.32)
        _farface(x,y,-5.62,_rng.randf_range(.02,.24),.007,Color("70e1e2") if absf(x+.21)<.34 else Color("49acbe"))
    for i in 20:
        var x := _rng.randf_range(-.37,.91)
        var y := -.28+.18*sin(4.5*x+.2)+_rng.randf_range(-.08,.04)
        _peak(x,y,-5.38+.011*i,.62,-.42,Color("194760"))
        _farface(x,y,-5.37+.011*i,.125,.014,Color("6eb5b3"))
    for i in 6:
        var x: float = [.54,.02,.68,.18,.43,.32][i]
        var h: float = [.41,.35,.27,.54,.6,.77][i]
        var w := .095 if i<5 else .178
        var z := -5.05+i*.13
        var y := -.20+h
        var c := Color("15455c") if i%2 else Color("205372")
        _farface(x,y-.5*h,z,w,h,c)
        _farface(x-w*.33,y-.5*h,z+.03,.016,h,Color("82bcba"))
        _farface(x,y-.018,z+.06,w*1.32,.031,Color("174158"))
        _peak(x,y,z+.08,w*1.46,w*1.51,Color("113048"))
        _farface(x,y+w*1.57,z+.10,.006,w*.5,GILT)
        for floor_index in 3:
            _farface(x-.012,y-.078-floor_index*.104,z+.09,.017,.041,GILT)
    var dial := _beyond(.32,.44,-4.24)
    _disc(dial.x,dial.y,dial.z,.110,GILT,18)
    _disc(dial.x,dial.y,dial.z+.015,.082,Color("175466"),18)
    _farface(.32,.455,-4.20,.006,.04,GILT)
    _farface(.341,.44,-4.19,.042,.006,GILT)
    for side: float in [-1.,1.]:
        for j in (11 if _quality==0 else 17):
            var x := side*(_rng.randf_range(.42,1.48))
            var y := -.8+.3*x*x
            var z := -3.4+j*.055
            var h := _rng.randf_range(.09,.48)+x*x*.18
            var color := Color("154458") if j<9 else Color("082636")
            _peak(x,y,z,.29,-.74,color)
            for i in 5: _peak(x,y+i*h*.158,z+.009*i,.26-i*.046,h*.42,color)
    # Steps narrowing towards the island.
    for i in 10:
        var s := float(i)/9.
        var x := .016-.25*sin(s*3.82)
        var y := -.26-.91*s*s
        var w := .18+.64*s*s
        var h := .027+.103*s*s
        var z := -2.35+s*2.
        _farface(x,y,z,w,h,Color("113048"))
        _farface(x,y+h*.45,z+.02,w+.026,h*.35,Color("64a4ab"))
        _farface(x-w*.26,y+h*.55,z+.04,w*.47,h*.12,Color("b0efde"))
        if i==3 or i==6 or i==8:
            var lx := x-w*.49
            _farface(lx,y+h*1.47,z+.05,h*.25,h*1.8,DARK)
            _farface(lx,y+h*2.23,z+.06,h*.48,h*.57,GILT)

func _gate() -> void:
    _arc(RADIUS,3.,-.17,-.17,Color("21423d"),4.)
    _arc(1.33,1.33,-.18,.18,Color("39878b"),4.)
    _arc(1.32,1.36,.19,.19,Color("2ac6c8"),5.)
    _arc(1.36,1.39,.19,.24,Color("578c88"),4.)
    _arc(1.39,1.48,.24,.24,Color("162b2d"),4.)
    _arc(1.48,1.502,.24,.285,GILT,1.)
    _arc(1.502,1.533,.285,.28,BRASS,1.)
    _arc(1.533,1.55,.28,.22,Color("824725"),1.)
    _arc(1.55,1.623,.22,.21,WALNUT,0.)
    _arc(1.623,1.65,.21,.24,BRASS,1.)
    _arc(1.65,1.707,.239,.21,Color("552d19"),1.)
    _arc(1.707,1.735,.21,.13,OAK,0.)
    _arc(1.735,1.735,.13,-.17,WALNUT,0.)
    # Ten bezels mirror the ten destinations. Broken polished segments, not
    # a uniformly emissive disc: the illuminated edge frames the view itself.
    for i in 10:
        var t := PI*.5+i*TAU/10.
        _arc(1.557,1.614,.234,.234,Color("996735"),1.,t+.044,t+.584,9)
        _arc(1.563,1.585,.241,.241,WALNUT,1.,t+.048,t+.58,9)
        for j in 9:
            var a := t+(j+1)*TAU/100.
            var rad := 1.414 if j%2==0 else 1.436
            _quad(_rad(a-.003,rad,.252),_rad(a+.003,rad,.252),_rad(a+.003,1.472,.252),_rad(a-.003,1.472,.252),GILT,1.)
        for k in 3:
            var delta: float = [.0,.025,.048][k]
            var size := .066-delta*.84
            var z := .30+.012*k
            var col: Color = [GILT,Color("102722"),Color("7edbc7")][k]
            _quad(_rad(t,1.37+delta*2.6,z),_rad(t-size,1.565,z),_rad(t,1.768-delta*2.6,z),_rad(t+size,1.565,z),col,1. if k==0 else 5.)
        var p := _rad(t,1.565,.344)
        _quad(p,_rad(t,1.499,.344),_rad(t+.026,1.565,.344),_rad(t,1.644,.344),Color("2a807a"),5.)
        _quad(p,_rad(t,1.499,.344),_rad(t-.026,1.565,.344),p,Color("cafff0"),5.)
    for side: float in [-1.,1.]:
        var x := side*1.12
        _box(Vector3(x,-1.49,.12),Vector3(.32,.44,.49),PETROL,4.)
        _box(Vector3(x,-1.26,.15),Vector3(.38,.063,.52),BRASS,1.)
        _box(Vector3(x,-1.36,.15),Vector3(.34,.042,.53),GILT,1.)
    for i in 3:
        var y := FLOOR+.061+i*.119
        var width := 3.64-i*.48
        var depth := 1.65-i*.47
        _box(Vector3(0,y,depth*.5-.19),Vector3(width,.119,depth),WALNUT)
        _box(Vector3(0,y+.045,depth*.5-.15),Vector3(width+.03,.031,depth),BRASS,1.)
        _box(Vector3(0,y+.066,depth*.5-.16),Vector3(width+.01,.013,depth),Color("36535b"),4.)

func _lamp(side: float) -> void:
    var x := side*1.985
    _box(Vector3(x,.23,.43),Vector3(.28,.61,.09),WALNUT)
    _box(Vector3(x,.52,.62),Vector3(.063,.048,.42),BRASS,1.)
    _box(Vector3(x,.408,.78),Vector3(.024,.20,.024),BRASS,1.)
    _box(Vector3(x,.183,.78),Vector3(.18,.334,.18),Color("e79a46"),5.)
    for sign_x: float in [-1.,1.]:
        _box(Vector3(x+sign_x*.079,.18,.89),Vector3(.015,.36,.017),BRASS,1.)
        _box(Vector3(x,.18+sign_x*.178,.81),Vector3(.258,.043,.245),BRASS,1.)
        _box(Vector3(x,.18+sign_x*.221,.81),Vector3(.17,.042,.195),WALNUT)
    _panel(x,.176,.898,.057,.276,Color("ffe6ad"),5.)
    for sign_y: float in [-1.,1.]:
        _panel(x,.18+sign_y*.112,.9,.18,.012,WALNUT,1.)
        _panel(x,.18+sign_y*.209,.922,.148,.014,BRASS,1.)

func _cabinetry() -> void:
    var fabrics := [Color("c98157"),Color("e1cb94"),Color("149589"),Color("5a8b86"),Color("913733"),Color("86657c")]
    # Plank floor, brass threshold rails and the inset secret wall.
    for i in range(-19,16):
        var x := .37*i
        var plank := Color("754836").darkened(_rng.randf_range(.15,.43))
        _quad(Vector3(x-.182,FLOOR,-.45),Vector3(x+.182,FLOOR,-.45),Vector3(x+.182,FLOOR,7.),
            Vector3(x-.182,FLOOR,7.),plank,3.)
    _quad(Vector3(-8.,FLOOR-.015,-.4),Vector3(8.,FLOOR-.015,-.4),Vector3(8.,FLOOR-.015,6.),Vector3(-8.,FLOOR-.015,6.),Color("071312"),5.)
    for side: float in [-1.,1.]:
        var x := side*1.99
        _box(Vector3(x,-.05,.10),Vector3(.41,5.4,.55),WALNUT)
        for slope: float in [-1.,1.]:
            _box(Vector3(x+slope*.173,-.05,.399),Vector3(.066,5.4,.113),OAK)
            _panel(x+slope*.141,-.05,.469,.015,5.35,BRASS,1.)
        for y: float in [-1.46,-1.37,1.44,1.56,1.67]:
            _box(Vector3(x,y,.21),Vector3(.49,.055,.58),BRASS if y>1.5 else OAK,1.)
        _lamp(side)
        for wing in 2:
            var cx := side*(3.04+wing*1.74)
            var cz := .11+wing*.33
            _box(Vector3(cx,.13,cz-.13),Vector3(1.76,4.16,.33),Color("291d18"))
            for edge: float in [-1.,1.]:
                _box(Vector3(cx+edge*.825,.02,cz+.29),Vector3(.10,4.18,.78),OAK)
                _panel(cx+edge*.825,.02,cz+.685,.023,4.1,BRASS,1.)
            for row in 5:
                var y := -.954+row*.635
                _box(Vector3(cx,y,cz+.366),Vector3(1.612,.102,.724),OAK)
                _panel(cx,y+.031,cz+.736,1.59,.015,BRASS,1.)
                if wing>0 or row==4: continue
                if row==1 or (side<0. and row==3):
                    # Bolt ends, receding cylinders stacked in alternating rows.
                    for l in 2:
                        for i in 5:
                            var roll_x := cx+(.269*i-.59)+.12*l
                            var roll_y := y+.197+.22*l
                            var color: Color = fabrics[(i+2*l+row+wing)%fabrics.size()]
                            _disc(roll_x,roll_y,cz+.566,.133,color,10 if _quality==0 else 14,8.)
                else:
                    for pile in 3:
                        var count := _rng.randi_range(2,4)
                        for i in count:
                            var px := cx+(pile-1)*.517+_rng.randf_range(-.023,.023)
                            var py := y+.12+.112*i
                            var col: Color = fabrics[(pile*2+i+row*2+wing)%fabrics.size()]
                            _box(Vector3(px,py,cz+.29),Vector3(.46,.104,.57),col,2.)
                            _panel(px-.083,py,cz+.58,.052,.099,Color("fddb9d"),2.)
                            _panel(px+.03,py+.02,cz+.58,.39,.009,col.darkened(.33),2.)
            for drawer in 2:
                var xd := cx+(drawer-.5)*.775
                _box(Vector3(xd,-1.4,cz+.4),Vector3(.753,.716,.53),PETROL,4.)
                _panel(xd,-1.4,cz+.671,.64,.59,OAK)
                _panel(xd,-1.4,cz+.678,.615,.565,Color("163c32"),4.)
                _panel(xd,-1.24,cz+.69,.21,.10,BRASS,1.)
                _panel(xd,-1.24,cz+.695,.147,.055,WALNUT)
                _box(Vector3(xd,-1.34,cz+.736),Vector3(.19,.035,.086),BRASS,1.)
        # Traveller's trunk with banded lid and catches.
        var tx := 2.60*side
        var tz := 1.34 if side>0. else 1.76
        _box(Vector3(tx,-1.486,tz),Vector3(1.03,.68,.78),WALNUT)
        _box(Vector3(tx,-1.09,tz),Vector3(1.055,.15,.81),OAK)
        for buckle: float in [-1.,1.]:
            _box(Vector3(tx+buckle*.312,-1.419,tz),Vector3(.079,.839,.83),Color("996330"),1.)
            _panel(tx+buckle*.312,-1.145,tz+.425,.116,.14,BRASS,1.)
        _panel(tx,-1.296,tz+.412,.162,.126,BRASS,1.)
        _panel(tx,-1.306,tz+.418,.034,.058,WALNUT)
    # Hide the upper joins on 4:3 and square screens. Continuous tongue and groove.
    _panel(0,3.8,.46,15.,3.45,Color("2e201b"))
    for i in range(-19,18):
        _panel(i*.32,3.4,.474,.30,2.4,Color("4e3329").darkened((i%5)*.045))
    _box(Vector3(0,2.32,.56),Vector3(14.,.16,.52),WALNUT)
    _box(Vector3(0,2.245,.56),Vector3(14.,.023,.55),BRASS,1.)
    _box(Vector3(0,2.82,.29),Vector3(14.,.22,1.73),OAK)
    for i in 4:
        _box(Vector3(0,1.933+i*.088,.088),Vector3(5.52,.083,.792-.073*i),BRASS if i==1 else OAK,1. if i==1 else .0)

func _effects() -> void:
    for side: float in [-1.,1.]:
        var x := side*1.985
        _panel(x,.18,.932,1.45,1.83,Color("391b08"))
        _panel(x,.18,.938,.63,.94,Color("6d3e12"))
        _panel(x,.18,.941,.33,.67,Color("634227"))
    var segments := 92
    for i in segments:
        var a := TAU*i/segments
        var b := TAU*(i+1)/segments
        _quad(_rad(a,.99,.34),_rad(b,.99,.34),_rad(b,1.674,.34),_rad(a,1.674,.34),Color("44d6ed"),1.)
        _uv[-4] = Vector2(a,-1.)
        _uv[-3] = Vector2(b,-1.)
        _uv[-2] = Vector2(b,1.)
        _uv[-1] = Vector2(a,1.)
    for i in (38 if _quality==0 else 89):
        var a := _rng.randf_range(0.,TAU)
        var r := _rng.randf_range(.8,2.4)
        var z := _rng.randf_range(.4,2.42)
        var sz := _rng.randf_range(.012,.053)
        var color := GILT if i%3==0 else LIGHT
        var x := cos(a)*r
        var y := sin(a)*r
        _panel(x,y,z,sz,sz,color,2.,i*1.75)
        if i%5==0: _panel(x,y,z,4.3*sz,4.3*sz,color.darkened(.75),2.,i*1.75)
