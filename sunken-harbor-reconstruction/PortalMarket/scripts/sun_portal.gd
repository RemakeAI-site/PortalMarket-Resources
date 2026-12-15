extends RefCounted
## A cut coastal ashlar ring over the original home portal. Real wedge
## joints, a weather lip and its own geometry; no change to activation.
const STONES := ["8f9381","a0a697","858973","9d9f83","949078","868f89"]

static func build(a,frame:Node3D,q:int) -> void:
	var rim:Node3D=a.group(frame)
	rim.name="SaltGateReturn"
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in 15:
		var t0:float=float(i)*PI/15.0+.009
		var t1:float=float(i+1)*PI/15.0-.009
		var col:=Color(STONES[i%STONES.size()])
		var inner0:=_point(t0,Vector2(1.28,1.40))
		var inner1:=_point(t1,Vector2(1.28,1.40))
		var outside0:=_point(t0,Vector2(1.73,1.84))
		var outside1:=_point(t1,Vector2(1.73,1.84))
		_wedge(st,inner0,inner1,outside0,outside1,col)
	st.generate_normals()
	var stone:=MeshInstance3D.new()
	stone.name="SaltWedgeMasonry"
	stone.mesh=st.commit()
	var finish:=StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo=true
	finish.vertex_color_is_srgb=true
	finish.roughness=.89
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	stone.material_override=finish
	rim.add_child(stone)
	for s:float in [-1.,1.]:
		var x:=s*1.51
		a.part(rim,"cap",Vector3(x,.115,0),Vector3(.96,.234,1.18),"707a70")
		for j:int in 4:
			a.box(rim,Vector3(x,.349+j*.285,0),Vector3(.47+(j%2)*.035,.268,.70),STONES[(j+int(s>0))%STONES.size()])
		a.box(rim,Vector3(x,1.412,0),Vector3(.57,.102,.774),"aaa58b")
		a.box(rim,Vector3(x,.514,-.37),Vector3(.334,.102,.063),"335c60")
		a.box(rim,Vector3(x,.851,-.375),Vector3(.27,.239,.047),"6a7769")
		a.part(rim,"cap",Vector3(x,.851,-.428),Vector3(.108,.061,.108),"b09a68",Vector3(PI*.5,0,0))
		# Tide-stained bronze anchor relief and wrapped fender behind the lintel.
		var anchor:=Vector3(x,.958,-.419)
		a.ring(rim,anchor+Vector3(0,.114,0),.075,"b49a67",PI*.5)
		a.beam(rim,anchor+Vector3(0,.078,0),anchor+Vector3(0,-.137,0),.032,"a28756")
		a.beam(rim,anchor+Vector3(-.096,.034,0),anchor+Vector3(.096,.034,0),.025,"b49a67")
		for arm:float in [-1.,1.]:
			var hinge:=anchor+Vector3(arm*.069,-.12,0)
			var tip:=anchor+Vector3(arm*.119,-.056,0)
			a.beam(rim,anchor+Vector3(0,-.137,0),hinge,.026,"b49a67")
			a.beam(rim,hinge,tip,.029,"b49a67")
			a.beam(rim,tip,tip+Vector3(-arm*.057,.012,0),.024,"a28756")
		for i:int in (3 if q>0 else 2):
			var d:=.379+.027*i
			a.box(rim,Vector3(x,d,.371),Vector3(.523,.022,.025),"9b805c",Vector3(0,0,.036*(i-1)))
			a.box(rim,Vector3(x+s*.257,d+.013,0),Vector3(.025,.022,.766),"9b805c",Vector3(.037*(i-1),0,0))
		a.box(rim,Vector3(x,.158,-.42),Vector3(.52,.086,.149),"536960")
		a.solid(rim,Vector3(x,.66,0),Vector3(.47,1.32,.65))
		if q>0:
			for i:int in 5:
				var v:=Vector3(x+sin((i+1)*2.9)*.21,.17+i*.112,-.362-cos(i*1.9)*.021)
				a.part(rim,"cap",v,Vector3(.066,.049,.048),["c7b99a","8d9986","b8ad94"][i%3],Vector3(PI*.41,0,.21*i))
	a.box(rim,Vector3(0,2.99,-.395),Vector3(1.45,.29,.082),"294347")
	a.box(rim,Vector3(0,2.862,-.441),Vector3(1.38,.021,.021),"b49a67")
	for x:float in [-.651,.651]: a.part(rim,"cap",Vector3(x,2.993,-.454),Vector3(.063,.030,.063),"b49a67",Vector3(PI*.5,0,0))
	var label: Label3D=a.label(rim,Vector3(0,2.99,-.455),"В МАГАЗИН",.0041,"f5ead2",PI)
	label.font_size=36
	label.outline_size=3
	label.visibility_range_end=18
	a.batch(rim)

static func _point(t:float,r:Vector2) -> Vector2:
	return Vector2(cos(t)*r.x,1.39+sin(t)*r.y)

static func _wedge(s:SurfaceTool,i0:Vector2,i1:Vector2,o0:Vector2,o1:Vector2,c:Color) -> void:
	var a:=Vector3(i0.x,i0.y,-.355)
	var b:=Vector3(i1.x,i1.y,-.355)
	var e:=Vector3(o0.x,o0.y,-.389)
	var f:=Vector3(o1.x,o1.y,-.389)
	var A:=Vector3(i0.x,i0.y,.308)
	var B:=Vector3(i1.x,i1.y,.308)
	var E:=Vector3(o0.x,o0.y,.342)
	var F:=Vector3(o1.x,o1.y,.342)
	_quad(s,a,e,f,b,c)
	_quad(s,A,B,F,E,c.darkened(.13))
	_quad(s,e,E,F,f,c.lightened(.10))
	_quad(s,a,b,B,A,c.darkened(.21))
	_quad(s,a,A,E,e,c.darkened(.08))
	_quad(s,b,f,F,B,c.darkened(.11))

static func _quad(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,colour:Color) -> void:
	for v:Vector3 in [a,b,c,a,c,d]:
		s.set_color(colour)
		s.add_vertex(v)
