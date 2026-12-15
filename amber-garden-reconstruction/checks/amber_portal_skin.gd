extends SceneTree
# Skin continuity only: every face edge joins exactly two triangles, no orphan
# seam ring, zero-area polygon, or degenerate snapped transition.
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_test")
func ck(ok:bool,fault:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("AMG PORTAL SKIN FAIL: ",fault)
func point(raw:Vector3)->String:
	var at:=Vector3i((raw*100000.).round())
	return "%d/%d/%d"%[at.x,at.y,at.z]
func edge(a:Vector3,b:Vector3)->String:
	var u:=point(a)
	var v:=point(b)
	return u+"~"+v if u<v else v+"~"+u
func _test()->void:
	var art:=load("res://scripts/amg_portal.gd") as Script
	for q:int in [0,2]:
		for side:float in [-1.,1.]:
			for phase:float in [0.,.51,1.08]:
				var builder:=SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				art.root_strand(builder,side,.0,phase,q)
				var result:=builder.commit()
				var arrays:=result.surface_get_arrays(0)
				var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
				var seen:Dictionary={}
				var triangles:=(indices.size() if not indices.is_empty() else vertices.size())/3
				var nonzero:=true
				for f:int in triangles:
					var pts:Array[Vector3]=[]
					for j:int in 3:
						var i:=f*3+j
						pts.append(vertices[indices[i] if not indices.is_empty() else i])
					nonzero=nonzero and (pts[1]-pts[0]).cross(pts[2]-pts[0]).length_squared()>1e-14
					for j:int in 3:
						var id:=edge(pts[j],pts[(j+1)%3])
						seen[id]=int(seen.get(id,0))+1
				var open:=seen.values().count(1)
				var over:=seen.values().filter(func(n):return n>2).size()
				ck(nonzero and triangles>170,"nondegenerate q=%s side=%s phase=%s"%[q,side,phase])
				ck(open==0 and over==0,"watertight q=%s side=%s phase=%s: %s gaps, %s overlaps"%[q,side,phase,open,over])
	print("AMG PORTAL SKIN ",checks-failures,"/",checks)
	quit(failures)
