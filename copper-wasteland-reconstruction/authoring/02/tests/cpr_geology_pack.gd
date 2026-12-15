extends SceneTree
## Offline conversion: preserve custom normals; produce engine-native index
## reductions and exact tie heights from the same surface the player walks on.
const Terrain = preload("res://scripts/cpr_terrain.gd")
const SOURCE := "res://tmp/geology/"
const DEST := "res://scripts/cpr_geology_choir.res"

var soil:=PackedColorArray()
var rock_uv:=PackedVector2Array()
var rock_normal:=PackedVector3Array()
var lookup:={}
func _at(k:int)->int:
    if not lookup.has(k):
        # Offshore footings can occupy a grid cell the playable mesh did
        # not retain. Match the nearest border colour, never a distant cliff.
        for d in range(1,15):
            for z in range(-d,d+1):
                for x in range(-d,d+1):
                    if lookup.has(k+x+z*Terrain.NX):return lookup[k+x+z*Terrain.NX]
        return 0
    return lookup[k]


func _grade(p:Vector3)->Array:
    var u:=clampf((p.x-Terrain.LEFT)/Terrain.PITCH,0.,Terrain.NX-1.001)
    var v:=clampf((p.z-Terrain.TOP)/Terrain.PITCH,0.,Terrain.NZ-1.001)
    var i:=floori(u)
    var j:=floori(v)
    var k:=i+j*Terrain.NX
    u-=i
    v-=j
    var a:=k
    var b:=k+1
    var c:=k+Terrain.NX
    if u+v>1.:
        a=k+Terrain.NX+1
        var s:=1.-v
        v=1.-u
        u=s
    a=_at(a)
    b=_at(b)
    c=_at(c)
    var w:=1.-u-v
    return [soil[a]*w+soil[b]*u+soil[c]*v,rock_uv[a]*w+rock_uv[b]*u+rock_uv[c]*v,(rock_normal[a]*w+rock_normal[b]*u+rock_normal[c]*v).normalized()]

