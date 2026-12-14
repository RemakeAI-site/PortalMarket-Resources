extends RefCounted
## Indexed original botanicals, one opaque draw per glade. Detail indices are
## dropped automatically at distance. Botanical materials stay in this world.
const FINISH=preload("res://scripts/alc_field_flora.gdshader")
const AFTERGLOW=preload("res://scripts/alc_field_night.gdshader")
const ASSET:="res://scripts/alc_field_botany.bin"
const NAMES:=["DewCup","WhisperWood","MirrorFrond","StarLace","BellOrchard","MoonEcho","MothShade","Equinox"]
var raw:Dictionary={}
var grain:Texture2D
func read() -> void:
	grain=load("res://assets/goods/craft_grain.png")
	var file:=FileAccess.open(ASSET,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="AF28":return
	var n:=file.get_32()
	if n<1 or n>8500000:return
	var data:=file.get_buffer(file.get_length()-8)
	file.close()
	var models:Variant=bytes_to_var(data.decompress(n,FileAccess.COMPRESSION_DEFLATE))
	if models is Dictionary:raw=models

func _piece(root:Node3D,id:int,title:String) -> MeshInstance3D:
	if not raw.has(id):return null
	var cooked:Array=raw[id]
	raw.erase(id)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=cooked[0]
	a[Mesh.ARRAY_NORMAL]=cooked[1]
	a[Mesh.ARRAY_COLOR]=cooked[2]
	a[Mesh.ARRAY_TEX_UV]=cooked[3]
	a[Mesh.ARRAY_INDEX]=cooked[4]
	var lod:={}
	if cooked[5].size()<cooked[4].size() and not cooked[5].is_empty():lod[.022]=cooked[5]
	var mesh:=ArrayMesh.new()
	mesh.resource_name=title
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lod)
	var model:=MeshInstance3D.new()
	model.name=title
	model.mesh=mesh
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.extra_cull_margin=.14
	var mat:=ShaderMaterial.new()
	mat.resource_name="Lumoria / "+title
	mat.shader=FINISH
	mat.set_shader_parameter(&"grain",grain)
	model.material_override=mat
	root.add_child(model)
	return model

func bloom(root:Node3D,id:int) -> MeshInstance3D:
	return _piece(root,id,NAMES[id])

func pointer(root:Node3D,a,at:Vector3) -> void:
	var post:Node3D=a.group(root,at)
	post.name="ApothecaryTrail"
	post.rotation.y=.54
	post.scale=Vector3.ONE*.74
	a.solid(post,Vector3(0,1.136,.032),Vector3(1.38,.56,.11),"",true)
	var sign:=_piece(post,8,"BrackenAndGilt")
	if sign:sign.visibility_range_end=18.
	var front:Label3D=a.label(post,Vector3(.108,1.26,.105),"АЛХИМИЯ",.0036,"fff2c6")
	front.font_size=42
	front.outline_size=3
	front.visibility_range_end=13.
	var trail:Label3D=a.label(post,Vector3(.065,.958,.105),"ЗА РАЗВИЛКОЙ",.0022,"baeab9")
	trail.font_size=39
	trail.outline_size=2
	trail.visibility_range_end=8.

func dusk(root:Node3D,app) -> Node:
	var sky:=Moonfall.new()
	sky.name="Moonfall"
	root.add_child(sky)
	sky.setup(app)
	return sky

## The night is a distinct local sky, not a dark full-screen UI layer.
## No new lights, no per-frame baking, no altered shop or other worlds.
## Lumoria25 captures and restores these same properties on tree exit.
class Moonfall extends Node:
	var daylight:Material
	var moon:ShaderMaterial
	var previous:=-1.
	func setup(app) -> void:
		daylight=app.env.sky.sky_material
		moon=ShaderMaterial.new()
		moon.resource_name="Lumoria / glimmering autumn moon"
		moon.shader=AFTERGLOW
		if daylight is ShaderMaterial:moon.set_shader_parameter(&"veil",daylight.get_shader_parameter(&"vellum"))
	func apply(app,force:bool) -> void:
		var cycle:float=maxf(.01,float(app.g.eco.day))
		var minutes:=480.+fmod(float(app.s.time),cycle)/cycle*840.
		var strength:=smoothstep(1040.,1080.,minutes)
		var target:=moon if minutes>=1080. else daylight
		if not force and absf(previous-strength)<.00001 and app.env.sky.sky_material==target:return
		var lights:bool=int(app.g.settings.quality)>0 and app.sun.shadow_enabled
		previous=strength
		if not daylight or not app.level.has_node("Lumoria25"):return
		if app.env.sky.sky_material!=target:app.env.sky.sky_material=target
		app.sun.light_color=Color("ffdb9a").lerp(Color("aec9ff"),strength)
		app.sun.light_energy=lerpf(.960 if lights else .976,.58,strength)
		app.env.ambient_light_color=Color("a2cacf").lerp(Color("a2aff0"),strength)
		app.env.ambient_light_energy=lerpf(.540 if lights else .579,.47,strength)
		app.env.fog_light_color=Color("6a908a").lerp(Color("384e77"),strength)
		app.env.fog_density=lerpf(.0139,.0188,strength)
