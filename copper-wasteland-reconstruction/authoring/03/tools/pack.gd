extends SceneTree
# Validate the compiled index streams before baking native surfaces. Every tile
# shares one opaque material; the two coarser LODs reuse vertex buffers.
const Basin:=preload("res://scripts/cpr_terrain.gd")
var top:={}
var base_col:PackedColorArray
var base_n:PackedVector3Array
var base_uv:PackedVector2Array
func _ground()->void:
	var basin:=load(Basin.RELIEF) as ArrayMesh
	var src:=basin.surface_get_arrays(0)
	base_col=src[Mesh.ARRAY_COLOR]
	base_n=src[Mesh.ARRAY_NORMAL]
	base_uv=src[Mesh.ARRAY_TEX_UV]
	var pos:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	for i in pos.size():
		if base_uv[i].x>1.5:continue
		var p:=pos[i]
		top[roundi((p.x+26.)*2.)+105*roundi((p.z+33.)*2.)]=i

# Keep surface colour, iron fraction, road fraction, grain and the terrain
# normals continuous across the rims. Only the crests displace the normal.
func _wind(v:PackedVector3Array,n:PackedVector3Array,c:PackedColorArray,u:PackedVector2Array)->void:
	for j in v.size():
		var p:=v[j]
		var a:float=(p.x+26.)*2.
		var b:float=(p.z+33.)*2.
		var southwest:=floori(a)+floori(b)*105
		a-=floorf(a)
		b-=floorf(b)
		var triangle:=PackedInt32Array([southwest,southwest+1,southwest+105])
		if a+b>1.:
			triangle[0]=southwest+106
			var save:=a
			a=1.-b
			b=1.-save
		var weights:=[1.-a-b,a,b]
		var tint:=Color(0.,0.,0.,0.)
		var uv:=Vector2.ZERO
		var normal:=Vector3.ZERO
		for k in 3:
			var key:=triangle[k]
			if not top.has(key):
				for q in [1,-1,105,-105,104,-104,106,-106,210,-210]:
					if top.has(key+q):
						key+=q
						break
			if not top.has(key):push_error("outside ground at "+str(p));continue
			var m:int=top[key]
			tint+=base_col[m]*weights[k]
			uv+=base_uv[m]*weights[k]
			normal+=base_n[m]*weights[k]
		var offset:=p.y-Basin.height(p.x,p.z)
		if u[j].x< -1.5:
			var t:=smoothstep(.002,.084,offset)
			n[j]=normal.lerp(n[j],t*.63).normalized()
			c[j]=tint.lerp(Color(.83,.538,.329),t*.33)
		else:
			n[j]=normal.normalized()
			c[j]=tint*clampf(.43+c[j].r*.541,.68,.895)
		u[j]=uv

func _initialize()->void:
	_ground()
	var base:=OS.get_cmdline_user_args()[0]
	var f:=FileAccess.open(base.path_join("proofs/detail.bin"),FileAccess.READ)
	if not f: quit(4);return
	var tiles:Array=[]
	var kit:=Resource.new()
	var total:=0
	var faces:=0
	var bad:=0
	var dropped:=0
	var very_small:=0
	for group in f.get_32():
		var key:=f.get_buffer(f.get_32()).get_string_from_ascii()
		var nv:=f.get_32()
		var v:=f.get_buffer(nv*12).to_vector3_array()
		var n:=f.get_buffer(nv*12).to_vector3_array()
		var c:=f.get_buffer(nv*16).to_color_array()
		var u:=f.get_buffer(nv*8).to_vector2_array()
		if key=="WindReads":_wind(v,n,c,u)
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=n
		arrays[Mesh.ARRAY_COLOR]=c
		arrays[Mesh.ARRAY_TEX_UV]=u
		for j in nv:
			if not v[j].is_finite() or (absf(n[j].length()-1.)>.005):bad+=1
		total+=nv
		var lods:={}
		for tier in 3:
			var idx:=f.get_buffer(f.get_32()*4).to_int32_array()
			var clean:=PackedInt32Array()
			for j in range(0,idx.size(),3):
				var a:=idx[j]
				var b:=idx[j+1]
				var d:=idx[j+2]
				var cross:Vector3=(v[d]-v[a]).cross(v[b]-v[a])
				if cross.length()<.000001: very_small+=1;continue
				var normal:Vector3=(n[a]+n[b]+n[d])*.33333
				if cross.normalized().dot(normal)<.04:
					dropped+=1;continue
				clean.append(a);clean.append(b);clean.append(d)
			if tier==0:
				arrays[Mesh.ARRAY_INDEX]=clean
				faces+=clean.size()/3
			else:lods[[0.,.0087,.0195][tier]]=clean
		var mesh:=ArrayMesh.new()
		mesh.resource_name=key
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{} if key=="WindReads" else lods)
		tiles.append(mesh)
		print(key," ",mesh.get_aabb()," / faces ",arrays[Mesh.ARRAY_INDEX].size()/3,", ",lods[.0087].size()/3,", ",lods[.0195].size()/3)
	var image:=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,f.get_buffer(128*128*4))
	image.generate_mipmaps()
	kit.set_meta(&"grain",image)
	kit.set_meta(&"tiles",tiles)
	kit.set_meta(&"triangles",faces)
	var dest:=base.path_join("scripts/cpr_detail_remnants.res")
	if f.get_position()!=f.get_length() or bad or dropped>90:printerr("Bake failed ",bad," invalid ",dropped," dropped");quit(1);return
	var rc:=ResourceSaver.save(kit,dest,ResourceSaver.FLAG_COMPRESS)
	print("ID 6 • ",tiles.size()," sections, ",total," vertices, ",faces," triangles, ",bad," invalid, ",very_small," tiny and ",dropped," occluded slivers pruned. ",FileAccess.get_size(dest)," bytes ",error_string(rc))
	quit(rc)
