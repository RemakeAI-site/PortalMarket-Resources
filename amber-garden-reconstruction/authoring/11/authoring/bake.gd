extends SceneTree
# Original rigid owners are inspected BEFORE Art.batch creates a GPU-backed
# MultiMesh. Export only an indexed solid with per-vertex sRGB, no live actors.
const BATCH:=preload("res://scripts/amg_motion_batch.gd")
const DISPLAY:=preload("res://scripts/amg_display_contract.gd")
const GATE:=preload("res://scripts/amg_gate.gd")
const LEGACY:=preload("res://scripts/amg_legacy.gd")
const PORTAL:=preload("res://scripts/amg_portal.gd")
class Recorder extends "res://scripts/art.gd":
	func batch(_parent):pass
var atlas:Dictionary={}
func _initialize()->void:call_deferred("_begin")
func _stamp(owner:Node3D,excluded:Node=null)->void:
	var label:=BATCH.family(owner)
	if not atlas.has(label):atlas[label]=[]
	var records:=[]
	var freq:Dictionary={}
	for src:Node in owner.get_children():
		if src==excluded or not src is MeshInstance3D:continue
		var mesh:=BATCH.shape(src)
		if not mesh:continue
		var hue:Color=src.material_override.albedo_color
		var key:=str(mesh.get_instance_id())+":"+hue.to_html()
		var pose:Transform3D=src.transform
		freq[key]=int(freq.get(key,0))+1
		records.append([mesh,hue,pose,key])
	assert(records.size()>1,label)
	var signature:=PackedInt64Array()
	var raw:=PackedInt64Array()
	var point:=PackedVector3Array()
	var normal:=PackedVector3Array()
	var paint:=PackedColorArray()
	var indices:=PackedInt32Array()
	for row:Array in records:
		var mesh:PrimitiveMesh=row[0]
		var hue:Color=row[1]
		var pose:Transform3D=row[2]
		signature.append(BATCH.signature(mesh,hue,pose))
		raw.append(BATCH.signature(mesh,hue,Transform3D.IDENTITY if freq[row[3]]>=3 else pose))
		var arrays:=mesh.get_mesh_arrays()
		var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var scale_normal:=pose.basis.inverse().transposed()
		var nrm:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var off:=point.size()
		for i in pos.size():
			point.append(pose*pos[i])
			normal.append((scale_normal*nrm[i]).normalized())
			paint.append(hue)
		if arrays[Mesh.ARRAY_INDEX]:
			for i in arrays[Mesh.ARRAY_INDEX]:indices.append(off+i)
		else:
			for i in pos.size():indices.append(off+i)
	signature.sort()
	raw.sort()
	for prev:Array in atlas[label]:
		if prev[1]==signature:return
	var data:Array=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=point
	data[Mesh.ARRAY_NORMAL]=normal
	data[Mesh.ARRAY_COLOR]=paint
	data[Mesh.ARRAY_INDEX]=indices
	var stamp:=ArrayMesh.new()
	stamp.resource_name="Inlay_"+label+str(atlas[label].size())
	stamp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	atlas[label].append([stamp,signature,raw])
	print(stamp.resource_name," pieces=",records.size()," vertices=",point.size()," triangles=",indices.size()/3)
func _begin()->void:
	var a:=Recorder.new(null)
	for q in [2,0]:
		var parent:=Node3D.new()
		LEGACY.guide(a,parent)
		_stamp(parent.get_node("AmberValveInstructions"))
		var core:=LEGACY.station(a,parent,0,q)
		_stamp(parent.get_node("AmberOriginalValve0"),core)
		LEGACY.item_stand(a,parent,q)
		_stamp(parent.get_node("AmberBarkInlay"))
		GATE.frame(a,parent,q)
		GATE.shutters(a,parent,q)
		_stamp(parent.get_node("AmberSeedVaultFrame"))
		_stamp(parent.get_node("AmberClosedVault"))
		var turn:=Node3D.new()
		parent.add_child(turn)
		_stamp(PORTAL.build(a,turn,q))
		for id:String in ["__guide","pollen","stock","graft"]:
			var under:Node3D=a.group(parent)
			under.name="FieldGuide" if id=="__guide" else "Station_"+id
			var actor:Node3D=a.group(under)
			actor.name="LivingAmberCabinet"
			DISPLAY._stand(a,actor,id)
			if id=="__guide":DISPLAY._journal(a,actor)
			elif id=="pollen" or id=="stock":DISPLAY._tray(a,actor,id,q)
			else:DISPLAY._bench(a,actor,q)
			_stamp(actor)
		parent.free()
	var library:=Resource.new()
	library.set_meta("inlays",atlas)
	assert(ResourceSaver.save(library,OS.get_cmdline_user_args()[0].path_join("amg_motion_inlays.res"),ResourceSaver.FLAG_COMPRESS)==OK)
	quit()