func _init():
    var basin:=load(Terrain.RELIEF) as ArrayMesh
    var ground:=basin.surface_get_arrays(0)
    soil=ground[Mesh.ARRAY_COLOR]
    rock_uv=ground[Mesh.ARRAY_TEX_UV]
    rock_normal=ground[Mesh.ARRAY_NORMAL]
    var seats:PackedVector3Array=ground[Mesh.ARRAY_VERTEX]
    for k in seats.size():
        var pos:=seats[k]
        if rock_uv[k].x>1.5:continue
        var i:=roundi((pos.x-Terrain.LEFT)/Terrain.PITCH)
        var j:=roundi((pos.z-Terrain.TOP)/Terrain.PITCH)
        lookup[i+j*Terrain.NX]=k
    assert(lookup.size()>4600)
    var raw := FileAccess.get_file_as_bytes(SOURCE+"delta.raw")
    assert(raw.size()==256*256*4)
    var im:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,raw)
    im.generate_mipmaps()
    var pack:=Resource.new()
    pack.resource_name="The Earthen Choir | Iron varnish, faulted red beds, rock windows and dry-wash flora"
    pack.set_meta(&"atlas",im)
    var manifest:=JSON.parse_string(FileAccess.get_file_as_string(SOURCE+"manifest.json")) as Dictionary
    var outputs: Array[ArrayMesh]=[]
    var bodies: Array=[]
    for title in manifest:
        var stream:=FileAccess.open(SOURCE+str(title)+".raw",FileAccess.READ)
        assert(stream)
        var v:=PackedVector3Array()
        var n:=PackedVector3Array()
        var uv:=PackedVector2Array()
        var col:=PackedColorArray()
        var idx:=PackedInt32Array()
        var tie:=PackedVector3Array()
        var limits:=PackedInt32Array([0])
        var tags:=PackedStringArray()
        for item:Dictionary in manifest[title]:
            var vc:=int(item.count)
            var support:=Vector3(item.x,Terrain.height(item.x,item.z),item.z)
            var off:=v.size()
            var p:=stream.get_buffer(12*vc).to_vector3_array()
            var normals:=stream.get_buffer(12*vc).to_vector3_array()
            var tex:=stream.get_buffer(8*vc).to_vector2_array()
            var color:=stream.get_buffer(4*vc)
            var faces:=stream.get_buffer(4*int(item.indices)).to_int32_array()
            assert(p.size()==vc and normals.size()==vc and tex.size()==vc)
            var near:=100.
            var far:=-100.
            for j in vc:
                var w:=p[j]
                var delta:=w.y
                var local:=Terrain.height(w.x,w.z)
                # Deform the *buried* skirt of cut faces only, so the slope can
                # change below and the foreground always meets the caprock.
                w.y+=support.y
                if delta<0. and not item.hull.is_empty():
                    w.y=minf(w.y,local+delta)
                elif title.begins_with("Wash") or title=="Footslope":
                    w.y+=local-support.y
                near=minf(near,w.y-local)
                far=maxf(far,w.y-local)
                v.append(w)
                var ch:=4*j
                var shade:=Color8(color[ch],color[ch+1],color[ch+2],color[ch+3])
                if title=="Footslope":
                    var taste:=_grade(w)
                    var raised:=smoothstep(.004,.143,delta)
                    shade=taste[0]
                    shade=shade.darkened(.21*raised)
                    shade.a=0.
                    tex[j]=taste[1]
                    normals[j]=taste[2]
                    var k:=j%6
                    var d:=p[j+1]-p[j-1] if k>0 and k<5 else Vector3.ZERO
                    normals[j]=(normals[j]+Vector3(d.x,0,d.z).normalized()*raised*.18).normalized()
                elif title.begins_with("Wash"):
                    var slope:=Vector3(Terrain.height(w.x+.027,w.z)-Terrain.height(w.x-.027,w.z),0.,Terrain.height(w.x,w.z+.027)-Terrain.height(w.x,w.z-.027))/.054
                    normals[j]=(normals[j]-slope*normals[j].y).normalized()
                col.append(shade)
            if near>0.0001 or far<.002: print("CHECK HOST ",item.tag," ",near," ",far)
            for i in faces.size(): faces[i]+=off
            idx.append_array(faces)
            n.append_array(normals)
            uv.append_array(tex)
            tie.append(support)
            limits.append(v.size())
            tags.append(item.tag)
            if not item.hull.is_empty():
                var hull:=PackedVector3Array()
                for vertex:Array in item.hull:
                    hull.append(Vector3(float(vertex[0])-support.x,vertex[1],float(vertex[2])-support.z))
                var body:=ConvexPolygonShape3D.new()
                body.points=hull
                body.margin=.009
                bodies.append([item.tag,support,body])
        assert(stream.get_position()==stream.get_length())
        var arr:=[]
        arr.resize(Mesh.ARRAY_MAX)
        arr[Mesh.ARRAY_VERTEX]=v
        arr[Mesh.ARRAY_NORMAL]=n
        arr[Mesh.ARRAY_COLOR]=col
        arr[Mesh.ARRAY_TEX_UV]=uv
        arr[Mesh.ARRAY_INDEX]=idx
        # Sharp cuts (especially the tiny stalk end caps and sandstone
        # chamfers) need their own hard normals. Split only corners where
        # interpolation would otherwise pull the mean below the face.
        var split:=0
        var vv:=PackedVector3Array()
        var nn:=PackedVector3Array()
        var cc:=PackedColorArray()
        var uu:=PackedVector2Array()
        var ii:=PackedInt32Array()
        var jj:=0
        var new_cuts:=PackedInt32Array([0])
        for seat in tie.size():
            var old:=limits[seat]
            var stop:=limits[seat+1]
            var shift:=vv.size()-old
            vv.append_array(v.slice(old,stop))
            nn.append_array(n.slice(old,stop))
            cc.append_array(col.slice(old,stop))
            uu.append_array(uv.slice(old,stop))
            while jj<idx.size() and idx[jj]<stop:
                var a:=idx[jj]
                var b:=idx[jj+1]
                var c:=idx[jj+2]
                var face:=(v[a]-v[b]).cross(v[c]-v[b]).normalized()
                var total:=(n[a]+n[b]+n[c])
                if face.dot(total)<.01:
                    for source in [a,b,c]:
                        if face.dot(n[source])>.03:
                            ii.append(source+shift)
                            continue
                        ii.append(vv.size())
                        vv.append(v[source])
                        nn.append(face)
                        cc.append(col[source])
                        uu.append(uv[source])
                        split+=1
                else:
                    ii.append(a+shift)
                    ii.append(b+shift)
                    ii.append(c+shift)
                jj+=3
            new_cuts.append(vv.size())
        assert(ii.size()==idx.size() and jj==idx.size())
        limits=new_cuts
        arr[Mesh.ARRAY_VERTEX]=vv
        arr[Mesh.ARRAY_NORMAL]=nn
        arr[Mesh.ARRAY_COLOR]=cc
        arr[Mesh.ARRAY_TEX_UV]=uu
        arr[Mesh.ARRAY_INDEX]=ii
        var imp:=ImporterMesh.new()
        imp.add_surface(Mesh.PRIMITIVE_TRIANGLES,arr)
        imp.generate_lods(31.,68.,[])
        var choices:=[]
        var lods:={}
        for j in imp.get_surface_lod_count(0):
            var dest:=imp.get_surface_lod_indices(0,j)
            var error:=imp.get_surface_lod_size(0,j)
            if title=="Footslope":continue
            if dest.size()<idx.size()*.125 or dest.size()>idx.size()*.96: continue
            lods[error]=dest
            choices.append("%d @ %.5f"%[dest.size()/3,error])
        var mesh:=ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],lods)
        mesh.resource_name=title
        mesh.set_meta(&"ties",tie)
        mesh.set_meta(&"cuts",limits)
        mesh.set_meta(&"names",tags)
        outputs.append(mesh)
        print(title," V=",vv.size()," breaks=",split," tris=",idx.size()/3," LODs ",choices)
    pack.set_meta(&"tiles",outputs)
    pack.set_meta(&"shells",bodies)
    assert(ResourceSaver.save(pack,DEST,ResourceSaver.FLAG_COMPRESS)==OK)
    print("Pack ",FileAccess.get_size(DEST)," bytes; bodies: ",bodies.size())
    quit()
