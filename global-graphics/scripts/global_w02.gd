extends RefCounted

# Kubarium / station 02. All coordinates refer to the unchanged atlas.
# Static opaque indexed batches; no process callbacks, lights or collision bodies.
# UV.x is a surface code (stone/metal/glass), UV.y is self-illumination.
const SURFACE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
varying vec3 site;
void vertex() {
    site = VERTEX;
}
void fragment() {
    vec3 ink = COLOR.rgb;
    if (!OUTPUT_IS_SRGB) { ink = pow(ink, vec3(2.2)); }
    float facet = step(1.5,UV.x);
    float steel = step(0.5,UV.x) - facet;
    float rim = 1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0);
    float band = dot(site,vec3(1.31,23.3,1.6));
    float layer = sin(band + 0.62*sin(site.x*3.1-site.z*3.7)) + 0.52*sin(band*2.7);
    float wear = 1.0 + layer*mix(0.055,0.014,max(facet,steel));
    if (UV.x < 0.5) {
        float cut=dot(site,vec3(.143,1.34,.116));
        cut += .34*abs(fract(site.x*.34+site.z*.16)-.5)
             + .18*abs(fract(site.z*.93-site.x*.61)-.5);
        float seam=abs(fract(cut)-.5);
        float mica=1.0-smoothstep(.011,.026+min(.055,fwidth(cut)),seam);
        mica *= .65+.32*sin(dot(site,vec3(2.1,1.3,1.7)));
        ink=ink*(.91+.14*fract(cut+.5)) + mica*vec3(.098,.034,.120);
    }
    ALBEDO = ink*wear;
    METALLIC = steel*0.42;
    ROUGHNESS = 0.86-steel*0.36-facet*0.60;
    EMISSION = ink*UV.y + facet*vec3(0.27,0.19,0.36)*rim*rim*rim;
}
"""

const IRON := Color("202137")
const INSET := Color("121828")
const SLATE := Color("414562")
const TRIM := Color("777b98")
const COPPER := Color("b76744")
const BRASS := Color("df9b53")
const GOLD := Color("ffc779")
const AMBER := Color("ffb554")
const COLD := Color("91e4f2")
const VEIN := Color("cb92ff")
const CHARCOAL := Color("30263e")
const BASALT := Color("483855")
const SHALE := Color("62516e")
const MICA := Color("957e99")
const SIDES := [-1.0, 1.0]
const UP := Vector3.UP
const R := Vector3.RIGHT
const F := Vector3.BACK
const MARK := "CubariumHoist"

var geo := SurfaceTool.new()
var paint := ShaderMaterial.new()
var quality := 0
var triangles := 0
var counts := {}
var material := Vector2.ZERO

static func decorate(parent: Node3D, quality: int) -> void:
    if parent.has_node(MARK): return
    var build = new()
    build.quality = clampi(quality,0,2)
    build._install(parent)

func _install(parent: Node3D) -> void:
    var root := OreFinish.new()
    root.name = MARK
    parent.add_child(root)
    var sh := Shader.new()
    sh.code = SURFACE
    paint.shader = sh
    paint.resource_name = "Cubarium : basalt, copper and amethyst"
    geo.begin(Mesh.PRIMITIVE_TRIANGLES)
    _station()
    _quarry_walls()
    _tracks()
    _commit(root, "Headframe")
    _west_cut()
    _commit(root, "AmethystCut")
    _cargo()
    _ropeway()
    _commit(root, "OreHopper")
    _north()
    _commit(root, "NorthGallery")
    root.bind_seam(parent)
    parent.set_meta("w02_stats", counts)

func _commit(root: Node3D, label: String) -> void:
    if triangles == 0: return
    var node := MeshInstance3D.new()
    node.name = label
    geo.index()
    node.mesh = geo.commit()
    node.material_override = paint
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(node)
    counts[label] = triangles
    geo = SurfaceTool.new()
    geo.begin(Mesh.PRIMITIVE_TRIANGLES)
    triangles = 0

func _tri(a: Vector3,b: Vector3,c: Vector3,ink: Color) -> void:
    geo.set_normal((c-a).cross(b-a).normalized())
    geo.set_uv(material)
    geo.set_color(ink)
    geo.add_vertex(a)
    geo.add_vertex(b)
    geo.add_vertex(c)
    triangles += 1

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color) -> void:
    geo.set_normal((c-a).cross(b-a).normalized())
    geo.set_uv(material)
    geo.set_color(ink)
    geo.add_vertex(a)
    geo.add_vertex(b)
    geo.add_vertex(c)
    geo.add_vertex(a)
    geo.add_vertex(c)
    geo.add_vertex(d)
    triangles += 2

func _prism(p:Vector3,x:Vector3,y:Vector3,z:Vector3,ink:Color,kind:float,shine:float) -> void:
    material = Vector2(kind,shine)
    var a := p-x-y-z
    var b := p+x-y-z
    var c := p+x-y+z
    var d := p-x-y+z
    var h := y*2.0
    _face(a,b,b+h,a+h,ink.darkened(0.07))
    _face(b,c,c+h,b+h,ink)
    _face(c,d,d+h,c+h,ink)
    _face(d,a,a+h,d+h,ink.darkened(0.04))
    _face(a+h,b+h,c+h,d+h,ink.lightened(0.08))
    _face(a,d,c,b,ink.darkened(0.20))

func _box(p:Vector3,size:Vector3,ink:Color,shine:=0.0) -> void:
    _prism(p,R*size.x*0.5,UP*size.y*0.5,F*size.z*0.5,ink,1.0,shine)

func _bar(a:Vector3,b:Vector3,width:float,ink:Color,shine:=0.0,depth:=0.0) -> void:
    var y := (b-a).normalized()
    var x := y.cross(F if absf(y.z)<0.92 else R).normalized()
    var z := x.cross(y)
    _prism((a+b)*0.5,x*width*0.5,(b-a)*0.5,z*(width if depth<=0.0 else depth)*0.5,ink,1.0,shine)

# Plane of the wheel is XY. The open space between spokes stays empty.
func _rim(p:Vector3,rad:float,width:float,thick:float,ink:Color,light:float,n:int) -> void:
    material = Vector2(1.0,light)
    var h := F*thick*0.5
    var r := rad-width
    var a := R
    for i in n:
        var angle := TAU*float(i+1)/n
        var b := Vector3(cos(angle),sin(angle),0)
        _face(p+a*r+h,p+b*r+h,p+b*rad+h,p+a*rad+h,ink)
        _face(p+a*rad-h,p+b*rad-h,p+b*r-h,p+a*r-h,ink.darkened(0.12))
        _face(p+a*rad-h,p+a*rad+h,p+b*rad+h,p+b*rad-h,ink.lightened(0.06))
        _face(p+a*r-h,p+b*r-h,p+b*r+h,p+a*r+h,ink.darkened(0.22))
        a=b

func _sheave(p:Vector3,rad:float,accent:Color) -> void:
    var n := 16 if quality==0 else (20 if quality==1 else 24)
    _rim(p,rad,rad*0.146,rad*0.29,IRON,0.0,n)
    _rim(p+F*rad*0.149,rad*0.965,rad*0.075,rad*0.041,accent,0.23,n)
    if quality==2: _rim(p-F*rad*0.149,rad*0.96,rad*0.06,rad*0.04,accent,0.07,n)
    for i in 4:
        var t := PI*(i+0.5)/4.0
        var d := Vector3(cos(t),sin(t),0)*rad*0.91
        _bar(p-d,p+d,0.088*rad,COPPER,0.0,0.15*rad)
    _box(p,Vector3(.34,.34,.51)*rad,BRASS)
    _box(p+F*rad*0.26,Vector3(.18,.18,.12)*rad,GOLD,0.28)

# Irregular cleaved octagons. Strata taper independently, so the shoulders
# overlap instead of making a wall of equally spaced cubes.
func _stone(base:Vector3,span:Vector3,offset:Vector3,ink:Color,phase:float) -> void:
    material = Vector2.ZERO
    var n := 6 if quality==0 else 8
    var cap := base+UP*span.y+offset
    var aa := Vector3.ZERO
    var bb := Vector3.ZERO
    for j in n+1:
        var i := j%n
        var t := (float(i)+0.43)*TAU/n+phase*0.22
        var unit := Vector3(cos(t)*span.x,0,sin(t)*span.z)*(.548+.045*sin(i*3.4+phase))
        var a := base+unit
        var b := cap+unit*(.83+.14*cos(phase+i*1.52))+UP*(minf(.20,span.y*.13)*sin(t*2.0+phase))
        if j>0:
            var col := ink.lightened(.032+.037*sin(i*1.29+phase))
            _tri(aa,a,b,col.darkened(.13))
            _tri(aa,b,bb,col)
            _tri(cap,bb,b,ink.lightened(.085))
        aa=a
        bb=b

# Hexagonal, asymmetrical, colour-zoned quartz. The darker root enters
# its host rock; a narrow zone and broken termination catch the light.
func _crystal(p:Vector3,axis:Vector3,r:float,k:int) -> void:
    var y := axis.normalized()
    var x := y.cross(F if absf(y.z)<.88 else R).normalized()
    var z := x.cross(y)
    var ink:Color=[Color("7940c9"),Color("9251d4"),Color("563bba"),Color("b655dc")][posmod(k,4)]
    var glint:Color=[Color("f7caff"),Color("dfbaff"),Color("b4ceff"),Color("ffb4f8")][posmod(k,4)]
    var tip := p+axis+x*r*.11-z*r*.20
    var prev_a := Vector3.ZERO
    var prev_b := Vector3.ZERO
    var prev_c := Vector3.ZERO
    for j in 7:
        var i := j%6
        var t := PI*float(i)/3.0+.61*k
        var ray := (x*cos(t)+z*sin(t))*r
        var a := p+ray*.68
        var b := p+axis*(.33+.041*sin(t*2+k))+ray*1.02
        var c := p+axis*(.78+.050*cos(t+k))+ray*.91
        if j>0:
            var v := .12+.14*cos(t*2.0+.43)
            var color := ink.lerp(glint,v)
            material = Vector2(2.0,.07)
            _face(prev_a,a,b,prev_b,color.darkened(.32))
            material.y=.20
            _tri(prev_b,b,c,color)
            _tri(prev_b,c,prev_c,color.lerp(glint,.09))
            material.y=.29
            _tri(prev_c,c,tip,color.lerp(glint,.48+.4*cos(t)))
            if quality==2 and i in [1,4]:
                material.y=.34
                var side := (ray + x*.001).normalized()*r*.009
                _tri(prev_b+side,prev_b.lerp(b,0.065)+side,prev_c+side,glint)
        prev_a=a
        prev_b=b
        prev_c=c

func _fan(p:Vector3,s:float,k:int) -> void:
    _crystal(p,Vector3(.12*sin(k),1.0,.08)*s,s*.17,k)
    _crystal(p+R*s*.08,Vector3(.41,.70,.14)*s,s*.112,k+1)
    _crystal(p-R*s*.06,Vector3(-.31,.53,.19)*s,s*.099,k+2)
    if quality>0:
        _crystal(p+F*s*.04,Vector3(.08,.38,.35)*s,s*.089,k+3)

func _station() -> void:
    # Main slab spans x=±9 at y 3.72..5.40; both steel frames sit on it.
    # The original 02 inscription and openable arch are below these beams.
    for z in [-6.43,-15.58]:
        var out := 1.0 if z> -10.0 else -1.0
        _box(Vector3(0,5.25,z),Vector3(18.14,.28,.46),IRON)
        _box(Vector3(0,5.33,z+.24*out),Vector3(18.1,.056,.06),BRASS)
        for side: float in SIDES:
            var mid := side*6.02
            _box(Vector3(mid,3.83,z),Vector3(5.96,.29,.45),INSET)
            _box(Vector3(mid,3.79,z+.23*out),Vector3(5.92,.086,.055),COPPER)
            for i in 5:
                var a := Vector3((3.1+i*1.16)*side,3.93 if i%2==0 else 5.19,z+.21*out)
                var b := Vector3((4.26+i*1.16)*side,5.19 if i%2==0 else 3.93,z+.21*out)
                _bar(a,b,.136,SLATE,0.0,.143)
                if i%2==0: _box(a,Vector3(.26,.26,.18),BRASS)
            if quality>0:
                for i in 3:
                    var x := (3.53+i*2.11)*side
                    _box(Vector3(x,3.667,z),Vector3(.86,.114,.28),SLATE)
                    _box(Vector3(x,3.604,z+.085*out),Vector3(.65,.068,.151),AMBER,.64)
    # A-frame, bearings, upper deck and twin hauling lines.
    for side: float in SIDES:
        for z in [-8.45,-11.72]:
            var a := Vector3(side*2.9,5.27,z)
            var b := Vector3(side*1.30,9.21,z)
            _box(a+UP*.19,Vector3(.83,.45,.82),IRON)
            _bar(a,b,.41,SLATE,0.0,.49)
            _bar(a+F*.252,b+F*.252,.096,COPPER,0.0,.052)
            _bar(a.lerp(b,.40),Vector3(-side*1.25,9.06,z),.14,IRON)
            _box(b,Vector3(.7,.5,.68),BRASS)
        _bar(Vector3(side*2.8,5.53,-11.72),Vector3(side*1.24,9.05,-8.45),.23,IRON)
        _bar(Vector3(side*2.8,5.53,-8.45),Vector3(side*1.24,9.05,-11.72),.16,COPPER)
        _bar(Vector3(side*1.31,9.14,-8.45),Vector3(side*1.31,9.14,-11.72),.38,SLATE)
        _bar(Vector3(side*1.78,8.93,-7.98),Vector3(side*1.78,5.35,-7.98),.067,INSET)
        _box(Vector3(side*1.78,5.48,-7.98),Vector3(.44,.22,.52),BRASS)
    _box(Vector3(0,5.42,-9.92),Vector3(7,.25,4.95),SLATE)
    _box(Vector3(0,6.99,-8.45),Vector3(4.54,.18,.39),BRASS)
    _box(Vector3(0,8.85,-10.07),Vector3(.6,.58,4.1),INSET)
    for z in [-8.45,-11.72]:
        _box(Vector3(0,8.85,z),Vector3(3.21,.38,.38),SLATE)
    _sheave(Vector3(0,8.84,-7.94),1.84,BRASS)
    _sheave(Vector3(0,8.84,-12.16),1.48,COPPER)
    _box(Vector3(0,6.12,-10.06),Vector3(2.98,1.18,3.42),IRON)
    for i in 5:
        _box(Vector3((i-2)*.546,6.26,-8.332),Vector3(.40,.47,.073),AMBER,.4+.16*cos(i*1.34))
    _box(Vector3(0,6.76,-10.03),Vector3(3.43,.18,3.91),COPPER)
    for i in 4:
        _box(Vector3((i-1.5)*.68,6.27,-11.78),Vector3(.43,.48,.08),AMBER,.31)
    for side: float in SIDES:
        for i in 3:
            _box(Vector3((3.5+i*2.4)*side,5.71,-6.47),Vector3(.076,.77,.08),IRON)
        _box(Vector3(5.92*side,6.05,-6.47),Vector3(4.96,.074,.095),BRASS)
        _box(Vector3(5.92*side,5.72,-6.47),Vector3(4.96,.044,.058),SLATE)
        _stone(Vector3(side*6.15,5.19,-10.5),Vector3(5.3,1.55,5.84),R*side*.77,BASALT,side*1.39)
        _stone(Vector3(side*7.19,6.16,-11.2),Vector3(3.6,1.67,4.6),R*side*.37,SHALE,side*.95)
        _fan(Vector3(side*6.78,7.37,-11.38),2.65 if side<0 else 1.55,1 if side<0 else 3)
        if quality>0: _fan(Vector3(side*5.49,6.19,-8.99),1.67 if side>0 else 1.04,2)
    # Recessed overhead utilities underneath the original slab.
    for z in [-7.40,-14.53]:
        _box(Vector3(0,3.635,z),Vector3(9.2,.22,.21),SLATE)
        for side: float in SIDES:
            var p := Vector3(side*2.85,3.501,z)
            _box(p,Vector3(1.05,.16,.51),INSET)
            _box(p-UP*.095,Vector3(.82,.061,.23),GOLD,.63)
    if quality>0:
        for i in 6:
            var p := Vector3(-3.74+1.47*i,3.83,-8.19-.24*cos(i*1.41))
            _crystal(p, Vector3(.14*sin(i),-.68-.31*cos(i*2.43),.06),.16,i+2)
            _crystal(p+R*.12, Vector3(.18,-.47,-.08),.09,i+1)
    for x in [-4.6,4.6]:
        _box(Vector3(x,3.61,-10.94),Vector3(.39,.30,8.94),IRON)
        _box(Vector3(x,3.451,-10.94),Vector3(.075,.035,8.93),BRASS)
        for z in [-8.0,-11.0,-14.0]:
            _box(Vector3(x,3.395,z),Vector3(.39,.14,1.35),SLATE)
            _box(Vector3(x,3.306,z),Vector3(.26,.052,.96),AMBER,.85)

func _quarry_walls() -> void:
    # The original side wall collider runs from 9.11 to 11.61.
    # Its two walk-through openings, z=4 and z=-11, are left untouched.
    for side: float in SIDES:
        for i in 5:
            var z: float = [-7.9,-4.9,-1.92,1.02,7.12][i]
            var p := Vector3(9.78*side,-.13,z)
            var h := 2.45+1.07*cos(i*1.65+side*.96)
            _stone(p,Vector3(1.43,h,2.88),R*side*.08,BASALT,i*.76)
            _stone(p+UP*(h*.81)+R*side*.21,Vector3(1.55,1.20+.33*sin(i),2.28),R*side*.32,SHALE,i*.96)
            if i%2==0:
                _fan(p+R*side*.48+UP*(h*.81+.84+.33*sin(i)),1.35+.43*sin(i+side),i+2)
            if quality>0:
                _crystal(p+UP*.88, Vector3(-side*.96,.88,.33),.17,i+2)
        for z in [4.0, -11.0]:
            for s: float in SIDES:
                var p := Vector3(side*10.36,2.94,z+1.12*s)
                _bar(p,p+Vector3(0,.64,-s*.55),.21,IRON)
                _box(p,Vector3(.64,.32,.52),COPPER)
            _box(Vector3(side*10.36,3.55,z),Vector3(.6,.19,1.51),SLATE)
            _box(Vector3(side*10.36,3.48,z),Vector3(.7,.25,.64),GOLD,.48)

func _tracks() -> void:
    # Existing cross-track: [-8.35,4.75] at z=4. Both gaps formerly
    # terminated before the passages. Keep the deck below the player's foot.
    for e: Vector2 in [Vector2(-16.64,-8.35),Vector2(4.75,18.3)]:
        var l := e.y-e.x
        var p := Vector3((e.x+e.y)*.5,0,4)
        _box(p+UP*.009,Vector3(l,.016,1.68),CHARCOAL)
        var n := ceili(l/.65)
        for i in n:
            var a := p+R*((float(i)+.5)*l/n-l*.5)
            _box(a+UP*.025,Vector3(.174,.041,1.47),BASALT if i%2==0 else SHALE)
        for s: float in SIDES:
            _box(p+UP*.043+F*(s*.56),Vector3(l,.045,.089),TRIM)
            _box(p+UP*.068+F*(s*.56),Vector3(l,.014,.042),GOLD)
    # End stop on the cut-side siding. The work apron stays unobstructed.
    _box(Vector3(-16.59,.117,4.0),Vector3(.19,.21,1.57),IRON)
    for side: float in SIDES:
        _box(Vector3(-16.48,.135,4.0+.56*side),Vector3(.10,.12,.17),BRASS)
        for i in 4:
            var p := Vector3(side*(4.4+i*3.31),.016,4.87)
            _box(p,Vector3(.92,.032,.17),IRON)
            _box(p+UP*.021,Vector3(.69,.018,.081),BRASS,.26)

func _west_cut() -> void:
    # Accretions behind the four existing terraces; the large cluster grows
    # diagonally from the cut rather than standing above the playable apron.
    for i in 6:
        var p := Vector3(-22.43, -.17, 3.48-i*1.65)
        var h := 2.80+2.68*sin(float(i)*.56)
        _stone(p,Vector3(2.19,h,2.38),Vector3(-.26,0,.1),BASALT,i*.75)
        _stone(p+UP*(h*.84),Vector3(2.37,1.27,1.81),Vector3(-.36,0,-.21),SHALE,i*.96)
        if i%2==1:
            _fan(p+UP*(h*.84+.77)-R*.28,1.85+1.05*sin(i*.88),i)
    _stone(Vector3(-20.62,-.08,-1.65),Vector3(3.47,3.84,2.23),Vector3(-.29,0,.12),CHARCOAL,.7)
    _crystal(Vector3(-20.83,3.02,-1.58),Vector3(.76,4.98,-.38),.83,1)
    _crystal(Vector3(-20.82,2.84,-1.71),Vector3(-1.26,3.93,-.62),.57,2)
    _crystal(Vector3(-20.59,2.91,-1.46),Vector3(2.24,2.78,-.52),.49,3)
    _fan(Vector3(-20.31,2.96,-1.12),2.87,2)
    if quality>0:
        _fan(Vector3(-21.86,1.03,-.87),2.28,1)
        _fan(Vector3(-19.89,1.15,-.72),1.37,0)
    _box(Vector3(-19.1,.16,2.812),Vector3(5.96,.14,.037),INSET)
    for i in 6:
        _box(Vector3(-21.63+i*1.01,.165,2.84),Vector3(.69,.049,.024),VEIN,.57)

func _cargo() -> void:
    # A rim corner at (19.48,2.70,-1.46) masks the old hook. Sheath the
    # protrusion in the ore hopper; cantilever the head *above* the cart.
    # Both original load-bearing columns remain the only physical supports.
    var x := 19.2
    for side: float in SIDES:
        var p := Vector3(x+2.35*side,3.65,-1.3)
        _bar(p,p+Vector3(0,.35,2.70),.26,SLATE)
        _bar(p-UP*1.51,p+Vector3(0,.32,2.48),.17,COPPER)
        _box(p+F*.28,Vector3(.58,.46,.184),BRASS)
        _box(p+Vector3(0,-1.68,.22),Vector3(.58,.14,.34),IRON)
        _box(p+Vector3(0,-1.68,.43),Vector3(.42,.075,.09),AMBER,.58)
    var head := Vector3(x,4.02,1.22)
    _box(head,Vector3(5.20,.44,.49),IRON)
    _box(head+UP*.23,Vector3(5.49,.082,.61),BRASS)
    _box(head+F*.25,Vector3(5.01,.27,.055),COPPER)
    for i in 11:
        var a := head+Vector3(-2.28+i*.447,-.123,.295)
        _bar(a,a+Vector3(.14,.244,0),.128,GOLD,.27,.044)
    # Symmetric flanges on the steplike rock, narrowing towards the outlet.
    _box(Vector3(19.51,3.05,-.10),Vector3(3.30,3.15,.42),SLATE)
    _box(Vector3(19.51,3.65,.134),Vector3(3.04,1.59,.07),IRON)
    _box(Vector3(19.51,4.66,-1.18),Vector3(3.67,.18,2.93),COPPER)
    _box(Vector3(19.51,4.71,.31),Vector3(3.66,.08,.08),GOLD,.08)
    for side: float in SIDES:
        var p := Vector3(19.51+1.62*side,4.57,.14)
        _box(p-UP*1.02,Vector3(.126,2.11,.16),TRIM)
        _bar(p-UP*2.08,Vector3(19.51+.46*side,1.46,.21),.15,BRASS)
        _box(Vector3(19.51+.65*side,2.61,.21),Vector3(.80,.10,.045),AMBER,.48)
        _box(Vector3(19.51+1.63*side,3.04,-.99),Vector3(.127,3.17,2.42),IRON)
    for i in 6:
        _box(Vector3(18.31+i*.487,3.67,.20),Vector3(.19,1.24,.088),SLATE)
    _box(Vector3(19.51,1.52,.17),Vector3(1.15,.31,.32),INSET)
    for i in 5:
        _box(Vector3(19.09+i*.21,1.46,.34),Vector3(.065,.19,.09),COPPER)
    # Cart, reinforced loading yoke, hoist on two taut cables.
    _box(Vector3(17.76,3.85,1.19),Vector3(1.1,.54,.79),COPPER)
    _box(Vector3(17.76,3.72,1.61),Vector3(.85,.21,.08),INSET)
    _box(Vector3(17.76,3.71,1.66),Vector3(.57,.084,.06),COLD,.70)
    for side: float in SIDES:
        _box(Vector3(17.76+side*.37,2.83,1.18),Vector3(.046,1.67,.046),INSET)
        _bar(Vector3(17.76+side*.37,2.06,1.18),Vector3(17.76+side*.80,1.77,1.18),.085,BRASS)
        _box(Vector3(17.76+side*.80,1.825,1.18),Vector3(.109,.192,.15),IRON)
    _box(Vector3(17.76,2.05,1.18),Vector3(.92,.182,.28),SLATE)
    _box(Vector3(17.76,.66,1.86),Vector3(1.94,.085,.081),BRASS)
    _box(Vector3(17.76,.254,1.91),Vector3(1.48,.078,.11),SLATE)
    for i in 4:
        _box(Vector3(17.03+i*.49,.48,1.898),Vector3(.075,.401,.064),COPPER)
    if quality>0:
        for i in 4:
            _stone(Vector3(18.35+.73*i,4.62,-.73),Vector3(.92,.53+.14*cos(i*2),1.13),R*.07,BASALT,i*.29)
        _fan(Vector3(19.83,4.84,-.81),1.37,1)
    # The right-hand leg of the running line is offset from the cart.
    for s: float in SIDES:
        _box(Vector3(17.76+s*.89,.027,1.28),Vector3(.097,.05,2.37),TRIM)

func _north() -> void:
    # Two cleaved banks frame the rift, leaving the diamond to the east
    # and its plinth unobstructed. All of these masses sit beyond the rails.
    for i in 8:
        var p := Vector3(-13.61+i*1.48,-.28,-28.35+.34*sin(i*.91))
        var h := 2.34+2.43*absf(sin(i*.81+.72))
        var shift := Vector3(.28*sin(i),0,-.15)
        _stone(p,Vector3(2.49,h,2.39),shift,BASALT,.44*i)
        _stone(p+UP*h*.83,Vector3(2.41,1.23,1.95),shift,SHALE,.69*i)
        if i in [1,3,6]: _fan(p+UP*(h*.83+.85),1.54+.34*i,i+1)
    _crystal(Vector3(-8.99,1.74,-27.28),Vector3(-2.15,3.19,.47),.61,1)
    _crystal(Vector3(-8.02,1.82,-27.42),Vector3(1.42,3.99,.64),.71,2)
    if quality>0:
        for i in 4:
            _fan(Vector3(-11.55+1.9*i,.68,-26.37),1.12+.31*sin(i),i)
    # Tunnel was freestanding. Place layered bedrock over the old setts;
    # anchor the formerly floating rail noses to a shallow, tapered roadbed.
    var center := Vector3(9.1,0,-24.6)
    for side: float in SIDES:
        for i in 3:
            var p := center+Vector3(side*(2.62+.23*i),-.22,-1.41-i*1.33)
            var h := 2.01+.7*i+.42*sin(side+i)
            _stone(p,Vector3(1.78,h,2.12),R*side*.19,CHARCOAL,i*.72)
            _stone(p+UP*(h*.71),Vector3(1.74,1.34,2.06),R*side*.24,SHALE,.71*i)
        var a := center+Vector3(side*1.47,2.06,-.83)
        _bar(a,a+Vector3(-side*.67,.68,0),.19,COPPER)
        _box(a,Vector3(.4,.26,.27),SLATE)
        _box(a+F*.154,Vector3(.26,.084,.065),AMBER,.72)
    _stone(center+Vector3(0,2.96,-2.62),Vector3(6.3,1.43,3.47),Vector3(-.29,0,-.49),BASALT,.33)
    _stone(center+Vector3(-.8,3.64,-3.15),Vector3(4.24,1.52,2.81),Vector3(-.34,0,-.41),SHALE,1.42)
    _fan(center+Vector3(-1.46,4.62,-3.37),1.85,2)
    _box(center+Vector3(0,3.04,-.91),Vector3(3.92,.38,.32),IRON)
    _box(center+Vector3(0,3.19,-.68),Vector3(4.12,.071,.29),BRASS)
    _box(center+Vector3(0,2.853,-.77),Vector3(1.54,.122,.21),AMBER,.68)
    for z in [-1.40,-2.59,-3.45]:
        _box(center+Vector3(0,2.34,z),Vector3(.72,.12,.28),AMBER,.51)
    _box(center+Vector3(0,.046,.83),Vector3(2.26,.152,2.26),CHARCOAL)
    _prism(center+Vector3(0,.035,2.47),R*1.13,Vector3(0,.042,.0051),Vector3(0,-.062,.53),SHALE,0.0,0.0)
    for side: float in SIDES:
        var p := center+R*(side*.56)+F*1.94+UP*.164
        _bar(p,p+Vector3(0,-.115,1.08),.068,GOLD)
    for i in 8:
        var p := center+Vector3(0,.019,3.16+.63*i)
        _box(p,Vector3(1.53,.042,.159),BASALT)
    for side: float in SIDES:
        _box(center+Vector3(.56*side,.052,5.4),Vector3(.083,.047,4.8),BRASS)
    # Low chips at both margins of the bore. Never place debris on the path.
    if quality==2:
        for side: float in SIDES:
            for i in 7:
                var p := center+Vector3(side*(2.33+.61*cos(i*1.57)),-.05,-.49+.51*i)
                _stone(p,Vector3(.31+.2*cos(i),.21+.095*sin(i),.38),R*.05,SHALE,i)

# The breakable wall is regenerated by Expedition on every mined block.
# Attach exclusively to its managed container. No copied wall and no overlays:
# changing one material leaves its current mesh, metadata and collision intact.
class OreFinish extends Node3D:
    const ROCK := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 n;
void vertex() {
    p=VERTEX;
    n=abs(NORMAL);
}
float hash_ore(vec2 u) {
    vec3 q=fract(u.xyx*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float stone_noise(vec2 coord) {
    vec2 i=floor(coord);
    vec2 f=fract(coord);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash_ore(i),hash_ore(i+vec2(1,0)),f.x),
               mix(hash_ore(i+vec2(0,1)),hash_ore(i+vec2(1)),f.x),f.y);
}
float broken(float x) {
    float i=floor(x);
    return mix(hash_ore(vec2(i,6.1)),hash_ore(vec2(i+1.0,6.1)),fract(x));
}
void fragment() {
    vec2 uv=vec2(mix(p.x,p.z,n.x)+.5,mix(p.y,p.z+.5,n.y));
    vec2 d=min(fract(uv),1.0-fract(uv));
    float edge=min(d.x,d.y);
    float aa=clamp(fwidth(uv.x)+fwidth(uv.y),.002,.08);
    float join=smoothstep(.004,.015+aa,edge);
    float bevel=1.0-smoothstep(.012,.029+aa,edge);
    float broad=stone_noise(uv*vec2(4.0,6.0));
    float chip=stone_noise(uv*vec2(20.0,44.0));
    float stripe=sin(uv.y*64.0+uv.x*4.4+broad*4.8);
    float seed=hash_ore(floor(uv));
    float path=.21+1.28*broken(uv.x*1.42+.4)+.24*broken(uv.x*5.9);
    float seam_a=uv.y-path+.096*(broad-.5)+.038*(chip-.5);
    float spur=fract(uv.x*.62+.3)-.5;
    float seam_b=seam_a+spur*1.59+.24*(broad-.5);
    float width=.022+.071*seed+.018*stripe;
    float dst=min(abs(seam_a),abs(seam_b)*3.95+abs(spur)*.134);
    float ore=1.0-smoothstep(width*.33,width+aa,dst);
    float glaze=(1.0-smoothstep(.035,.18+aa,dst))*(.44+chip*.56);
    vec3 rock=mix(vec3(.17,.14,.23),COLOR.rgb,.40+.24*seed);
    float facets=floor((broad*.86+chip*.35)*7.0)/7.0;
    rock*=(.52+.63*facets+.16*chip+.062*stripe);
    rock+=vec3(.10,.058,.079)*smoothstep(.72,.86,chip);
    vec3 crystal=mix(vec3(.45,.22,.93),vec3(.99,.71,1.0),smoothstep(.15,.80,chip));
    float pyrite=smoothstep(.854,.906,chip)*smoothstep(.59,.77,broad);
    rock=mix(rock,vec3(.94,.61,.23),pyrite*.91);
    vec3 body=mix(rock,crystal,.40*glaze+.51*ore);
    body=mix(body,vec3(.85,.62,.94),bevel*.39)*mix(.39,1.0,join);
    if (!OUTPUT_IS_SRGB) { body=pow(body,vec3(2.2)); crystal=pow(crystal,vec3(2.2)); }
    ALBEDO=body;
    EMISSION=(crystal*(ore*.46+glaze*.08)+rock*pyrite*.29)*join;
    ROUGHNESS=max(.18,.84-ore*.56-glaze*.10-pyrite*.45);
    SPECULAR=.27+.43*ore;
}
"""
    var seam: Node3D
    var coating: ShaderMaterial
    var previous: Material

    func bind_seam(layer: Node3D) -> void:
        # The release aggregator gives us a world-local child, while an
        # isolated preview may supply the world root directly.
        var level: Node = layer.get_parent() if layer.name==&"GlobalWorldVisuals" else layer
        if not is_instance_valid(level): return
        var game := level.get_parent()
        if game==null: return
        var expedition := game.get("world") as RefCounted
        if not is_instance_valid(expedition) or not expedition.has_method("voxel_mesh"): return
        seam = expedition.get("rocks") as Node3D
        if not is_instance_valid(seam) or seam.get_parent()!=level: return
        var sh := Shader.new()
        sh.code = ROCK
        coating = ShaderMaterial.new()
        coating.shader = sh
        coating.resource_name = "Kubarium : mineable amethyst"
        seam.child_entered_tree.connect(_coat)
        for part in seam.get_children(): _coat(part)

    func _coat(part:Node) -> void:
        var wall := part as MeshInstance3D
        if wall==null or not wall.mesh is ArrayMesh: return
        var box := wall.get_aabb()
        if not AABB(Vector3(-3.501,-.001,-9.501),Vector3(7.002,2.002,1.002)).encloses(box): return
        if wall.material_override == coating: return
        previous = wall.material_override
        wall.material_override = coating

    func _exit_tree() -> void:
        if not is_instance_valid(seam): return
        if seam.child_entered_tree.is_connected(_coat): seam.child_entered_tree.disconnect(_coat)
        for part in seam.get_children():
            if part is MeshInstance3D and part.material_override == coating: part.material_override=previous

