extends RefCounted

## Hand-shaped blue ice, pressure shelves and a walkable, sealed tarn for ID 5.
## Materials are local to the zone. No screen reads, frame callbacks, or global RNG.
const LAKE := Vector2(8.0, 7.0)
const INV_6 := 1.0 / 6.0
const Y_WATER := 0.016

# Explicit indexed normals let the harder glacier facets and soft snow share a draw.
# Rings run clockwise viewed from above (x,z); top-facing triangle winding in Godot.
class Sheet:
    var positions := PackedVector3Array()
    var normals := PackedVector3Array()
    var data := PackedVector2Array()
    var shades := PackedColorArray()
    var indices := PackedInt32Array()

    func point(at: Vector3, n: Vector3, tag: Vector2, c: Color) -> int:
        var k := positions.size()
        positions.append(at)
        normals.append(n.normalized())
        data.append(tag)
        shades.append(c)
        return k

    func tri(i: int, j: int, k: int) -> void:
        indices.append(i)
        indices.append(j)
        indices.append(k)

    func link(bottom: int, top: int, count: int) -> void:
        for i in count:
            var j := (i + 1) % count
            tri(bottom + i, bottom + j, top + i)
            tri(bottom + j, top + j, top + i)

    func lid(bottom: int, apex: int, count: int) -> void:
        for i in count:
            tri(bottom + i, bottom + ((i + 1) % count), apex)

    func finish(parent: Node3D, title: String, mat: Material) -> void:
        if indices.is_empty(): return
        var arr := []
        arr.resize(Mesh.ARRAY_MAX)
        arr[Mesh.ARRAY_VERTEX] = positions
        arr[Mesh.ARRAY_NORMAL] = normals
        arr[Mesh.ARRAY_TEX_UV] = data
        arr[Mesh.ARRAY_COLOR] = shades
        arr[Mesh.ARRAY_INDEX] = indices
        var mesh := ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
        mesh.resource_name = title
        var obj := MeshInstance3D.new()
        obj.name = title
        obj.mesh = mesh
        obj.material_override = mat
        obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(obj)

var ground: Callable
var detail: int
var rng := RandomNumberGenerator.new()
var owner_node: Node3D
var ice_mat: ShaderMaterial
var lake_mat: ShaderMaterial

static func build(_a, root: Node3D, q: int, height: Callable) -> Node3D:
    return new()._mount(root, clampi(q, 0, 2), height)

func _mount(root: Node3D, q: int, height: Callable) -> Node3D:
    ground = height
    detail = q
    owner_node = Node3D.new()
    owner_node.name = "FrozenIceBeds"
    root.add_child(owner_node)
    rng.seed = 51285
    _materials()
    _tarn()
    _outcrops()
    _snowbanks()
    return owner_node

func _h(p: Vector2) -> float:
    return float(ground.call(p.x, p.y))

static func _xyz(p: Vector2, y: float) -> Vector3:
    return Vector3(p.x, y, p.y)

# The back lip is scalloped where the wind has scooped the powder away.
static func _rim(t: float) -> Vector2:
    var s := 1.0 + 0.069 * sin(3.0*t+0.74) + 0.047 * sin(5.0*t-0.8) + 0.022 * cos(13.0*t)
    return Vector2(cos(t)*2.65, sin(t)*2.34)*s + Vector2(0.13*sin(2.0*t),0.05*cos(3.0*t))

func _tarn() -> void:
    var water := Sheet.new()
    var snow := Sheet.new()
    var count := [52, 80, 112][detail] as int
    for i in count:
        var t := i * TAU / count
        var offset := _rim(t)
        water.point(_xyz(LAKE + offset, Y_WATER), Vector3.UP, Vector2.ONE*0.5 + offset*INV_6, Color.WHITE)
    water.lid(0, water.point(_xyz(LAKE, Y_WATER), Vector3.UP, Vector2.ONE*0.5, Color.WHITE), count)
    water.finish(owner_node, "TarnBlueMirror", lake_mat)

    # Sunk outer skirt, two wind-packed snow crests, raised lip and blue-ice seam.
    for ring in 6:
        for i in count:
            var t := i * TAU / count
            var gain := 0.28 + 0.72 * smoothstep(-1.0,0.9,0.67*cos(t-0.4) + 0.53*sin(4*t+0.5))
            var scale_factor: float = [1.32 + gain*0.1, 1.17 + gain*0.08, 1.07 + gain*0.04, 1.013, 0.978, 0.941][ring]
            var delta := _rim(t) * scale_factor
            var p := LAKE + delta
            var y_base := _h(p)
            var k: float = [-0.075, 0.074, 0.169, 0.141, 0.075, -0.07][ring]
            var rise := y_base + k * (gain if k > 0 else 1.0)
            var slope: float = [0.12,0.21,0.0,-0.23,-0.46,-0.2][ring]
            var powder: float = [0.91,1.0,1.0,0.91,0.21,0.0][ring]
            var col := Color("78afb9").lerp(Color("e6f4fb"),powder)
            snow.point(_xyz(p,rise),_xyz(delta.normalized()*slope,1.0),Vector2(powder,0.41),col)
        if ring != 0: snow.link((ring-1)*count, ring*count, count)
    snow.finish(owner_node, "TarnPressureRim", ice_mat)

