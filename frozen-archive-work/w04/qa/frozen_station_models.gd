extends SceneTree
# Offline modeller: godot --headless --path . -s qa/frozen_station_models.gd
# One area at a time; all dimensions in metres. Only .res and runtime ship.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const I := Basis.IDENTITY
const BOTH := [-1.,1.]
const COAL := Color("172434")
const IRON := Color("344858")
const STEEL := Color("647f90")
const TIN := Color("abc6ce")
const PALE := Color("e8e4c9")
const MILK := Color("fff3cf")
const ORANGE := Color("e05c35")
const TANGERINE := Color("f0743d")
const VERMILION := Color("b43f2d")
const GARNET := Color("732922")
const GOLD := Color("efad46")
const LARCH := Color("ad6635")
const AMBER := Color("ffd783")
const BRASS := Color("cf8e3f")
const LIT := Color("ffedbe")
const JADE := Color("80f6dc")
const TEAL := Color("266873")
const SLATE := Color("3c667f")
const ICE := Color("a1cede")
const SNOW := Color("e6f4f9")
const INK := Color("0d1b25")

const PAINT := 0.
const WOOD := .2
const ZINC := .4
const POWDER := .6
const FROST := .8
const LIGHT := 1.

const ENAMEL := """
shader_type spatial;
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec3 base = COLOR.rgb;
	float mode = COLOR.a;
	float alloy = step(.3,mode)*(1.-step(.5,mode));
	float rime = step(.5,mode)*(1.-step(.9,mode));
	float glass_ice = step(.7,mode)*(1.-step(.9,mode));
	float larch = step(.1,mode)*(1.-step(.3,mode));
	float lamp = step(.9,mode);
	vec2 p = UV;
	vec2 s = p*mix(vec2(.63,.53),vec2(2.4,.28),larch);
	float noise = texture(finish,s).r-.5;
	float stipple = texture(finish,vec2(p.x*3.1,p.y*4.5)).r-.5;
	float anti = 1.-smoothstep(.012,.065,max(fwidth(p.x),fwidth(p.y)));
	float grain = sin(p.x*141.+noise*9.3+1.6*sin(s.y*7.));
	float scratches = smoothstep(.18,.34,stipple+.35*noise)*anti;
	base *= 1.+noise*mix(.17,.48,larch)+stipple*.08+grain*larch*.047*anti;
	base = mix(base,vec3(.69,.75,.76),scratches*(.07+.21*alloy));
	base += rime*vec3(.38,.47,.56)*(stipple*.17+noise*.35);
	base = clamp(base, vec3(.005), vec3(1.));
	ALBEDO = OUTPUT_IS_SRGB?base:pow(base,vec3(2.2));
	METALLIC = .08+.52*alloy;
	ROUGHNESS = clamp(.58-.23*alloy+.26*rime-.53*glass_ice+.14*larch+noise*.38,.19,1.);
	SPECULAR = .31+.12*alloy;
	EMISSION = ALBEDO*(.043+.045*larch+.11*glass_ice+.84*lamp);
}
"""
const PANE := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec2 edge=min(UV2,1.0-UV2);
	float field=texture(finish,UV*vec2(1.6,1.1)).r;
	float cold=texture(finish,UV*vec2(4.4,6.1)).r;
	float d=min(edge.x,edge.y*.8);
	float frost=1.-smoothstep(-.003,.085,d-.092*(field-.45)-.035*(cold-.55)-.032*(1.-UV2.y));
	float angle=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 sky=mix(vec3(.26,.55,.69),vec3(.89,.97,1.),frost);
	ALBEDO=OUTPUT_IS_SRGB?sky:pow(sky,vec3(2.2));
	ALPHA=.115+frost*.49+angle*.22;
	ROUGHNESS=.21+frost*.55;
	SPECULAR=.38;
	EMISSION=ALBEDO*.08;
}
"""
class Ribbon:
	var pos:=PackedVector3Array()
	var normal:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var edge:=PackedVector2Array()
	var ink:=PackedColorArray()
	var idx:=PackedInt32Array()
	func add(points:PackedVector3Array,n:Vector3,c:Color,surface:float,custom_uv:bool)->void:
		var first:=pos.size()
		var tri:=points.size()==3
		var face:Vector3=(points[1]-points[0]).cross(points[2]-points[0]).normalized()
		if face.length_squared()<.3: return
		var reverse:=face.dot(n)<0.
		if reverse:face=-face
		var nn:=face.abs()
		c.a=surface
		var corner:=0
		for p in points:
			pos.append(p); normal.append(face); ink.append(c)
			uv.append(Vector2(p.x,p.z) if nn.y>maxf(nn.x,nn.z) else (Vector2(p.z,p.y) if nn.x>nn.z else Vector2(p.x,p.y)))
			if custom_uv: edge.append(Vector2(float(corner==1 or corner==2),float(corner>=2)))
			corner+=1
		idx.append(first); idx.append(first+1 if reverse else first+2); idx.append(first+2 if reverse else first+1)
		if not tri:
			idx.append(first); idx.append(first+2 if reverse else first+3); idx.append(first+3 if reverse else first+2)
	func save_obj(parent:Node3D,key:String,mat:Material,origin:Vector3=Vector3.ZERO)->MeshInstance3D:
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_NORMAL]=normal
		a[Mesh.ARRAY_COLOR]=ink;a[Mesh.ARRAY_TEX_UV]=uv
		if not edge.is_empty():a[Mesh.ARRAY_TEX_UV2]=edge
		a[Mesh.ARRAY_INDEX]=idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.resource_name=key
		var obj:=MeshInstance3D.new()
		obj.name=key
		obj.mesh=mesh
		obj.position=origin
		obj.material_override=mat
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(obj)
		print(key," : ",idx.size()/3," triangles")
		return obj

var assembly:=Node3D.new()
var paint:=ShaderMaterial.new()
var glass:=ShaderMaterial.new()
var lab:StaticBody3D
var obs:StaticBody3D
var rng:=RandomNumberGenerator.new()
var framing:=Ribbon.new()
var small:=Ribbon.new()
var panes:=Ribbon.new()
var m:=framing
var t:=Transform3D.IDENTITY
var parent:StaticBody3D
func _initialize()->void:
	rng.seed=5029017
	assembly.name="PolarResearch"
	lab=body(assembly,"Laboratory",Vector3(-15,0,-1.4))
	obs=body(assembly,"NorthernLookout",Vector3(-12.4,1.42,-23.3))
	_materials()
	_station()
	_lookout()
	_own(assembly)
	var model:=PackedScene.new()
	var result:=model.pack(assembly)
	assert(result==OK)
	result=ResourceSaver.save(model,"res://scripts/frozen_station_models.res",ResourceSaver.FLAG_COMPRESS)
	assert(result==OK)
	assembly.free()
	quit()

func _own(p:Node)->void:
	for child in p.get_children():
		child.owner=assembly
		_own(child)
func _materials()->void:
	var noise:=FastNoiseLite.new()
	noise.seed=504
	noise.frequency=.037
	noise.fractal_octaves=5
	noise.fractal_gain=.64
	var tile:=noise.get_seamless_image(192,192,false,false,.15)
	tile.convert(Image.FORMAT_L8)
	tile.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(tile)
	tex.resource_name="Cast iron, powder and larch grain"
	for surface in [paint,glass]:
		var shader:=Shader.new()
		shader.code=ENAMEL if surface==paint else PANE
		surface.shader=shader
		surface.resource_name="Sleet-proof enamel" if surface==paint else "Triple glazing, ice bloom"
		surface.set_shader_parameter("finish",tex)

func body(holder:Node3D,key:String,p:Vector3)->StaticBody3D:
	var b:=StaticBody3D.new()
	holder.add_child(b); b.name=key;b.position=p
	b.collision_layer=1;b.collision_mask=0
	return b
func block(p:Vector3,d:Vector3,r:Basis=I)->void:
	var hull:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=d;hull.shape=shape
	hull.transform=t*Transform3D(r,p)
	parent.add_child(hull)
func label(p:Vector3,s:String,px:float,col:Color,yaw:=0.,range_max:=23.)->void:
	var tag:=Label3D.new()
	tag.name="Plate%02d"%parent.get_child_count()
	tag.text=s; tag.pixel_size=px/64.;tag.font_size=64
	tag.modulate=col;tag.outline_size=0
	tag.double_sided=false
	tag.transform=t*Transform3D(Basis(Y,yaw),p)
	tag.visibility_range_end=range_max
	tag.visibility_range_end_margin=1.
	parent.add_child(tag)
func lamp(p:Vector3,r:float,e:float,col:=AMBER)->void:
	var beacon:=OmniLight3D.new()
	beacon.position=t*p;beacon.omni_range=r;beacon.omni_attenuation=1.58
	beacon.light_energy=e;beacon.light_color=col;beacon.shadow_enabled=false
	beacon.distance_fade_enabled=true;beacon.distance_fade_begin=12.;beacon.distance_fade_length=6.
	parent.add_child(beacon)
func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,aim:Vector3,col:Color,kind:=PAINT)->void:
	m.add(PackedVector3Array([t*a,t*b,t*c,t*d]),t.basis*aim,col,kind,m==panes)
func tri(a:Vector3,b:Vector3,c:Vector3,aim:Vector3,col:Color,kind:=PAINT)->void:
	m.add(PackedVector3Array([t*a,t*b,t*c]),t.basis*aim,col,kind,false)
func panel(p:Vector3,x:Vector3,y:Vector3,aim:Vector3,col:Color,kind:=PAINT)->void:
	face(p-x-y,p+x-y,p+x+y,p-x+y,aim,col,kind)
func box(p:Vector3,size:Vector3,col:Color,kind:=PAINT,r:=I)->void:
	var a:=r.x*(size.x*.5)
	var b:=r.y*(size.y*.5)
	var c:=r.z*(size.z*.5)
	for h in BOTH:
		panel(p+a*h,b,c,a*h,col,kind)
		panel(p+b*h,c,a,b*h,col,kind)
		panel(p+c*h,a,b,c*h,col,kind)

# Warm-rolled frame extruded from a chamfered section. Facets are distinct;
# a recess, curb or door pad is a single closed profile, not overlaid planes.
func bevel(p:Vector3,size:Vector3,r:float,col:Color,kind:=PAINT,rot:=I)->void:
	var x:=size.x*.5;var y:=size.y*.5;var z:=rot.z*size.z*.5
	var pts:=PackedVector3Array()
	var w:=minf(r,minf(x,y)*.97)
	for v in [Vector2(x-w,y),Vector2(-x+w,y),Vector2(-x,y-w),Vector2(-x,-y+w),Vector2(-x+w,-y),Vector2(x-w,-y),Vector2(x,-y+w),Vector2(x,y-w)]:
		pts.append(p+rot.x*v.x+rot.y*v.y)
	for i in 8:
		var a:=pts[i];var b:=pts[(i+1)%8]
		face(a-z,b-z,b+z,a+z,a+b-2.*p,col.darkened(.09),kind)
		tri(a+z,b+z,p+z,z,col,kind)
		tri(a-z,b-z,p-z,-z,col,kind)
func axial(axis:Vector3)->Basis:
	var z:=axis.normalized()
	var x:Vector3=Y.cross(z).normalized() if absf(z.y)<.98 else Z.cross(z).normalized()
	return Basis(x,z.cross(x).normalized(),z)
func beam(a:Vector3,b:Vector3,w:float,d:float,col:Color,kind:=PAINT)->void:
	box((a+b)*.5,Vector3(w,d,a.distance_to(b)),col,kind,axial(b-a))
func pipe(a:Vector3,b:Vector3,r:float,col:Color,kind:=ZINC,n:=8,rb:=-1.,caps:=true)->void:
	if rb<0.:rb=r
	var basis:=axial(b-a)
	for i in n:
		var aa:=TAU*i/n
		var bb:=TAU*(i+1)/n
		var u:=basis.x*cos(aa)+basis.y*sin(aa)
		var v:=basis.x*cos(bb)+basis.y*sin(bb)
		if rb>.0001: face(a+u*r,a+v*r,b+v*rb,b+u*rb,u+v,col,kind)
		else: tri(a+u*r,a+v*r,b,u+v,col,kind)
		if caps:
			tri(a,a+u*r,a+v*r,a-b,col,kind)
			if rb>.0001:tri(b,b+u*rb,b+v*rb,b-a,col,kind)
func ring(p:Vector3,axis:Vector3,r:float,w:float,col:Color,kind:=ZINC,n:=18)->void:
	var rot:=axial(axis)
	var u:=rot.x
	for i in n:
		var a:=TAU*(i+1)/n
		var v:=rot.x*cos(a)+rot.y*sin(a)
		pipe(p+u*r,p+v*r,w,col,kind,5,-1.,false)
		u=v
func tube(pts:Array,r:float,col:Color,kind:=ZINC,n:=8)->void:
	for i in pts.size()-1:
		pipe(pts[i],pts[i+1],r,col,kind,n)
		if i<pts.size()-2:
			var dir:Vector3=(pts[i+1]-pts[i]).normalized()
			pipe(pts[i+1]-dir*r*.76,pts[i+1]+dir*r*.33,r*1.17,STEEL,ZINC,n)
func pane(p:Vector3,w:float,h:float)->void:
	var previous:=m
	m=panes
	panel(p,X*w*.5,Y*h*.5,Z,ICE,FROST)
	m=previous
func bolt(p:Vector3,r:=.032,col:=TIN)->void:
	var previous:=m;m=small
	pipe(p,p+Z*.018,r,col,ZINC,6)
	m=previous
func close_zone()->void:
	framing.save_obj(parent,"Structure",paint)
	if not small.pos.is_empty():small.save_obj(parent,"NearDetail",paint)
	if not panes.pos.is_empty():panes.save_obj(parent,"ThermalGlass",glass)
	framing=Ribbon.new();small=Ribbon.new();panes=Ribbon.new();m=framing
	t=Transform3D.IDENTITY