# The west face supplies the lift; the inclined line discharges over the
# east hopper. Single loaded bucket on a sagged cable, no simulation or lights.
func _ropeway() -> void:
    var hub := Vector3(19.51,6.49,-.80)
    for s:float in SIDES:
        _bar(hub-F*.25,Vector3(19.51+1.29*s,4.55,-1.05),.19,IRON)
        _bar(hub-F*.25,Vector3(19.51+1.00*s,4.55,-2.36),.13,COPPER)
    _box(hub-F*.25,Vector3(.34,.34,.69),SLATE)
    _rim(hub,.55,.13,.24,BRASS,.08,12)
    _bar(hub-UP*.46,hub+UP*.46,.083,SLATE)
    _bar(hub-R*.46,hub+R*.46,.092,SLATE)
    _box(hub+F*.12,Vector3(.18,.18,.12),GOLD,.14)
    var a := Vector3(.52,10.56,-7.94)
    var b := hub+Vector3(.03,.52,0)
    var riding := Vector3.ZERO
    var prev := a
    for i in range(1,7):
        var t := float(i)/6.0
        var next := a.lerp(b,t)-UP*(t*(1.0-t)*3.9)
        _bar(prev,next,.052,INSET)
        if i==3: riding=next
        prev=next
    _box(riding,Vector3(.72,.18,.34),IRON)
    _box(riding+F*.164, Vector3(.46,.13,.08),BRASS)
    for s:float in SIDES:
        _bar(riding+R*.22*s,riding-UP*.87+R*.59*s,.067,SLATE)
    var p := riding-UP*1.13
    _box(p,Vector3(1.33,.57,.88),IRON)
    _box(p+UP*.27,Vector3(1.5,.115,.99),BRASS)
    _box(p-UP*.26,Vector3(1.25,.072,.85),COPPER)
    _box(p+F*.45,Vector3(.84,.112,.055),AMBER,.61)
    if quality>0:
        _crystal(p+UP*.13,Vector3(.11,.64,0),.142,1)
        _crystal(p+UP*.14-R*.139,Vector3(-.14,.42,.09),.095,2)
