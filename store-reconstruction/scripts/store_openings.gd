extends RefCounted

# Visible joinery only. Cabinet scale and spacing follow shop_wall_finish.gd.
# The static trim is separate from the two *existing* animated entrance leaves.
const OAK = preload("res://portal_surfaces/shelf_wood.tres")
const JADE := Color("244a43")
const DEEP := Color("16332f")
const EDGE := Color("3c6054")
const SEAL := Color("14201d")
const BRASS := Color("ca9959")
const HONEY := Color("e4b976")
const BRONZE := Color("93633a")
const IVORY := Color("e9dbc0")
const WALNUT := Color("543323")
const TIMBER := Color(.95,.72,.48)
const SHADOW := Color(.65,.39,.23)

# A narrow warm reflection of the real two rows of overhead strips. No probe,
# screen/depth copy, sampler, TIME animation, secondary view or per-frame CPU.
# The original translucent box is the sole glass surface for each opening.
const CLEAR_GLASS := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
float strip(vec2 p) {
    vec2 d = abs(vec2(mod(p.x+0.02,3.0)-1.5,p.y-3.04));
    return (1.0-smoothstep(0.52,0.64,d.x))*(1.0-smoothstep(0.022,0.09,d.y));
}
void fragment() {
    vec3 ray = normalize(wp - CAMERA_POSITION_WORLD);
    float edge = 1.0-abs(ray.z);
    vec2 slope = ray.xy/max(0.25,abs(ray.z));
    float warm = strip(wp.xy + slope*1.48)+0.62*strip(wp.xy+slope*4.52);
    ALBEDO = mix(vec3(0.55,0.75,0.78),vec3(1.0,0.88,0.65),warm);
    ALPHA = 0.045 + 0.22*edge*edge + 0.20*warm;
}
"""
static var _glass: ShaderMaterial
static var _paint: StandardMaterial3D
static var _wood: StandardMaterial3D
static var _metal: StandardMaterial3D

static func _materials() -> void:
    if _paint != null:
        return
    _glass = ShaderMaterial.new()
    _glass.shader = Shader.new()
    _glass.shader.code = CLEAR_GLASS
    _paint = StandardMaterial3D.new()
    _paint.vertex_color_use_as_albedo = true
    _paint.vertex_color_is_srgb = true
    _paint.roughness = .52
    _metal = _paint.duplicate() as StandardMaterial3D
    _metal.metallic = .40
    _metal.roughness = .32
    _wood = OAK.duplicate() as StandardMaterial3D
    _wood.vertex_color_use_as_albedo = true
    _wood.vertex_color_is_srgb = true
    _wood.uv1_scale = Vector3(.43,2.4,.74)

# One draw per group; no transient scene nodes per bead/stud.
class Run:
    var positions: Array[Transform3D] = []
    var colours: Array[Color] = []
    func put(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,angle:=0.0,tilt:=0.0) -> void:
        positions.append(Transform3D(Basis.from_euler(Vector3(tilt,0,angle)).scaled_local(Vector3(w,h,d)), Vector3(x,y,z)))
        colours.append(c)
    func commit(parent:Node3D,title:String,mesh:Mesh,mat:Material) -> void:
        if positions.is_empty(): return
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = mesh
        mm.use_colors = true
        mm.instance_count = positions.size()
        for i in positions.size():
            mm.set_instance_transform(i,positions[i])
            mm.set_instance_color(i,colours[i])
        var body := MultiMeshInstance3D.new()
        body.name = title
        body.multimesh = mm
        body.material_override = mat
        body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(body)

static func apply(app, level:Node3D, shop, q:int) -> void:
    if shop == null or not is_instance_valid(level) or level.has_node("StoreOpenings"):
        return
    if not is_instance_valid(shop.open_sign) or shop.entrance.size() != 2:
        return
    _materials()
    var right:float = app.g.right()
    var assembly := Node3D.new()
    assembly.name = "StoreOpenings"
    level.add_child(assembly)
    var paint := Run.new()
    var wood := Run.new()
    var metal := Run.new()
    _clear_bays(shop, right)
    _windows(-2.927,-1.03,paint,wood,metal,q)
    _windows(1.03,right-.091,paint,wood,metal,q)
    _doorway(paint,wood,metal)
    _receiving(paint,wood,metal)
    var block:Mesh = app.a.shape("box")
    paint.commit(assembly,"EnamelReveals",block,_paint)
    wood.commit(assembly,"OakStools",block,_wood)
    metal.commit(assembly,"GlazingBeads",block,_metal)
    for i in 2:
        _leaf(app.a,shop.entrance[i],-1 if i==0 else 1)

static func _clear_bays(shop, right:float) -> void:
    # wall-window.glb represents one small window. On later shop stages its
    # two opaque wings were stretched across a 14 metre opening. Keep the
    # existing wainscot, mullion grid and full-width glass box; retire just
    # that overlapping prefab. Changes are per instance, not shared assets.
    var shell:Node3D = shop.open_sign.get_parent()
    var prefab := []
    if shop.a.lib.models.has("shop/wall-window"):
        for part in shop.a.lib.models["shop/wall-window"].parts:
            prefab.append(part[0])
    var surround := []
    if shop.a.lib.models.has("shop/wall-door-rotate"):
        for part in shop.a.lib.models["shop/wall-door-rotate"].parts:
            surround.append(part[0])
    # Bring the existing label and its engraved plate *ahead* of the two new
    # raised jambs. Label text and the real switch trigger remain authoritative.
    shop.open_sign.position.z = 2.737
    var pitch := (right - 1.121) / maxi(1,roundi((right - 1.121)/1.18))
    for node in shell.get_children():
        if node is MeshInstance3D:
            if node.position.z < 3.03 or node.position.z > 3.20: continue
            if surround.has(node.mesh):
                node.material_override = shop.a.mat("1c3933")
            elif prefab.has(node.mesh):
                node.hide()
            elif is_equal_approx(node.position.z,3.048) and is_equal_approx(node.position.y,1.54) and is_equal_approx(node.scale.y,2.82) and is_equal_approx(node.scale.z,.065):
                node.material_override = _glass
                node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        elif node is MultiMeshInstance3D and node.material_override == shop.a.mat("33495b"):
            # Only the legacy 2.30 m glazing posts: centre their painted backs
            # on the precise mullion grid. The batch also holds other fixtures.
            var mm:MultiMesh = node.multimesh
            for i in mm.instance_count:
                var t := mm.get_instance_transform(i)
                var p := t.origin
                if p.x < 1.03 or not is_equal_approx(p.z,3.) or not is_equal_approx(p.y,1.52): continue
                if not t.basis.get_scale().is_equal_approx(Vector3(.066,3.,.13)): continue
                t.origin.x = 1.03 + pitch * round((p.x-1.03)/pitch)
                mm.set_instance_transform(i,t)

static func _windows(left:float,right:float,p:Run,w:Run,m:Run,q:int) -> void:
    var width := right-left
    var cx := (left+right)*.5
    var bays := maxi(1,roundi(width/1.18))
    var pitch := width/bays
    # Return the sill to the glass and step its rounded-looking lip into the room.
    p.put(cx,.688,2.86,width,.048,.091,DEEP)
    w.put(cx,.754,2.928,width+.016,.052,.289,TIMBER)
    w.put(cx,.739,2.781,width+.018,.025,.026,SHADOW)
    m.put(cx,.751,2.769,width+.018,.009,.009,BRASS)
    p.put(cx,.786,2.993,width,.016,.051,SEAL)
    p.put(cx,2.407,2.948,width,.075,.174,JADE)
    p.put(cx,2.451,2.912,width,.032,.222,DEEP)
    w.put(cx,2.407,2.857,width,.041,.046,TIMBER)
    m.put(cx,2.386,2.842,width,.012,.02,HONEY)
    # Continuous shadow under the pelmet, rather than a strip of sky between
    # the trim and the transom when the player looks up from underneath.
    p.put(cx,2.604,2.969,width,.325,.227,DEEP)
    p.put(cx,2.876,2.936,width,.098,.175,JADE)
    w.put(cx,2.883,2.837,width,.029,.052,TIMBER)
    # An opaque back to the existing interior green panels, behind the sill.
    p.put(cx,.383,3.087,width,.748,.073,DEEP)
    for i in range(bays+1):
        var x := left+i*pitch
        p.put(x,1.574,3.037,.122,1.684,.199,DEEP)
        p.put(x,1.572,2.914,.143,1.582,.080,JADE)
        p.put(x,1.568,2.871,.087,1.567,.016,EDGE)
        w.put(x,1.575,2.857,.057,1.592,.023,TIMBER)
        m.put(x,1.574,2.843,.011,1.501,.008,BRASS)
        for side in [-1,1]:
            p.put(x+.078*side,1.577,2.993,.014,1.565,.063,SEAL)
        for y in [.82,2.326]:
            p.put(x,y,2.869,.15,.082,.086,DEEP)
            m.put(x,y,2.824,.121,.02,.014,BRASS)
        if i < bays:
            var xc := x + pitch*.5
            # Corner splines inlaid into the reveal, below the valance.
            for side in [-1,1]:
                m.put(xc+side*(pitch*.5-.125),2.319,2.888,.014,.157,.028,BRASS,side*PI*.25)
            if q>0:
                for side in [-1,1]:
                    m.put(xc+side*(pitch*.5-.117),.817,3.012,.041,.041,.018,BRASS,PI*.25)
    # One low ivory twin socket per run, mounted on an existing recessed panel.
    var panels := maxi(1,roundi(width/1.26))
    var outlet_x := (right-width*.5/panels) if left>0 else (left+width*.5/panels)
    p.put(outlet_x,.36,2.863,.186,.111,.038,DEEP)
    p.put(outlet_x,.36,2.839,.172,.095,.013,IVORY)
    for side in [-1,1]:
        var x:float = outlet_x+.04*side
        p.put(x,.36,2.831,.066,.066,.008,Color("c2b297"))
        for dx in [-.013,.013]:
            p.put(x+dx,.36,2.825,.009,.012,.006,SEAL)

static func _doorway(p:Run,w:Run,m:Run) -> void:
    for s in [-1,1]:
        var x:float = s*.957
        p.put(x,1.421,2.878,.16,2.842,.102,DEEP)
        w.put(x,1.428,2.821,.096,2.772,.024,TIMBER)
        p.put(x,1.452,2.803,.064,2.656,.018,JADE)
        m.put(x,1.458,2.789,.013,2.592,.013,HONEY)
        for y in [.101,2.757]:
            p.put(x,y,2.848,.19,.171,.153,JADE)
            m.put(x,y,2.769,.171,.029,.012,BRASS)
    p.put(0,2.818,2.88,1.79,.179,.213,DEEP)
    w.put(0,2.815,2.771,1.8,.086,.038,TIMBER)
    m.put(0,2.766,2.753,1.803,.014,.019,HONEY)
    p.put(0,2.732,2.926,1.766,.054,.126,SEAL)
    # Fixed switch plate, not a second sign: original live label stays in front.
    var x := 1.216
    p.put(x,1.58,2.814,.649,.277,.111,DEEP)
    p.put(x,1.58,2.755,.663,.291,.019,JADE)
    for side in [-1,1]:
        m.put(x,1.58+side*.138,2.744,.663,.016,.018,BRASS)
        m.put(x+side*.324,1.58,2.744,.015,.261,.018,BRASS)
        m.put(x+side*.297,1.58,2.741,.016,.016,.015,HONEY,PI*.25)

static func _leaf(a,leaf:Node3D,side:int) -> void:
    # Both leaves slide INSIDE the storefront. Nothing on the glass is parented
    # to the room, and no new hardware is used as an interaction target.
    for obj in leaf.get_children():
        if not obj is MeshInstance3D: continue
        if obj.scale.is_equal_approx(Vector3(.91,2.66,.036)):
            obj.material_override = _glass
        elif obj.scale.is_equal_approx(Vector3(.065,2.72,.07)) or obj.scale.is_equal_approx(Vector3(.89,.065,.09)):
            obj.material_override = a.mat("234038")
    var trim := Run.new()
    var brass := Run.new()
    for x in [-.43,.43]:
        trim.put(x,1.36,-.04,.052,2.699,.015,JADE)
        trim.put(x,1.36,-.051,.012,2.683,.009,BRASS)
    for y in [.102,2.645]:
        trim.put(0,y,-.021,.81,.122,.054,DEEP)
        trim.put(0,y,-.051,.796,.064,.012,JADE)
        trim.put(0,y,-.059,.781,.013,.008,BRASS)
    # The pressure bar is retained as a walnut rail with two brass clamps.
    trim.put(0,1.08,-.075,.835,.051,.035,WALNUT)
    trim.put(0,1.095,-.096,.834,.009,.01,BRONZE)
    for x in [-.365,.365]:
        trim.put(x,1.08,-.094,.045,.068,.025,BRASS)
    var handle := -side*.316
    for y in [.928,1.338]:
        brass.put(handle,y,-.028,.079,.03,.079,BRONZE,0.,PI*.5)
        brass.put(handle,y,-.046,.055,.016,.055,HONEY,0.,PI*.5)
        brass.put(handle,y,-.095,.030,.107,.030,BRASS,0.,PI*.5)
        brass.put(handle,y,-.144,.049,.048,.049,HONEY)
    brass.put(handle,1.133,-.144,.034,.366,.034,BRASS)
    brass.put(handle,1.133,-.144,.037,.24,.037,WALNUT)
    trim.commit(leaf,"SlidingEnamel",a.shape("box"),_paint)
    brass.commit(leaf,"PullHandle",a.shape("tube"),_metal)

static func _receiving(p:Run,w:Run,m:Run) -> void:
    # This is the always-open stock opening only. The concealed slider, its
    # shelves, activators and jambs remain under the original scripts.
    const C := 2.085
    for side in [-1,1]:
        var x:float = C+side*.592
        p.put(x,1.171,-3.04,.074,2.342,.183,DEEP)
        w.put(x,1.194,-2.841,.092,2.325,.043,TIMBER)
        p.put(x,1.2,-2.814,.042,2.307,.016,JADE)
        m.put(x,1.208,-2.803,.011,2.194,.01,BRASS)
        for y in [.121,2.277]:
            p.put(x,y,-2.839,.131,.153,.092,JADE)
            m.put(x,y,-2.787,.129,.022,.018,BRASS)
    p.put(C,2.397,-3.035,1.15,.095,.218,DEEP)
    w.put(C,2.428,-2.837,1.346,.082,.057,TIMBER)
    m.put(C,2.388,-2.802,1.33,.012,.022,BRASS)
    p.put(C,2.481,-2.846,1.387,.04,.095,DEEP)
    # Frame the existing live 'СКЛАД' plaque, keeping text uncovered.
    for sign in [-1,1]:
        m.put(C,2.65+.08*sign,-2.895,.634,.011,.016,BRASS)
        m.put(C+.31*sign,2.65,-2.895,.014,.15,.016,BRASS)