# Both shaders are depth-writing. Refraction is in object space and only between
# authored masks. It never samples a background object/pixel through a solid cliff.
const WATER_SHADER := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D fissures : filter_linear_mipmap,repeat_disable;
uniform sampler2D grains : filter_linear_mipmap,repeat_enable;
uniform float fine = 1.0;
void fragment() {
    vec2 p = UV - 0.5;
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
    float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.8);
    vec4 grain = texture(grains, UV * 2.58);
    vec4 crest = texture(fissures, UV);
    vec2 parallax = -eye.xz * (0.057 + 0.013 * grain.r) / (0.62 + 0.38 * abs(eye.y));
    vec4 depth = texture(fissures, UV + parallax + (grain.rb - 0.5) * 0.003);
    vec4 stratum = texture(fissures, UV + parallax * 0.26);
    vec4 sand = texture(grains, mat2(vec2(7.4,4.2),vec2(-4.2,7.4)) * UV);
    float radial = dot(p * vec2(1.0,1.14),p * vec2(1.0,1.14));
    float shallow = smoothstep(0.06,0.28,radial + 0.047 * grain.r);
    float rime = smoothstep(0.14,0.26, radial + (grain.r + 0.3*grain.b - 0.55) * 0.075);
    float cloud = clamp(grain.r * 0.62 + sand.b * 0.12 + shallow * 0.45,0.0,1.0);
    vec3 col = mix(vec3(0.042,0.151,0.254),vec3(0.145,0.561,0.663),cloud);
    col = mix(col, vec3(0.69,0.57,0.35), depth.b * (0.76 - grain.b*0.27));
    col += vec3(0.49,0.33,0.13) * depth.a;
    col *= 1.0 - stratum.r * 0.4;
    col += vec3(0.18,0.42,0.48) * (stratum.g + 0.37 * depth.g);
    col += vec3(0.02,0.21,0.27) * (stratum.r + 0.14 * grain.g);
    col = mix(col, vec3(0.70,0.93,0.97), crest.r * (0.79+0.20*grain.a));
    col = mix(col, vec3(0.65,0.81,0.87), rime * (0.79 + 0.17 * sand.r));
    col += (sand.a-0.5)*0.065*fine + vec3(0.24,0.31,0.34)*rim;
    ALBEDO = clamp(col,vec3(0.0),vec3(0.99));
    ROUGHNESS = clamp(0.19 + 0.15 * grain.b + 0.37 * rime + crest.r * 0.23 + sand.g * 0.19,0.12,0.91);
    SPECULAR = 0.49;
    EMISSION = vec3(0.67,0.41,0.18)*depth.a*0.73 + vec3(0.02,0.07,0.10)*(rim + crest.r * 0.6 + 0.41);
    NORMAL = normalize(n + vec3((grain.rb-0.5)*0.038 + (sand.ba-0.5)*0.019*fine,0.0));
}
"""

const ICE_SHADER := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D grains : filter_linear_mipmap,repeat_enable;
uniform float fine = 1.0;
varying vec3 fp;
void vertex() { fp = VERTEX; }
void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
    float edge = pow(1.0 - clamp(dot(n,VIEW),0.0,1.0),2.65);
    vec2 p = vec2(fp.x + 0.42*fp.z, fp.y + 0.46*fp.z - 0.23*fp.x);
    vec4 strata = texture(grains,p*vec2(0.24,0.36));
    vec2 rev = vec2(fp.z - fp.x * 0.52, fp.y + fp.x * 0.59);
    vec4 layer = texture(grains,rev * vec2(0.39,0.69) - v.zy*0.035);
    vec4 speck = texture(grains,mat2(vec2(1.72,0.94),vec2(-0.94,1.72))*p);
    float wind = fp.z * 7.39 + fp.x * 2.55 + 1.72 * strata.r;
    float windline = smoothstep(0.56,0.95,sin(wind + strata.b*1.35));
    float snow = clamp(UV.x + (strata.r - 0.53)*0.26,0.0,1.0);
    float silt = fp.y * 13.3 + fp.x * 1.04 + fp.z * 1.52 + layer.r*1.72 + strata.r*0.93;
    float bands = sin(silt)*0.069 + 0.17*smoothstep(0.82,1.0,sin(silt*1.28+0.19));
    float veins = strata.g*0.43 + layer.g*0.21 + speck.g*0.085;
    float soft = mix(0.73,1.0,UV.y);
    vec3 tint = COLOR.rgb;
    vec3 blue = tint * (0.925 + 0.20 * layer.b + bands);
    blue += vec3(0.42,0.56,0.62) * veins * soft;
    blue += vec3(0.13,0.16,0.18) * edge * soft;
    vec3 white = tint * (0.92 + 0.046 * windline + 0.135 * strata.r);
    white += 0.11 * (speck.a-0.5) * fine;
    ALBEDO = clamp(mix(blue,white,snow),vec3(0.0),vec3(0.98));
    ROUGHNESS = mix(0.17+0.19*layer.b + veins*0.42, 0.73+0.23*strata.b, snow);
    SPECULAR = mix(0.53,0.24,snow);
    EMISSION = vec3(0.023,0.083,0.109) * (0.4 + edge + veins) * UV.y * (1.0-snow);
    NORMAL = normalize(n + vec3((strata.rb-0.53)*0.034 + (speck.ba-0.5)*fine*mix(0.055,0.091,snow),0.0));
}
"""

func _materials() -> void:
    var tile := load("res://scripts/frozen_ice_grain.res") as Texture2D
    lake_mat = ShaderMaterial.new()
    ice_mat = ShaderMaterial.new()
    for m in [ice_mat,lake_mat]:
        m.shader = Shader.new()
        m.shader.code = WATER_SHADER if m == lake_mat else ICE_SHADER
        m.set_shader_parameter("grains",tile)
        m.set_shader_parameter("fine", minf(float(detail)*0.45+0.18,1.0))
    lake_mat.resource_name = "Permafrost_SurveyWheel"
    lake_mat.set_shader_parameter("fissures",load("res://scripts/frozen_ice_lake.res"))
    ice_mat.resource_name = "Permafrost_FirnAndBlueIce"
