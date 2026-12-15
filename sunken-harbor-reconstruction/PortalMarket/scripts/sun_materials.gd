extends Node
## ID7 / The cooper's primer. Exactly one pigment atlas shared by the five
## existing draw families. No surface copies, per-board materials, extra
## passes, physics, timers, shader-global state, or modified shared shaders.
const ID := "SunkenFinishes"
const ROOT := "SunkenHarbor211"
const CAST := "res://scripts/sun_materials_cast.bin"
# root name, original shader basename (empty for the inline sail shader),
# replacement, original uniforms to hand over verbatim.
const DEPARTMENTS := [
    ["SunkenDocks", "sun_docks_salt", "pier", [&"saltwood",&"contact",&"staff_travel"]],
    ["SunkenFleet", "", "ship", [&"wear",&"heraldry",&"breeze",&"level",&"fine"]],
    ["SunkenTown", "sun_town", "quay", [&"cast",&"grade"]],
    ["GreatLighthouse", "sun_lighthouse_finish", "lens", [&"relief",&"tier",&"power"]],
    ["PilotRock", "sun_terrain", "beach", [&"shore",&"opus",&"tide",&"fine"]]
]
var _finishes: Array[ShaderMaterial]=[]
var _ocean: Node
var _sun: DirectionalLight3D
var _tick:=0.
var _grade:=1
var _last:=Vector4(-5.,-1.,-1.,-1.)

static func apply(app,q:int)->void:
    if not is_instance_valid(app) or not is_instance_valid(app.level): return
    if app.s==null or int(app.s.world)!=7: return
    var world:=app.level.find_child(ROOT,true,false) as Node3D
    if not world: return
    if world.has_node(ID):
        quality(app,world,q)
        return
    var t:=Time.get_ticks_usec()
    var tile:=_make_atlas()
    if not tile: return # W1 remains playable, including all material controls.
    var host:=new()
    host.name=ID
    host._ocean=world.get_node_or_null("SunkenOcean")
    host._sun=app.sun as DirectionalLight3D
    for row:Array in DEPARTMENTS:
        var owner_node:=world.get_node_or_null(NodePath(row[0]))
        if owner_node: host._bind(owner_node,row,tile)
    if host._finishes.is_empty():
        host.free()
        return
    world.add_child(host)
    host._change_grade(q)
    host._feed()
    host.set_meta(&"build_us",Time.get_ticks_usec()-t)
    host.set_meta(&"families",host._finishes.size())

static func quality(_app,world:Node3D,q:int)->void:
    if not is_instance_valid(world) or world.name!=ROOT:return
    var host:=world.get_node_or_null(ID)
    if host:host._change_grade(q)

static func _make_atlas()->ImageTexture:
    if not FileAccess.file_exists(CAST):return null
    var image:=Image.new()
    if image.load_png_from_buffer(FileAccess.get_file_as_bytes(CAST))!=OK:return null
    if image.get_width()!=512 or image.get_height()!=256 or image.get_format()!=Image.FORMAT_RGBA8:return null
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func _bind(dept:Node,row:Array,tile:ImageTexture)->void:
    var wanted:="res://scripts/%s.gdshader"%row[1]
    var path:="res://scripts/sun_materials_%s.gdshader"%row[2]
    if not ResourceLoader.exists(path):return
    # Only the owner's shared runtime ShaderMaterial is redirected. This is
    # critical: tide, weather, staff, restoration and rigging keep the same RID.
    for piece in dept.get_children():
        if not piece is MeshInstance3D: continue
        var mat:=piece.material_override as ShaderMaterial
        if not mat or not mat.shader or not mat.resource_path.is_empty(): continue
        if row[1]=="":
            if not mat.resource_name.begins_with("ID7 / Saltwind") or not mat.shader.resource_path.is_empty():continue
        elif mat.shader.resource_path!=wanted: continue
        var next:=load(path) as Shader
        if not next:return
        var carry:Dictionary={}
        for key:StringName in row[3]:
            var value:Variant=mat.get_shader_parameter(key)
            if value!=null:carry[key]=value
        mat.shader=next
        for key:StringName in carry:mat.set_shader_parameter(key,carry[key])
        mat.set_shader_parameter(&"carving",tile)
        _finishes.append(mat)
        return

func _change_grade(q:int)->void:
    _grade=clampi(q,0,2)
    for mat in _finishes:mat.set_shader_parameter(&"carve_grade",_grade)

func _process(dt:float)->void:
    _tick+=dt
    if _tick<(.077 if _grade==0 else .037):return
    _tick=0.
    _feed()

func _feed()->void:
    if not is_instance_valid(_ocean):return
    # Synchronise with paused game time (12 Hz clock) and changing sun, not
    # engine TIME. 720 s period flows through an integer number of UV tiles.
    var tide:=float(_ocean.tide)
    var storm:=float(_ocean.storm)
    var phase:=fposmod(float(_ocean.clock),720.)/720.
    var daylight:=1.
    if is_instance_valid(_sun):
        daylight=clampf(_sun.light_energy*1.22-.16,0.,1.)
    if absf(tide-_last.x)<.003 and absf(storm-_last.y)<.018 and phase==_last.z and absf(daylight-_last.w)<.024:return
    _last=Vector4(tide,storm,phase,daylight)
    for mat in _finishes:mat.set_shader_parameter(&"wash_state",_last)
