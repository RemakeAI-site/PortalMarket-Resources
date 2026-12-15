extends RefCounted
## M-06. Per-instance finish, loaded only from the Copper extension.
## No editing shared Art resources, no scene callbacks, no screen/back buffers.
const FILM := "res://scripts/cpr_materials_film.bin"
const LACQUER := "res://scripts/cpr_materials_mill.gdshader"
const PANE := "res://scripts/cpr_materials_glass.gdshader"
const COATS := &"cpr_registered_coats"
const PRESSED := &"cpr_press_finish"
const STOCK := 256
const STRUCTURE := "CPR04 · pressed copper and enamel"
const GLAZING := "CPR04 · smelter glazing"
const FITTINGS := "M06 / grained enamel, patinated copper and heat"
const SMELTER := "Charred copper, planished steel and furnace glass"
# C04's transfer ribbon, pressure needles, sun-mask and turbine rotor are
# motorised or render-only. Do not bind them to the static station library.
const BAYS := ["RepairAndDispatch","PowerHall","WestPump","Receiver","FilterHouse"]
# These static meshes use C05's finish keys but contain no animated targets,
# controls, heat slots, or active indicators. The stencils have their own atlas.
const FIXED := ["West","WestTools","WestUtility","Dispatch","DispatchUtility",
    "DispatchDetails","Power","PowerDetails","PowerUtility","ForgeUtility"]

static func _plate() -> Texture2D:
    if not FileAccess.file_exists(FILM): return null
    var bytes := FileAccess.get_file_as_bytes(FILM)
    if bytes.size()!=STOCK*STOCK*4: return null
    var film := Image.create_from_data(STOCK,STOCK,false,Image.FORMAT_RGBA8,bytes)
    film.generate_mipmaps()
    var tile := ImageTexture.create_from_image(film)
    tile.resource_name="M06 / sulphate, milling, local slope XY"
    return tile

static func _layer(shader: Shader, film: Texture2D, tag: String, layout: int) -> ShaderMaterial:
    var coat := ShaderMaterial.new()
    coat.resource_name="M06 / "+tag
    coat.shader=shader
    coat.set_shader_parameter(&"finish",film)
    if layout>=0: coat.set_shader_parameter(&"layout_id",layout)
    return coat

static func _bind(root:Node, path:String, signature:String, coat:ShaderMaterial) -> void:
    var mesh := root.get_node_or_null(NodePath(path)) as MeshInstance3D
    if not mesh or not mesh.mesh or mesh.mesh.get_surface_count()!=1: return
    var previous := mesh.material_override as ShaderMaterial
    if not previous or previous.resource_name!=signature: return
    mesh.material_override=coat

static func apply(app, q:int) -> void:
    if not is_instance_valid(app) or not is_instance_valid(app.level): return
    var region := app.level.find_child("CopperWasteland210",true,false) as Node3D
    if not region: return
    if region.has_meta(COATS):
        quality(app,region,q)
        return
    if not ResourceLoader.exists(LACQUER) or not ResourceLoader.exists(PANE): return
    var opaque := load(LACQUER) as Shader
    var transparent := load(PANE) as Shader
    var film := _plate()
    if not opaque or not transparent or not film: return
    var station := _layer(opaque,film,"tumbled copper, rolled steel and refractory plinths",0)
    var pressed := _layer(opaque,film,"riveted lock and ore shoes",1)
    var benches := _layer(opaque,film,"brushed brass, enamel, porcelain and rubber",2)
    var gallery := _layer(opaque,film,"blackened grate and forged handrails",3)
    var glass := _layer(transparent,film,"heat-resistant station glazing",-1)
    for bay:String in BAYS:
        var base := "CopperIndustry/"+bay+"/"+bay
        _bind(region,base+"Mass",STRUCTURE,station)
        _bind(region,base+"Detail",STRUCTURE,station)
        if bay=="RepairAndDispatch" or bay=="PowerHall":
            _bind(region,base+"Glass",GLAZING,glass)
    for piece:String in FIXED:
        _bind(region,"CopperInteriors/"+piece,FITTINGS,benches)
    # Only the access stair and its observation railing. The heating circuit,
    # working floors, molten stream, status bars and furnace keep their shader.
    _bind(region,"GreatCopperForge/Promenade",SMELTER,gallery)
    # C11 merges the original portal side, disconnect and sample cradle into
    # independent single draws. Only those three validated meshes use this slot.
    region.set_meta(PRESSED,pressed)
    region.set_meta(COATS,[station,pressed,benches,gallery,glass])
    quality(app,region,q)

static func quality(_app, region:Node3D, q:int) -> void:
    if not is_instance_valid(region) or not region.has_meta(COATS): return
    for coat:ShaderMaterial in region.get_meta(COATS):
        coat.set_shader_parameter(&"tier",clampi(q,0,2))
