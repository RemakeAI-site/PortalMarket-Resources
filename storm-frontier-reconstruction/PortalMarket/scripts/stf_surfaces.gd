extends RefCounted
## STORM FRONTIER • Прибой над разломом. ID8 package only.
## Rebind shaders, not materials. Every owner keeps the same material RID,
## actor references, live gauge, weather target, textures and collision data.
const ROOT := &"StormFrontier212"
const FAMILIES := &"stf_surfaces_materials"
const BASE := "res://scripts/stf_surfaces_"
const MODULES := {
    &"StormCuesta": ["terrain"],
    &"StormGeology": ["geology"],
    &"StormPaths": ["paths"],
    &"StormWesternRange": ["architecture_coat","architecture_glass"],
    &"StormCollectors": ["power"],
    &"GreatStormStation": ["station_finish","station_glass"]
}
# The name of the source shader, followed by every explicitly assigned input.
# This is a fixed liaison with the W1 ready meshes, not a scene-wide effect.
const EXISTING := {
    "terrain": [&"striations",&"wetness",&"fine"],
    "geology": [&"grain",&"wetness",&"fine",&"distant"],
    "paths": [&"steel_grain",&"markings",&"wind",&"wetness",&"carriage",&"power",&"fine"],
    "architecture_coat": [&"wear",&"signage",&"wetness",&"supply",&"selected",&"in_transit",&"fine"],
    "architecture_glass": [&"wear",&"wetness"],
    "power": [&"casting",&"wetness",&"charge",&"active",&"wave",&"segment",&"route",&"from_a",&"detail"],
    "station_finish": [&"patina",&"tier",&"charge",&"running",&"head",&"channel",&"stage",&"wetness"],
    "station_glass": []
}

static func _tile(tag:String,edge:int)->ImageTexture:
    var file:=BASE+tag+".bin"
    if not FileAccess.file_exists(file):return null
    var im:=Image.new()
    if im.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:return null
    if im.get_size()!=Vector2i(edge,edge) or im.get_format()!=Image.FORMAT_RGBA8:return null
    if im.generate_mipmaps()!=OK:return null
    return ImageTexture.create_from_image(im)

static func apply(app,q:int)->void:
    if not is_instance_valid(app) or not is_instance_valid(app.level):return
    if not app.s or int(app.s.world)!=8:return
    var root:=app.level.find_child(ROOT,true,false) as Node3D
    if not root:return
    if root.has_meta(FAMILIES):
        quality(app,root,q)
        return
    var start:=Time.get_ticks_usec()
    var fault:=_tile("fault",384)
    var bead:=_tile("bead",256)
    if not fault or not bead:return # retain playable W1 coatings
    var programs:Dictionary={}
    for tag:String in EXISTING:
        var file:=BASE+tag+".gdshader"
        if not ResourceLoader.exists(file):return
        var shader:=load(file) as Shader
        if not shader:return
        programs[tag]=shader
    var targets:Array[ShaderMaterial]=[]
    var station:ShaderMaterial
    var visor:ShaderMaterial
    for branch:StringName in MODULES:
        var owner:=root.get_node_or_null(NodePath(branch))
        if not owner: continue
        for mesh:GeometryInstance3D in owner.find_children("*","GeometryInstance3D",true,false):
            if not (mesh is MeshInstance3D or mesh is MultiMeshInstance3D):continue
            var mat:=mesh.material_override as ShaderMaterial
            if not mat or not mat.shader or not mat.resource_path.is_empty() or mat in targets:continue
            var src:=mat.shader.resource_path
            for tag:String in MODULES[branch]:
                if tag=="paths":
                    if not src.is_empty() or mat.resource_name!="STF • Overpass, salt and rain":continue
                elif src!="res://scripts/stf_"+tag+".gdshader":continue
                var carry:Dictionary={}
                for param:StringName in EXISTING[tag]:
                    var v:Variant=mat.get_shader_parameter(param)
                    if v!=null:carry[param]=v
                mat.shader=programs[tag]
                for param:StringName in carry:mat.set_shader_parameter(param,carry[param])
                if tag in ["terrain","geology"]:
                    mat.set_shader_parameter(&"fault",fault)
                else:
                    mat.set_shader_parameter(&"bead",bead)
                if tag=="station_finish":station=mat
                if tag=="station_glass":visor=mat
                targets.append(mat)
                break
    if targets.is_empty():return
    if visor:
        root.set_meta(&"stf_wet_glass",visor)
        var weather:Variant=station.get_shader_parameter(&"wetness") if station else null
        visor.set_shader_parameter(&"wetness",float(weather) if weather!=null else .56)
    root.set_meta(FAMILIES,targets)
    quality(app,root,q)
    root.set_meta(&"stf_surfaces_us",Time.get_ticks_usec()-start)

static func quality(_app,root:Node3D,q:int)->void:
    if not is_instance_valid(root) or root.name!=ROOT or not root.has_meta(FAMILIES):return
    var grade:=clampi(q,0,2)
    for mat:ShaderMaterial in root.get_meta(FAMILIES):mat.set_shader_parameter(&"storm_grade",grade)
