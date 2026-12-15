extends RefCounted
## Amber Garden · lacquer, cuticle and cambium.
## Executed on world entry only. The art components keep their own shared
## material RID: later seedlings, weather and collection controls update it.
## No global state, frame callbacks, extra passes, geometry or depth copies.
const AREA := "AmberGarden213"
const INKS := &"amg_surface_inks"
const PREFIX := "res://scripts/amg_surfaces_"
const FAMILIES := ["marl","bell","seed","seedglass","royal","royalglass","resin","gate"]
const PLATES := {"marl":384,"bell":256,"flute":256}

static func _plate(tag:String)->ImageTexture:
	var file:=PREFIX+tag+".bin"
	if not FileAccess.file_exists(file):return null
	var pigment:=Image.new()
	if pigment.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:return null
	if pigment.get_size()!=Vector2i.ONE*int(PLATES[tag]) or pigment.get_format()!=Image.FORMAT_RGBA8:return null
	if pigment.generate_mipmaps()!=OK:return null
	return ImageTexture.create_from_image(pigment)

static func _coat(out:Array[ShaderMaterial],mat:ShaderMaterial,finish:Shader,plate:Texture2D,q:int,fields:Array)->void:
	# The original shader can be shared by other instances. Replace only this
	# local material's shader link, without mutating a shader resource.
	var values:Dictionary={}
	for key:StringName in fields:
		var v:Variant=mat.get_shader_parameter(key)
		if v!=null:values[key]=v
	mat.shader=finish
	for key:StringName in values:mat.set_shader_parameter(key,values[key])
	mat.set_shader_parameter(&"garden_grain",plate)
	mat.set_shader_parameter(&"garden_q",clampi(q,0,2))
	out.append(mat)

static func quality(_app,root:Node,q:int)->void:
	# The first quality event may precede apply().
	if not root or root.name!=AREA or not root.has_meta(INKS):return
	for ink:ShaderMaterial in root.get_meta(INKS):
		ink.set_shader_parameter(&"garden_q",clampi(q,0,2))

static func apply(app,q:int)->void:
	if not is_instance_valid(app) or not is_instance_valid(app.level) or not app.s or int(app.s.world)!=9:return
	var area:Node=app.level.find_child(AREA,true,false)
	if not area:return
	if area.has_meta(INKS):
		quality(app,area,q)
		return
	var started:=Time.get_ticks_usec()
	var grove:=area.get_node_or_null("AmberBotany")
	var beds:=area.get_node_or_null("AmberSeedHall")
	var court:=area.get_node_or_null("AmberRoyal")
	var resin:=area.get_node_or_null("AmberResin")
	var portal:Node=app.level.find_child("AmberGoldenGate",true,false)
	if not area.has_meta(&"amg_terrain_material") or not grove or not beds or not court or not resin or not portal:return
	var roots:=portal.get_node_or_null("InterlacedRoots") as MeshInstance3D
	var wax:=portal.get_node_or_null("AmberLivingInclusions") as MeshInstance3D
	if not roots or not wax or resin._coats.size()<6:return
	var ink:Dictionary={}
	var maps:Dictionary={}
	# Validate the complete lazy bundle first. With an absent resource the
	# plain authored variants continue working, including the interaction cues.
	for family:String in FAMILIES:
		var file:=PREFIX+family+".gdshader"
		if not ResourceLoader.exists(file):return
		ink[family]=load(file) as Shader
		if not ink[family]:return
	for tag:String in PLATES:
		maps[tag]=_plate(tag)
		if not maps[tag]:return
	var out:Array[ShaderMaterial]=[]
	_coat(out,area.get_meta(&"amg_terrain_material"),ink.marl,maps.marl,q,["field_map","fine_grain","damp"])
	_coat(out,grove.dye,ink.bell,maps.bell,q,["pigment","wind","rain","fine","dusk"])
	_coat(out,beds.coat,ink.seed,maps.flute,q,["grain","signage","moisture","lights","running","linking","fine","wet","wind"])
	_coat(out,beds.glass,ink.seedglass,maps.flute,q,["grain","wet","fine"])
	_coat(out,court._finish,ink.royal,maps.flute,q,["patina","enamel","wind","wetness","signal_level","fine"])
	_coat(out,court._crystal,ink.royalglass,maps.flute,q,["patina","wetness","fine"])
	for index:int in [0,2,4]:
		_coat(out,resin._coats[index],ink.resin,maps.flute,q,["lacquer","action","weather","fine"])
	for panel:MeshInstance3D in [roots,wax]:
		var mat:=ShaderMaterial.new()
		mat.resource_name="Amber Garden | "+str(panel.name)
		_coat(out,mat,ink.gate,maps.marl,q,[])
		mat.set_shader_parameter(&"inclusion",panel==wax)
		panel.material_override=mat
	area.set_meta(INKS,out)
	area.set_meta(&"amg_surface_us",Time.get_ticks_usec()-started)
