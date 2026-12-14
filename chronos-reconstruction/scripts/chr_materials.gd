extends RefCounted

## Chronos / stonecutters & chasing. Scope is limited to the old civic kit.
## Never write into Art.mats, a mesh surface, another district's shader,
## an interaction target or a label. All instances keep their normal batching.
const GRAIN := "res://scripts/chr_materials_grain.bin"
const FINISH:Shader = preload("res://scripts/chr_materials.gdshader")
const CACHE := &"chr_civic_finishes"
# tint ; surface family: 0 limestone, 1 bronze, 2 enamel, 3 paper
const SWATCH := {
    "625b57":["8f7e71",0.0], "a89a83":["c8b49b",0.0], "8b7b6b":["ab9785",0.0],
    "665141":["a2684b",1.0], "b18e5e":["eab369",1.0],
    "35414a":["20364b",2.0], "3f686a":["358282",2.0],
    "c7b084":["e2c89d",3.0]
}

static func attach(app,root:Node3D,q:int) -> void:
    if not is_instance_valid(root) or not app.world or not app.world.new_chronos: return
    if root.has_meta(CACHE):
        quality(app,root,q)
        return
    var raw:=FileAccess.get_file_as_bytes(GRAIN)
    if raw.size()!=128*128*4: return
    var img:=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,raw)
    img.generate_mipmaps()
    var grain:=ImageTexture.create_from_image(img)
    var paints:Dictionary={}
    var land:Node3D=app.world.landscape
    var home:Node3D=app.world.gate.get_node_or_null("ReturnChronograph")
    var hosts:= [land,land.get_node_or_null("EpochThreshold"),app.world.cliff,home,
        app.level.get_node_or_null("SlowHour"),app.level.get_node_or_null("FastHour")]
    if home:
        for clock in home.get_children():
            if clock.get_class()=="Node3D": hosts.append(clock)
    for host in hosts:
        if not host: continue
        for part in host.get_children():
            if not (part is MeshInstance3D or part is MultiMeshInstance3D): continue
            var original:=part.material_override as StandardMaterial3D
            if original==null or original.emission_enabled or original.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
            var key:=original.albedo_color.to_html(false)
            if original.vertex_color_use_as_albedo:
                # The two concentric return arches share a name on construction:
                # Godot renames the second, so identify it by its actual bounds.
                if (host!=home and host.name!=&"EpochThreshold") or not part is MeshInstance3D: continue
                var box:AABB=part.get_aabb()
                if not part.mesh is ArrayMesh or box.size.x<3.5:continue
                key="threshold" if host!=home else ("return_inner" if box.size.x<3.74 else "return_outer")
            elif not SWATCH.has(key): continue
            if not paints.has(key):
                var paint:=ShaderMaterial.new()
                paint.shader=FINISH
                paint.resource_name="Chronos / "+key
                paint.set_shader_parameter(&"grain",grain)
                if SWATCH.has(key):
                    var tint:=Color(String(SWATCH[key][0]))
                    paint.set_shader_parameter(&"palette",Vector4(tint.r,tint.g,tint.b,SWATCH[key][1]))
                else:
                    # Spring line, rise multiplier, mean radius, stone count.
                    var arch:=Vector4(3.29,.53,2.95,16.)
                    var size:=Vector3(.49*.52,1.17*.5,0.)
                    if host==home:
                        var inner:=key=="return_inner"
                        arch=Vector4(1.79,.65,1.69 if inner else 1.80,13. if inner else 17.)
                        size=Vector3(.24*.52,.31*.5,.03 if inner else .17)
                    paint.set_shader_parameter(&"ellipse",arch)
                    paint.set_shader_parameter(&"section",size)
                paints[key]=paint
            part.material_override=paints[key]
    root.set_meta(CACHE,paints.values())
    quality(app,root,q)

static func quality(_app,root:Node3D,q:int) -> void:
    if not is_instance_valid(root) or not root.has_meta(CACHE): return
    for paint:ShaderMaterial in root.get_meta(CACHE):
        paint.set_shader_parameter(&"tier",clampi(q,0,2))
