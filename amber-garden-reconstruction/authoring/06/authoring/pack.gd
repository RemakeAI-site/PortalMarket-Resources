extends SceneTree
# Original designs in authoring/*.py. Only the compressed mesh bundle ships.
func _initialize()->void:
    var input:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://qa/lacuna.json"))
    var data:=FileAccess.open("res://qa/lacuna.raw",FileAccess.READ)
    var kit:=Resource.new()
    var shapes:={}
    var tris:=[0,0,0]
    for row:Dictionary in input.parts:
        var arr:Array=[]
        arr.resize(Mesh.ARRAY_MAX)
        var size:=int(row.v)
        arr[Mesh.ARRAY_VERTEX]=data.get_buffer(size*12).to_vector3_array()
        arr[Mesh.ARRAY_NORMAL]=data.get_buffer(size*12).to_vector3_array()
        arr[Mesh.ARRAY_COLOR]=data.get_buffer(size*16).to_color_array()
        arr[Mesh.ARRAY_TEX_UV]=data.get_buffer(size*8).to_vector2_array()
        arr[Mesh.ARRAY_TEX_UV2]=data.get_buffer(size*8).to_vector2_array()
        arr[Mesh.ARRAY_INDEX]=data.get_buffer(int(row.t[0])*12).to_int32_array()
        var lods:Dictionary={}
        var last:=int(row.t[0])
        for ix in 3:
            var count:=int(row.t[ix])
            tris[ix]+=count
            if ix==0:continue
            var lod:=data.get_buffer(count*12).to_int32_array()
            if count>0 and count<last:
                lods[.013 if ix==1 else .043]=lod
                last=count
        var geo:=ArrayMesh.new()
        geo.resource_name=row.id
        geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],lods,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
        geo.set_meta(&"tier",int(row.tier))
        geo.set_meta(&"alpha",row.alpha)
        geo.set_meta(&"station",int(row.station))
        geo.set_meta(&"pivot",Vector3(row.origin[0], row.origin[1],row.origin[2]))
        shapes[row.id]=geo
    assert(data.get_position()==data.get_length())
    kit.resource_name="Янтарный Сад · Лакуна"
    kit.set_meta(&"shapes",shapes)
    kit.set_meta(&"pins",input.config)
    var art:=FileAccess.get_file_as_bytes("res://qa/lacuna.rgba")
    assert(art.size()==192*192*4)
    kit.set_meta(&"weather",art)
    var err:=ResourceSaver.save(kit,"res://qa/amg_resin_lacuna.res",ResourceSaver.FLAG_COMPRESS)
    print("AMG 06 meshes=",shapes.size()," tri=",tris," save=",err)
    quit(err)
