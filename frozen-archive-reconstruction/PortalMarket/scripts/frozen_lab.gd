extends Node3D

## Station / thermal bench. Everything here is local to world 5. The hand-built
## pressings, curved ducts, glass, lettering and baked lighting are one lazy
## asset; no shared texture, cached scenes, lights or game-state dependencies.
const LAB := "FrozenLab"
const MODEL := "res://scripts/frozen_lab_art.bin"
const THAW := Vector3(-15, 1.24, -3.90)
const DISPATCH := Vector3(-11.49, 1.20, -.18)
const ANCHOR := Vector3(-15, 0, 0)
const MODES := ["idle", "loaded", "heating", "ready"]

# UV.x groups surfaces into enamel, machined steel, rubber, oak, LEDs,
# polished crystal, heater coils, lamp diffusers, indicator arc, deck and
# cloth. The vertex paint includes the room's authored bounce and occlusion.
const FINISH := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D bounce : repeat_disable, filter_linear_mipmap;
uniform bool close_grip = true;
uniform float state = 0.0;
uniform float progress = 0.0;
varying vec2 plate;
varying vec3 room;
void vertex() {
    room=VERTEX;
    vec3 n=abs(NORMAL);
    plate = n.y>max(n.x,n.z) ? VERTEX.xz : (n.x>n.z ? VERTEX.zy : VERTEX.xy);
}
void fragment() {
    float tag=UV.x;
    vec3 c=COLOR.rgb;
    vec2 g=texture(patina,plate*vec2(.90,1.4)).rg-.50;
    float rim=1.0-max(0.0,dot(NORMAL,VIEW));
    float glow=.24;
    float rough=.43;
    float metal=.12;
    c*=1.0+g.r*.14+g.g*.061;
    if(tag<.5) {
        rough=.42-.21*g.r+.18*g.g;
    } else if(tag<1.5) {
        rough=.32+.27*g.g;
        metal=.56;
        glow=.33;
        c*=1.0+g.g*.45;
    } else if(tag<2.5) {
        metal=.015;
        rough=.84;
    } else if(tag<3.5) {
        metal=.032;
        rough=.67;
        c*=1.0+.41*g.r+.36*g.g+.048*sin(plate.y*103.0+g.r*8.0);
    } else if(tag<4.5) {
        glow=.86;
    } else if(tag<5.5) {
        glow=.52;
        rough=.15;
        metal=.25;
        c=mix(c,vec3(.42,.99,.92),.28*step(2.5,state));
    } else if(tag<6.5) {
        float hot=step(1.5,state)*(1.0-step(2.5,state));
        c=mix(c,vec3(1.,.51,.19),hot);
        c=mix(c,vec3(.28,.92,.72),step(2.5,state));
        glow=.71;
    } else if(tag<7.5) {
        glow=.82;
        rough=.54;
    } else if(tag<8.5) {
        c=mix(vec3(.26,.65,.82),vec3(1.,.66,.25),step(1.5,state));
        c=mix(c,vec3(.23,.94,.71),step(2.5,state));
        float lit=step(UV.y,progress);
        c*=.39+.61*lit;
        glow=.69;
    } else if(tag<9.5) {
        rough=.61+.34*g.r;
        c*=.95+.34*g.r+.13*g.g;
    } else {
        metal=.0;
        rough=.91;
        c*=1.0+.30*g.r+.38*g.g;
    }
    if(tag<3.5 || tag>8.5) {
        vec3 lamp=texture(bounce,(room.xz+vec2(5.48,5.38))/vec2(10.96,7.96)).rgb;
        float contact=lamp.r*(1.0-smoothstep(.04,.40,room.y));
        contact=max(contact,lamp.g*(1.0-smoothstep(.048,.175,abs(room.y-.90))));
        float heat=lamp.b*(1.-smoothstep(2.89,3.54,room.y)*.45);
        c*=mix(vec3(.94,.94,.99),vec3(1.33,1.04,.81),heat);
        c*=1.0-contact*.53;
        if(close_grip && tag>8.5 && tag<9.5) {
            vec2 grid=room.xz*53.0;
            float fade=1.0-smoothstep(.09,.45,max(fwidth(grid.x),fwidth(grid.y)));
            vec2 dots=abs(fract(grid)-.50);
            float grip=1.0-smoothstep(.08,.27,length(dots));
            c*=1.0-.17*fade*grip;
        }
    }
    vec3 indirect=c*glow+metal*vec3(.21,.32,.38)*rim*rim;
    c*=1.0-min(glow*.91,.84);
    if(!OUTPUT_IS_SRGB) {
        c=pow(max(c,vec3(.0)),vec3(2.2));
        indirect=pow(max(indirect,vec3(.0)),vec3(2.2));
    }
    ALBEDO=c;
    EMISSION=indirect;
    ROUGHNESS=clamp(rough,.12,.98);
    METALLIC=metal;
    SPECULAR=.37;
}
"""

var _paint: ShaderMaterial
var _sample: MeshInstance3D
var _fan: MeshInstance3D
var _ring: MeshInstance3D
var _phase := 0
var _charge := 0.
var _heat := 0.
var _time := 0.
var _tier := 1
var _skip := 0.

static func build(_a, root: Node3D, q: int) -> void:
    if not is_instance_valid(root) or root.has_node(LAB):
        return
    var lab = new()
    lab.name = LAB
    lab.position = ANCHOR
    if not lab._assemble(clampi(q, 0, 2)):
        lab.free()
        push_error("Frozen lab: bad or missing station asset: " + MODEL)
        return
    root.add_child(lab)

static func quality(_app, root: Node3D, q: int) -> void:
    if is_instance_valid(root):
        var station := root.get_node_or_null(LAB)
        if station:
            station.call("_adjust", q)

func _adjust(q: int) -> void:
    _tier = clampi(q, 0, 2)
    _paint.set_shader_parameter(&"close_grip", _tier > 0)
    for m in get_children():
        if not m is MeshInstance3D:
            continue
        var distance := 0.
        match String(m.name):
            "StationDeck", "Thaw": distance = [21., 29., 39.][_tier]
            "Lens", "Tools", "Fittings": distance = [9.5, 12., 16.][_tier]
            "Readouts": distance = [12., 16., 21.][_tier]
            "Utilities": distance = [12., 19., 24.][_tier]
            "Rotor", "Sample": distance = [14., 22., 30.][_tier]
            _: distance = [14., 19., 25.][_tier]
        m.visibility_range_end = distance
        m.visibility_range_end_margin = .69

## Called by the expedition after loading a sample / heating / collecting.
## No reward or persistent state is created here. Progress uses [0,1].
static func set_thaw(root: Node3D, phase: String, progress: float = 0.) -> void:
    if not is_instance_valid(root):
        return
    var station := root if root.name == LAB else root.get_node_or_null(LAB)
    if station == null:
        station = root.find_child(LAB, true, false)
    if station != null and station.has_method("_thaw"):
        station.call("_thaw", phase, progress)

func _thaw(phase: String, progress: float) -> void:
    _phase = maxi(MODES.find(phase), 0)
    _charge = clampf(progress, 0., 1.) if is_finite(progress) else 0.
    if _phase == 3:
        _charge = 1.
    elif _phase == 0:
        _charge = 0.
    _sample.visible = _phase != 0
    _paint.set_shader_parameter(&"state", float(_phase))
    _paint.set_shader_parameter(&"progress", _charge)
    _sample.position.y = 1.245 + .085 * _charge

func _process(delta: float) -> void:
    _skip += delta
    if _skip < (.048 if _tier == 0 else .024):
        return
    var dt := minf(_skip, .1)
    _skip = 0.
    var cam := get_viewport().get_camera_3d()
    if not cam or not is_visible_in_tree() or cam.global_position.distance_squared_to(global_position) > 160.:
        return
    _time = fmod(_time + dt, TAU * 8.)
    _fan.rotate_z(-dt * (3.4 if _phase == 2 else 1.5))
    _heat = move_toward(_heat, 1. if _phase == 2 else 0., dt * 1.8)
    _ring.rotate_z(dt * (_heat * 1.44 + .084))
    if _sample.visible:
        _sample.rotation.y = _time * .375
        _sample.position.y = 1.245 + .085 * _charge + .013 * sin(_time * 2.0)

static func _texture(png: PackedByteArray) -> ImageTexture:
    var image := Image.new()
    if image.load_png_from_buffer(png) != OK:
        return null
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func _assemble(tier: int) -> bool:
    _tier = tier
    var f := FileAccess.open(MODEL, FileAccess.READ)
    if not f or f.get_buffer(4).get_string_from_ascii() != "FL29":
        return false
    var length := f.get_32()
    if length <= 0 or length > 16000000:
        return false
    var packed := f.get_buffer(f.get_length() - 8)
    f.close()
    var value: Variant = bytes_to_var(packed.decompress(length, FileAccess.COMPRESSION_DEFLATE))
    if not value is Dictionary or not value.has_all(["mesh", "signs", "grain", "bounce", "blocks"]):
        return false
    var kit: Dictionary = value
    _paint = ShaderMaterial.new()
    _paint.resource_name = "Lab / enamel, steel and sealed oak"
    _paint.shader = Shader.new()
    _paint.shader.code = FINISH
    _paint.set_shader_parameter(&"patina", _texture(kit.grain))
    _paint.set_shader_parameter(&"bounce", _texture(kit.bounce))
    var ink := StandardMaterial3D.new()
    ink.resource_name = "Lab / instruments and archive sheets"
    ink.albedo_texture = _texture(kit.signs)
    ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    ink.texture_repeat = false
    ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var glass := StandardMaterial3D.new()
    glass.resource_name = "Lab / laminated specimen glass"
    glass.albedo_color = Color(.43, .84, .93, .165)
    glass.roughness = .16
    glass.metallic_specular = .56
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var sheet := StaticBody3D.new()
    sheet.name = "FloorAndFixtures"
    sheet.collision_layer = 1
    sheet.collision_mask = 0
    add_child(sheet)
    for bounds in kit.blocks:
        var hit := CollisionShape3D.new()
        hit.name = bounds[0]
        var block := BoxShape3D.new()
        block.size = bounds[2]
        hit.shape = block
        hit.position = bounds[1]
        sheet.add_child(hit)
    for key in kit.mesh:
        var data: Array = kit.mesh[key]
        var fields: Array = []
        fields.resize(Mesh.ARRAY_MAX)
        fields[Mesh.ARRAY_VERTEX] = data[0]
        fields[Mesh.ARRAY_NORMAL] = data[1]
        fields[Mesh.ARRAY_COLOR] = data[2]
        fields[Mesh.ARRAY_TEX_UV] = data[3]
        fields[Mesh.ARRAY_INDEX] = data[4]
        var mesh := ArrayMesh.new()
        mesh.resource_name = "Lab / " + key
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fields)
        var m := MeshInstance3D.new()
        m.name = key
        m.mesh = mesh
        m.position = data[5]
        m.material_override = _paint
        m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        match key:
            "Readouts":
                m.material_override = ink
            "Lens":
                m.material_override = glass
            "Sample": _sample = m
            "Impeller": _fan = m
            "Rotor": _ring = m
        add_child(m)
    if _sample == null or _fan == null or _ring == null:
        return false
    _adjust(tier)
    _thaw("idle", 0.)
    return true
