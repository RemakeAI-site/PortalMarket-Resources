extends RefCounted

## Finishes for the ID 5 expedition only. Materials live on their level, not
## the global art/cache. No scene traversal or regeneration in _process.
const CAST := "res://scripts/frozen_materials_cast.bin"
const ENAMEL := "res://scripts/frozen_materials_enamel.gdshader"
const GLASS := "res://scripts/frozen_materials_glass.gdshader"
const VAULT := "res://scripts/frozen_materials_vault.gdshader"
const LITHO := "res://scripts/frozen_materials_stone.gdshader"
const SEAMS := "res://scripts/frozen_materials_geology.res"
const BINDINGS := &"expedition_surface_bindings"
const TILE := 192
const NAV := {"1d2630":3, "252f3d":4, "5a6976":5}
const DOCK := {"2c3949":1, "9a7860":2, "c4d2d7":1, "859ba8":1, "184761":4}

static func _cast() -> Texture2D:
	if not FileAccess.file_exists(CAST): return null
	var bytes := FileAccess.get_file_as_bytes(CAST)
	if bytes.size() != TILE*TILE*4: return null
	var im := Image.create_from_data(TILE,TILE,false,Image.FORMAT_RGBA8,bytes)
	im.generate_mipmaps()
	var tex := ImageTexture.create_from_image(im)
	tex.resource_name = "Filigree • scuffed enamel | cast slopes | dendritic rime"
	return tex

static func _surface(shader: Shader, texture: Texture2D, name: String, materials: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = name
	mat.shader = shader
	mat.set_shader_parameter(&"cast_tile",texture)
	materials[name] = mat
	return mat

static func _station(world: Node3D, metal: Shader, panes: Shader, tile: Texture2D, bank: Dictionary) -> void:
	var shelter := world.get_node_or_null("PolarStation/PolarResearch")
	if shelter:
		var paint := _surface(metal,tile,"Vektor • powdercoat, larch and pre-aged brass",bank)
		var frost := _surface(panes,tile,"Vektor • triple glazing, edge crystals",bank)
		for mesh: MeshInstance3D in shelter.find_children("*","MeshInstance3D",true,false):
			var old := mesh.material_override as ShaderMaterial
			if not old: continue
			match old.resource_name:
				"Sleet-proof enamel": mesh.material_override = paint
				"Triple glazing, ice bloom": mesh.material_override = frost
	var lens := world.get_node_or_null("FrozenLab/Lens") as MeshInstance3D
	if lens and lens.material_override is StandardMaterial3D:
		var glass := _surface(panes,tile,"Vektor • borosilicate specimen lens",bank)
		glass.set_shader_parameter(&"specimen",true)
		lens.material_override = glass

static func _hardware(group: Node, palette: Dictionary, shader: Shader, tile: Texture2D, bank: Dictionary) -> void:
	for child in group.get_children():
		if not child is MeshInstance3D and not child is MultiMeshInstance3D: continue
		var piece := child as GeometryInstance3D
		if piece.name == &"FacetedPressureShell": continue
		var base := piece.material_override as StandardMaterial3D
		if not base or base.emission_enabled or base.albedo_texture: continue
		var dye := base.albedo_color
		var pigment := dye.to_html(false)
		if not palette.has(pigment): continue
		var key := "Vektor • %s / %s" % [palette[pigment],pigment]
		var finish := bank.get(key) as ShaderMaterial
		if not finish:
			finish = _surface(shader,tile,key,bank)
			finish.set_shader_parameter(&"family",int(palette[pigment]))
			finish.set_shader_parameter(&"enamel",Vector3(dye.r,dye.g,dye.b))
		piece.material_override = finish

static func apply(app,q: int) -> void:
	if not is_instance_valid(app) or not is_instance_valid(app.level): return
	var world := app.level.find_child("FrozenArchive29",true,false) as Node3D
	if not world: return
	if world.has_meta(BINDINGS):
		quality(app,world,q)
		return
	var tile := _cast()
	if not tile or not ResourceLoader.exists(ENAMEL) or not ResourceLoader.exists(GLASS): return
	var metal := load(ENAMEL) as Shader
	var panes := load(GLASS) as Shader
	if not metal or not panes: return
	var bank := {}
	_station(world,metal,panes,tile,bank)
	for n in world.get_children():
		# Only the five direct wayfinding assemblies carry two local labels.
		# Their printed text and colour keys never enter the material library.
		if n.find_children("*","Label3D",false,false).size()!=2: continue
		_hardware(n,NAV,metal,tile,bank)
	var dock: Node = app.level.find_child("PolarReturnDock",true,false)
	if dock:
		_hardware(dock,DOCK,metal,tile,bank)
		var shield := dock.get_node_or_null("FacetedPressureShell") as MeshInstance3D
		if shield and shield.material_override is StandardMaterial3D and ResourceLoader.exists(VAULT):
			var seal := load(VAULT) as Shader
			if seal: shield.material_override = _surface(seal,tile,"Vektor • pressure arch",bank)
	if ResourceLoader.exists(LITHO) and ResourceLoader.exists(SEAMS):
		var relief := load(SEAMS) as ArrayMesh
		var litho := load(LITHO) as Shader
		if relief and litho:
			var layer := MeshInstance3D.new()
			layer.name = "BasaltSill"
			layer.mesh = relief
			layer.material_override = _surface(litho,tile,"Vektor • Janus split rock and firn",bank)
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(layer)
	world.set_meta(BINDINGS,bank)
	quality(app,world,q)

static func quality(_app,world: Node3D,q: int) -> void:
	if not is_instance_valid(world) or not world.has_meta(BINDINGS): return
	var level := clampi(q,0,2)
	var bank: Dictionary = world.get_meta(BINDINGS)
	for material: ShaderMaterial in bank.values():
		material.set_shader_parameter(&"tier",level)
