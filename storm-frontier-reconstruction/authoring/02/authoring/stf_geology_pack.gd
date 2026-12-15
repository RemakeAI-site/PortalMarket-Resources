extends SceneTree
# Original survey encoder for material, physical shells and ten cullable cells.
# Usage: godot --headless --path <isolated-project> --script <this-file> -- <.work/choir>
# The terrain chart of W01 is sampled here (not copied into the resource pack).
func _initialize()->void:
    var folder:=OS.get_cmdline_user_args()[0]
    var desc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("layout.json")))
    var data:=FileAccess.open(folder.path_join("choir.data"),FileAccess.READ)
    var terrain:Script=load("res://scripts/stf_terrain.gd")
    assert(is_instance_valid(terrain))
    var cells:Array[ArrayMesh]=[]
    for row:Dictionary in desc.tiles:
        var arr:=[]
        arr.resize(Mesh.ARRAY_MAX)
        var size:=int(row.count)
        var p:=PackedVector3Array()
        var ns:=PackedVector3Array()
        var paint:=PackedColorArray()
        p.resize(size);ns.resize(size);paint.resize(size)
        var p_data:=data.get_buffer(size*12).to_float32_array()
        var n_data:=data.get_buffer(size*12).to_float32_array()
        var c_data:=data.get_buffer(size*16).to_float32_array()
        for i in size:
            var j:=i*3
            var k:=i*4
            p[i]=Vector3(p_data[j],p_data[j+1],p_data[j+2])
            ns[i]=Vector3(n_data[j],n_data[j+1],n_data[j+2])
            paint[i]=Color(c_data[k],c_data[k+1],c_data[k+2],c_data[k+3])
        var ties:=PackedVector3Array()
        var stops:=PackedInt32Array()
        for ref:Array in row.ties:
            var y:float=terrain.height(ref[1],ref[2])
            ties.append(Vector3(ref[1],y,ref[2]))
            stops.append(int(ref[0]))
        stops.append(size)
        for k in ties.size():
            for i in range(stops[k],stops[k+1]):
                p[i].y+=ties[k].y
        arr[Mesh.ARRAY_VERTEX]=p
        arr[Mesh.ARRAY_NORMAL]=ns
        arr[Mesh.ARRAY_COLOR]=paint
        var mesh:=ArrayMesh.new()
        mesh.resource_name=String(row.label)
        var lods:Dictionary={}
        var edge:Array=[.024,.059]
        if row.kind=="isle":edge=[.069,.138]
        if row.kind=="remote":edge=[.12,.24]
        if row.kind=="toe":edge=[.015,.033]
        for j in row.indices.size():
            var idx:=data.get_buffer(int(row.indices[j])*4).to_int32_array()
            if j==0:
                arr[Mesh.ARRAY_INDEX]=idx
            else:
                lods[edge[j-1]]=idx
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],lods)
        mesh.set_meta(&"kind",String(row.kind))
        if not lods.is_empty():mesh.set_meta(&"lod",row.indices)
        if not ties.is_empty():
            mesh.set_meta(&"ties",ties)
            mesh.set_meta(&"cuts",stops)
            mesh.set_meta(&"fallback_lod",lods)
        cells.append(mesh)
    assert(data.get_position()==data.get_length())
    var shells:Array[ConvexPolygonShape3D]=[]
    for pair:Array in desc.bodies:
        var cloud:=PackedVector3Array()
        var pose:=Vector3.ZERO
        for vertex:Array in pair[1]:
            var here:=Vector3(vertex[0],vertex[1],vertex[2])
            cloud.append(here)
            pose+=here
        pose/=float(cloud.size())
        for i in cloud.size():cloud[i]-=pose
        var shape:=ConvexPolygonShape3D.new()
        shape.points=cloud
        shape.margin=.004
        shape.resource_name=String(pair[0])+str(shells.size())
        shape.set_meta(&"pose",pose)
        shells.append(shape)
    var tags:Dictionary={}
    for key:String in desc.tips:
        var a:Array=desc.tips[key]
        tags[key]=Vector3(a[0],a[1],a[2])
    var bytes:=FileAccess.get_file_as_bytes(folder.path_join("grain.rgba"))
    assert(bytes.size()==256*256*4)
    var target:=Resource.new()
    target.resource_name="Грозовой Предел • Каменный орган"
    target.set_meta(&"tiles",cells)
    target.set_meta(&"shells",shells)
    target.set_meta(&"tips",tags)
    target.set_meta(&"strata",bytes)
    var save_path:="res://scripts/stf_geology_choir.res"
    var saved:=ResourceSaver.save(target,save_path,ResourceSaver.FLAG_COMPRESS)
    print("ROLE2_BAKE saved=",saved," bytes=",FileAccess.open(save_path,FileAccess.READ).get_length()," groups=",cells.size()," anchors=",tags)
    quit(0 if saved==OK else 1)
