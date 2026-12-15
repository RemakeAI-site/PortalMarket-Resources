extends "res://scripts/portal_goods_mesh.gd"
## Short-lived hand tools and state surfaces share the in-game mesh baker;
## no disc over the patch, screen-space reward fake or per-flower script.
const Showcase=preload("res://scripts/expedition_products.gd")
const H=preload("res://scripts/amg_hybrid.gd")
func finish_for(c:Color)->Vector4:
	if c.v>.9 and c.g>.78:return FINISH.LUMEN
	if c.g>c.r*1.12 or c.b>c.r*1.17:return FINISH.CRYSTAL
	if c.v>.58 and c.r>c.g*1.18:return FINISH.BRASS
	return FINISH.STONE

func piece(kind:String,k:=0)->MeshInstance3D:
	var key:=kind+":"+str(k)
	if not cache.has(key):
		enhanced=false
		mesh_builder=SurfaceTool.new()
		mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"grit":_inlay(k==1)
			"knot":_thread(k)
			"brush":_wand(k)
			"pollen":_drift(k)
			"crest":_wreath(k)
			"pour":_cascade(k)
			"seal":_seal(k)
		mesh_builder.index()
		cache[key]=mesh_builder.commit()
		mesh_builder=null
	if not material:material=Showcase.product_material()
	var inst:=MeshInstance3D.new()
	inst.mesh=cache[key]
	inst.name="Garden_"+kind
	inst.material_override=material
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end=6.9
	inst.visibility_range_end_margin=.42
	return inst

func _inlay(wet:bool)->void:
	var top:=Color("34534a" if wet else "9a7354")
	for i:int in 19:
		var az:=TAU*i/19.
		var a:=Vector3(sin(az),0,cos(az))
		var b:=a.rotated(Vector3.UP,TAU/19.)
		var p:=a*(29.+2.*sin(i*1.41))+Vector3.UP*.1
		var q:=b*(29.+2.*sin((i+1)*1.41))+Vector3.UP*.1
		var r:=b*10.4+Vector3.UP*(.83+.28*cos(i+1))
		var s:=a*10.4+Vector3.UP*(.83+.28*cos(i))
		quad(p,q,r,s,shade(top,i))
		tri(Vector3.UP*.05,s,r,top.darkened(.21))
		var leaf_tip:=p.lerp(s,.22+.1*sin(i*1.25))
		diamond(leaf_tip,.65+.77*absf(sin(i*2.7)),.82+.58*absf(cos(i)),["9fe8cf","7dbab2","c2f0e2"][i%3] if wet else ["d2b776","e4cd9d","9c8356"][i%3])
		if i%2==0:
			diamond(s.lerp(p,.31)+Vector3.UP*.37,.72,.72,"eae4ab")

func _thread(k:int)->void:
	var belt:=[]
	for i:int in 29:
		var t:=i*TAU/28.
		belt.append(Vector3(12.8*sin(2*t),2.7*sin(t*3.),8.4*cos(t)))
	cord(belt,1.05,"554677",1.,5)
	diamond(belt[2]+Vector3.UP*1.,1.47,2.77,H.TINT[k])
	diamond(belt[17],1.66,2.55,"d1b3f6")

func _wand(k:int)->void:
	# A carved spoon handle and a silk brush with a cluster on the end.
	lathe(Vector3.ZERO,[[.05,.48,.48,"f7cf80"],[2.3,1.74,1.72,"ffe6a4"],[5.1,1.42,1.42,H.TINT[k]],
		[7.,1.23,1.23,"c18a54"],[8.,1.54,1.53,"e5c27f"],[9.7,1.06,1.06,"4e705d"],[22.7,.76,.76,"3a5e55"],
		[23.1,1.02,1.02,"c49459"],[24.7,.88,.88,"94ceab"],[31.,1.26,1.26,"946539"],[32.6,.53,.53,"f0cb80"]],8,.2)
	for i:int in 6:
		var p:=Vector3(cos(i*1.047),0,sin(i*1.047))
		cord([p*1.69+Vector3.UP*4.,p*.91+Vector3.UP*2.,p*1.37+Vector3.UP*.48],.33,"f7d888",.6,4)
		diamond(p*1.37+Vector3.UP*.48,.6,.81,H.TINT[k])

func _drift(k:int)->void:
	for i:int in 18:
		var p:=Vector3(10.*cos(2.42*i),i*1.2,9.*sin(i*2.42))*(.47+.47*sin(.65+i*.72))
		diamond(p,.58+.43*sin(i*2.),.88+.62*cos(i*.49),H.TINT[k] if i%2==0 else "ffeda8")

func _wreath(k:int)->void:
	for j:int in 6:
		var d:=Vector3(sin(j*TAU/6.),0,cos(j*TAU/6.))
		leaf(d*.8,d*8.46+Vector3.UP*(2.5+.72*sin(j)),1.68,H.TINT[k],.84)
		diamond(d*8.75+Vector3.UP*2.3,.52,.9,"fff6b8")

func _cascade(k:int)->void:
	for j:int in 4:
		var d:=Vector3(sin(j*TAU/4.),0,cos(j*TAU/4.))
		cord([d*2.13,d*1.37+Vector3.UP*9.,d*1.13+Vector3.UP*18.6],1.16,"ffc25d" if k==0 else "ffde7d",.75,5)

func _seal(k:int)->void:
	if k==0:
		for j:int in 5:
			var d:=Vector3(sin(j*TAU/5.),0,cos(j*TAU/5.))
			var s:=Vector3(d.z,0,-d.x)
			var points:=[d*1.31,d*6.+s*2.37,d*11.74,d*6.-s*2.37]
			for i:int in 4:
				tri(points[i],points[(i+1)%4],d*5.+Vector3.UP*2.,Color("ffd585"))
				cord([points[i],points[(i+1)%4]],.53,"a6592e",1.,4)
	else:
		lathe(Vector3.ZERO,[[0.,9.,9.],[1.,11.,11.],[2.,8.,8.]].map(func(row:Array):return row+["faad4f"]),6)
		diamond(Vector3.UP*2.,4.11,4.1,"fff1a7")
