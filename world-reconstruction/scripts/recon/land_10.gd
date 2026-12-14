extends RefCounted

# C-10 | The inhabited longitude. Everything is baked into opaque, separately
# culled arrays at mount time. No animated nodes, extra light/shadow passes,
# collision, save data or changes to the earlier hall, sky, gates and fittings.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BLACK := Color("111d2500")
const SEAL := Color("20323800")
const STEEL := Color("53696700")
const GREEN := Color("34615e00")
const MOSS := Color("78a59900")
const CREAM := Color("decba400")
const PEARL := Color("efdeb900")
const GOLD := Color("cf925300")
const COACH := Color("b8492900")
const SAFFRON := Color("f37a3700")
const FLAX := Color("ffdb9ffa")
const AMBER := Color("efa355eb")
const AQUA := Color("b4dfcfed")
const NIGHT := Color("233c4997")
const SILK := Color("4765606c")
const GLASS := Color("965d3bbb")
const BOTH := [-1.0,1.0]
const PERIMETER = preload("res://scripts/world_perimeter.gd")
const FINISH := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D brushed : filter_linear_mipmap,repeat_enable;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){
    world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    world_n = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment(){
    vec3 n=normalize(world_n);
    vec3 v=normalize(CAMERA_POSITION_WORLD-world_p);
    n*=dot(n,v)<0.?-1.:1.;
    float key=max(0.,dot(n,vec3(-.625,.671,.397)));
    float sky=.5+.5*n.y;
    float rim=1.-abs(dot(n,v));
    vec2 p=vec2(world_p.x+.73*world_p.z,world_p.y+.19*world_p.z);
    float brushed_tone=texture(brushed,p*vec2(.73,1.51)).r;
    float occlusion=.81+.19*smoothstep(.03,1.3,world_p.y);
    vec3 shade=vec3(.49,.53,.56)+vec3(.38,.343,.285)*key+sky*.16;
    vec3 enamel=COLOR.rgb*shade*(.51+.54*brushed_tone)*occlusion;
    enamel+=vec3(.10,.125,.129)*rim*rim*rim;
    enamel+=vec3(.13,.105,.085)*pow(max(0.,dot(reflect(-v,n),vec3(-.625,.671,.397))),26.);
    ALBEDO=mix(enamel,COLOR.rgb,COLOR.a);
}
"""

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var inks := PackedColorArray()
var indices := PackedInt32Array()
var paint := ShaderMaterial.new()
var pose := Transform3D.IDENTITY
var holder:Node3D
var q:int

static func build(root: Node3D, app, quality: int) -> void:
	if not is_instance_valid(root) or root.has_node("OrbitalSettlement"): return
	if app != null and int(app.s.world) != 10: return
	var kit = new()
	kit.create(root,clampi(quality,0,2))

func create(root:Node3D, quality:int) -> void:
	q=quality
	holder=Node3D.new()
	holder.name="OrbitalSettlement"
	root.add_child(holder)
	paint.shader=Shader.new()
	paint.shader.code=FINISH
	paint.set_shader_parameter("brushed",load("res://portal_surfaces/textures/field_finish/metal_tone.png"))
	var line:=PERIMETER.outline(10)
	for i in line.size():
		skin(line[i],line[(i+1)%line.size()],i)
		if i==6 or i==12 or i==18 or i==23: emit("PressureSeam%02d"%i)
	observation_ring()
	emit("DawnWheel")
	control_tower()
	emit("ApproachControl")
	habitat(Vector3(16.61,2.14,-6.14),1.0)
	crew_gallery()
	emit("CabinTwoAndMess")
	habitat(Vector3(-16.61,2.14,-5.15),-1.0)
	freight()
	emit("PortsideCargo")
	navigation()
	emit("DockingApron")
	rear_lock()
	emit("Vestibule")

func emit(title:String) -> void:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=inks
	a[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mi:=MeshInstance3D.new()
	mi.name=title
	mi.mesh=mesh
	mi.material_override=paint
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	verts=PackedVector3Array()
	normals=PackedVector3Array()
	inks=PackedColorArray()
	indices=PackedInt32Array()
	pose=Transform3D.IDENTITY

func place(p:Vector3,yaw:=0.,pitch:=0.,roll:=0.) -> void:
	pose=Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),p)

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:Color,top:Color=Color.TRANSPARENT) -> void:
	var n:=pose.basis*((b-a).cross(d-a)).normalized()
	var i:=verts.size()
	verts.append(pose*a); verts.append(pose*b); verts.append(pose*c); verts.append(pose*d)
	normals.append(n); normals.append(n); normals.append(n); normals.append(n)
	if top==Color.TRANSPARENT: top=t
	inks.append(t); inks.append(t); inks.append(top); inks.append(top)
	indices.append(i); indices.append(i+2); indices.append(i+1)
	indices.append(i); indices.append(i+3); indices.append(i+2)

func rect(p:Vector3,w:float,h:float,ink:Color,roll:=0.,top:=Color.TRANSPARENT) -> void:
	var x:=Vector3(cos(roll),sin(roll),0)*(.5*w)
	var y:=Vector3(-sin(roll),cos(roll),0)*(.5*h)
	face(p-x-y,p+x-y,p+x+y,p-x+y,ink,top)

func block(p:Vector3,w:float,h:float,depth:float,t:Color,roll:=0.) -> void:
	var x:=Vector3(cos(roll),sin(roll),0)*(.5*w)
	var y:=Vector3(-sin(roll),cos(roll),0)*(.5*h)
	var z:=Z*(.5*depth)
	face(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,t)
	face(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,t)
	face(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,t)
	face(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,t)
	face(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,t)
	face(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,t)

# Draw a formed annular strip whose front lip can protrude past its inner edge.
func hoop(c:Vector3,rx:float,ry:float,w:float,dz:float,ink:Color,count:int,lo:=0.,hi:=TAU) -> void:
	var a:=Vector3(cos(lo),sin(lo),0)
	var ro:=Vector3(rx,ry,0)
	var ri:=Vector3(rx-w,ry-w,0)
	for j in count:
		var theta:=lerpf(lo,hi,float(j+1)/count)
		var b:=Vector3(cos(theta),sin(theta),0)
		face(c+ro*a,c+ro*b,c+ri*b+Z*dz,c+ri*a+Z*dz,ink)
		a=b

func axle(a:Vector3,b:Vector3,r:float,end:float,ink:Color,count:=10) -> void:
	var f:=(b-a).normalized()
	var x:=f.cross(Y if absf(f.y)<.9 else X).normalized()
	var y:=f.cross(x)
	var u:=x
	for j in count:
		var t:=float(j+1)/count*TAU
		var v:=x*cos(t)+y*sin(t)
		face(a+u*r,a+v*r,b+v*end,b+u*end,ink)
		u=v

# An offset outline following the actual collision polygon.  All lower panels
# end within its 15 cm lip; no rails project into the playable passages.
func skin(a:Vector2,b:Vector2,i:int) -> void:
	var m:=(a+b)*.5
	var u:=(a-b).normalized()
	place(Vector3(m.x,0,m.y),-atan2(u.y,u.x))
	var width:=a.distance_to(b)
	var h:=2.49
	if i>=10 and i<=14: h=3.48
	elif i==0: h=2.87
	elif i in [3,4,5,6,7,8,17,18,19,20,21,22]: h=2.95
	block(Vector3(0,h*.5,-.136),width+.036,h,.31,SEAL)
	block(Vector3(0,h-.081,-.095),width+.055,.16,.41,STEEL)
	rect(Vector3(0,h-.117,.116),width-.09,.038,GOLD)
	block(Vector3(0,.222,.038),width,.235,.141,STEEL)
	rect(Vector3(0,.31,.112),width-.04,.042,COACH)
	var slots:=maxi(1,roundi(width/3.37))
	var step:=width/slots
	for j in slots:
		var n:=i*3+j
		var x:=(j+.5)*step-width*.5
		var width_in:=step-.24
		var panel_ink:=GREEN if n%4 in [0,2] else STEEL
		rect(Vector3(x,h*.5+.08,.027),width_in,h-.64,BLACK)
		rect(Vector3(x,h*.5+.09,.035),width_in-.09,h-.78,panel_ink.darkened(.29),0,panel_ink)
		var post:=Vector3(x-step*.5+.054,h*.5,.073)
		block(post,.108,h-.17,.13,CREAM if n%3==0 else GREEN)
		rect(post+Y*(.5*h-.482)+Z*.072,.093,.43,COACH)
		var v:=Vector3(x,h-.698,.042)
		rect(v,width_in-.27,.49,SEAL)
		rect(v+Y*.165+Z*.01,width_in-.35,.042,MOSS)
		if n%5==1 or i==12:
			var slots2:=5 if q>0 else 3
			for k in slots2:
				var p:=v+Vector3((k-(slots2-1)*.5)*.24,-.028,.011)
				rect(p,.155,.238,AMBER if k==1 else (AQUA if n%3!=0 else STEEL),-.23)
		else:
			rect(v+Z*.012,width_in*.58,.067,AMBER if n%3==0 else AQUA)
		if q>0:
			rect(Vector3(x,.75,.046),width_in*.65,.35,BLACK)
			for k in 3: rect(Vector3(x,.645+k*.104,.059),width_in*.63,.049,STEEL)
			for s:float in BOTH:
				rect(Vector3(x+s*(width_in*.5-.164),.658,.056),.077,.229,GOLD)
		else:
			rect(Vector3(x,.75,.048),width_in*.73,.132,SEAL)

# Wheel beyond the north glass: an off-axis centrifuge with a hollow rim,
# windowed passenger sections and a pair of pressurised access spokes.
func observation_ring() -> void:
	place(Vector3(21.75,8.48,-43.1),-.56,-.11,-.28)
	var sections:=16
	var cuts:=sections*(3 if q>0 else 2)
	hoop(Vector3(0,0,-.7),5.91,5.91,0.,1.4,GREEN,cuts)
	hoop(Vector3(0,0,-.7),4.47,4.47,0.,1.4,STEEL,cuts)
	hoop(Vector3(0,0,.7),5.91,5.91,1.44,.0,SEAL,cuts)
	hoop(Vector3(0,0,.72),5.92,5.92,.17,.08,CREAM,cuts)
	hoop(Vector3(0,0,.72),4.71,4.71,.26,.08,GOLD,cuts)
	hoop(Vector3(0,0,.82),4.57,4.57,.087,.0,AQUA,cuts)
	for i in sections:
		var angle:=TAU*i/sections
		var span:=TAU/sections
		var tint:=COACH if i%4==0 else PEARL
		hoop(Vector3(0,0,.78),5.74,5.74,.94,.06,tint,3,angle+.009,angle+span-.009)
		hoop(Vector3(0,0,.87),5.55,5.55,.54,.04,SEAL,3,angle+.027,angle+span-.027)
		var panes:=3 if q>0 else 1
		for j in panes:
			var step:=(span-.082)/panes
			var start:=angle+.041+j*step
			hoop(Vector3(0,0,.925),5.473,5.473,.36,.0,[FLAX,AQUA,AMBER,SILK][(j+i*3)%4],2,start,start+step-.019)
		if i%2==0:
			var axis:=Vector3(cos(angle),sin(angle),0)
			block(axis*5.438+Z*.62,1.51,.233,.82,GREEN,angle)
			rect(axis*5.92+Z*1.04,.316,.145,AMBER,angle)
		if i%4==0:
			var axis:=Vector3(cos(angle),sin(angle),0)
			var side:=Vector3(-sin(angle),cos(angle),0)
			block(axis*2.83,3.8,.66,.65,STEEL,angle)
			rect(axis*2.83+Z*.34,3.6,.31,CREAM,angle)
			rect(axis*2.83+Z*.36,2.97,.081,COACH,angle)
			for s:float in BOTH:
				axle(axis*1.03+side*s*.49,axis*4.4+side*s*1.07,.062,.105,GOLD,5)
				axle(axis*1.74+side*s*.36,axis*4.06+side*s*.36,.05,.05,AQUA,4)
	for k in 5:
		var r:=1.44-k*.239
		hoop(Vector3(0,0,.18+k*.178),r,r,.24,.18,[SEAL,COACH,PEARL,BLACK,AQUA][k],cuts/2)
	axle(Vector3(0,0,-1.92),Vector3(0,0,.2),.87,1.44,STEEL,16)
	axle(Vector3(0,0,.98),Vector3(0,0,1.81),.41,.016,FLAX,12)
	axle(Vector3(0,0,-1.9),Vector3(6,-11,-1.9),.61,1.03,GREEN,8)
	# Short optical alignment scales on the shoulders of the viewing arc.
	place(Vector3(15.25,1.4,-28.032))
	for s:float in BOTH:
		var c:=Vector3(5.58*s,.69,.0)
		block(c,.23,1.49,.22,GREEN)
		block(c+Y*.63,.27,.15,.25,GOLD)
		for j in 6:
			rect(c+Vector3(0,j*.16-.42,.125),.16 if j%3==0 else .085,.039,FLAX)
	# Two low upholstered seatbacks and ribbed console feet. Screens remain clear.
	for i in 4:
		var x:=(i-1.5)*2.12
		block(Vector3(x,-.415,.19),1.28,.19,.25,SEAL)
		if i in [1,2]:
			block(Vector3(x,-.46,.344),1.21,.36,.08,COACH)
			for k in 5:
				rect(Vector3(x+(k-2)*.21,-.46,.389),.022,.32,SAFFRON)

# Round control room with a projecting brow, parallel sunshades, radio dish
# and a narrow watch gallery. The cylindrical stalk lands outside the hull.
func control_tower() -> void:
	var core:=Vector3(28.4,0,-1.7)
	place(core)
	var profile:=[Vector2(2.73,.12),Vector2(1.7,3.8),Vector2(1.98,4.05),
		Vector2(2.21,4.23),Vector2(3.21,4.78),Vector2(3.24,5.08),Vector2(3.1,5.17),
		Vector2(3.3,6.59),Vector2(3.83,6.68),Vector2(3.85,6.89),Vector2(3.56,7.18),
		Vector2(2.51,7.35),Vector2(2.38,7.53),Vector2(.05,7.56)]
	var tints:=[GREEN,CREAM,COACH,STEEL,CREAM,COACH,SEAL,FLAX,COACH,PEARL,CREAM,GREEN,STEEL]
	var cuts:=20 if q>0 else 14
	for k in tints.size():
		var a:Vector2=profile[k]
		var b:Vector2=profile[k+1]
		axle(Y*a.y,Y*b.y,a.x,b.x,tints[k],cuts)
	for i in cuts:
		var t:=float(i)*TAU/cuts
		var t1:=float(i+1)*TAU/cuts
		var v:=Vector3(cos(t),0,sin(t))
		var e:=Vector3(cos(t1),0,sin(t1))
		var a:=v.lerp(e,.07)
		var b:=v.lerp(e,.93)
		var lit:=i%4!=3
		face(a*3.165+Y*5.25,b*3.165+Y*5.25,b*3.35+Y*6.49,a*3.35+Y*6.49,
			GLASS if lit else NIGHT,FLAX if lit else MOSS)
		axle(v*3.145+Y*5.12,v*3.35+Y*6.62,.069,.083,CREAM,5)
		if i%2==0:
			axle(v*1.72+Y*3.56,v*2.99+Y*4.77,.11,.14,GOLD,4)
		if q>0:
			var u:=(v+e)*.5
			axle(u*3.17+Y*5.26,u*3.32+Y*6.03,.095,.15,SEAL,4)
			var bars:=1 if i%3==0 else (3 if i%4==0 else 2)
			for k in bars:
				var p:=6.38-.13*k
				face(a*3.38+Y*p,b*3.38+Y*p,b*3.38+Y*(p+.072),a*3.38+Y*(p+.072),GREEN)
	for i in 2:
		var x:=-1.52 if i==0 else 1.48
		var p:=X*x+Z*.56
		var top:=10.83 if i==0 else 9.41
		axle(p+Y*7.37,p+Y*top,.11,.043,CREAM,6)
		for j in 3: block(p+Y*(top-.39-j*.26),1.01-.121*j,.043,.059,GOLD)
		block(p+Y*top,.126,.183,.126,SAFFRON)
		block(p+Y*(top+.122),.094,.12,.094,FLAX)
	axle(Y*7.38-Z*.43,Y*8.15-Z*.43,.48,.31,GREEN,9)
	place(core+Y*8.29-Z*.43,-1.06,-.69)
	hoop(Vector3(0,0,.68),1.48,1.48,.57,-.39,CREAM,20)
	hoop(Vector3(0,0,.29),.91,.91,.89,-.21,STEEL,20)
	hoop(Vector3(0,0,.681),1.5,1.5,.1,-.01,GOLD,20)
	for i in 3:
		var a:=TAU*i/3.
		axle(Vector3(cos(a),sin(a),.68),Z*1.33,.034,.029,COACH,4)
	axle(Z*1.19,Z*1.57,.14,.069,GOLD,8)

# Thin cradle collars, window rubbers, flexible service duct and nose shields
# line up with the old elliptical capsule and its four backlit portholes.
func habitat(c:Vector3,s:float) -> void:
	place(c)
	for end:float in BOTH:
		var z:=end*2.055
		var p:=Z*z
		var count:=28 if q>0 else 18
		hoop(p-Z*.18,2.32,1.89,-.063,.059,GOLD,count)
		hoop(p-Z*.121,2.383,1.953,0,.242,GREEN,count)
		hoop(p+Z*.121,2.383,1.953,.063,.059,CREAM,count)
		hoop(p-Z*.031,2.389,1.959,0,.062,GOLD,count)
		for side:float in BOTH:
			var corner:=p+Vector3(side*1.495,-1.65,0)
			block(corner,.492,.938,.57,STEEL,-side*.375)
			block(corner-Y*.36,.83,.225,.83,SEAL)
			rect(corner-Y*.36+Z*.421,.594,.087,GOLD)
			var foot:=p+Vector3(side*2.295,0,0)
			block(foot,.21,.576,.41,SEAL)
			rect(foot+Z*.213,.12,.352,COACH)
	# Extend the existing central exhaust into a ventilated brass escutcheon.
	var v:=Z*3.875
	hoop(v-Z*.188,.786,.796,.215,.21,CREAM,24)
	hoop(v+Z*.022,.571,.581,.063,.03,GREEN,24)
	hoop(v+Z*.055,.508,.518,.035,.01,GOLD,24)
	for i in 6:
		var t:=i*TAU/6.
		rect(v+Vector3(.621*cos(t),.633*sin(t),.021),.079,.041,STEEL,t)
	for side:float in BOTH:
		var p:=Vector3(side*.96,.14,3.47)
		hoop(p,.207,.207,.085,.19,COACH,12)
		hoop(p+Z*.19,.122,.122,.12,.029,FLAX,12)
		# A narrow longitudinal raceway below the berth windows.
		block(Vector3(side*2.07,-.816,.0),.16,.093,3.77,GOLD,side*.28)
	axle(Y*1.69,Y*2.22,.62,.56,GREEN)
	axle(Y*2.19,Y*2.36,.63,.63,CREAM)
	axle(Y*2.35,Y*2.68,.64,.41,COACH)
	axle(Y*2.67,Y*2.7,.42,.001,STEEL)
	var vent:=Y*2.52
	var join:=Vector3(s*8.72,2.52,0)
	axle(vent,join,.31,.31,CREAM)
	for i in 7:
		var from:=vent+X*(s*(.65+i*1.25))
		axle(from,from+X*(s*.17),.37,.37,COACH if i in [0,6] else GREEN)
	axle(join+Y*.1,join-Y*2.7,.53,.45,STEEL)
	for j in 4:
		var window:=c+Vector3(-s*2.29,.32,(j-1.5)*1.03)
		place(window,-s*PI*.5)
		hoop(Z*.012,.47,.47,.076,.026,GREEN,18)
		hoop(Z*.04,.394,.394,.041,.013,GOLD,18)
		var tint:=AQUA if j==2 else FLAX
		hoop(Z*.051,.353,.353,.35,.01,tint,18)
		for k in (3 if j==1 else 1):
			var yy:=.22-k*.108
			rect(Vector3(0,yy,.074),sqrt(.351*.351-yy*yy)*2,.071,GLASS)
		rect(Vector3(0,-.181,.077),.59,.049,COACH)
		if q>0 and j%2==0:
			rect(Vector3(-.06,.04,.083),.034,.519,GREEN)
	# Flush hatch markings are painted, not physical steps.
	place(Vector3(c.x,0,c.z),0,-PI*.5)
	for side:float in BOTH:
		rect(Vector3(side*2.565,0,.018),.076,5.68,GOLD)
		for j in 4:
			rect(Vector3(side*2.793,j*1.39-2.14,.021),.167,.35,COACH,side*.51)
		rect(Vector3(side*1.661,-3.39,.018),1.36,.089,GOLD)

# The mess windows are shallow architectural dioramas: black cutouts against
# diffused glass, hanging pendants, shutter slats, benches and a leafy planter.
func room(p:Vector3,w:float,h:float,number:int) -> void:
	block(p-Z*.34,w,h,.667,GREEN)
	rect(p,w-.18,h-.14,CREAM)
	rect(p+Z*.014,w-.33,h-.31,SEAL)
	rect(p+Z*.021,w-.51,h-.425,GLASS,0,FLAX)
	var pane:=p+Z*.045
	for side:float in BOTH:
		var x:=side*(w*.5-.295)
		rect(pane+X*x,.11,h-.427,GOLD)
		for sign_y:float in BOTH:
			rect(pane+Vector3(x-side*.081,sign_y*(h*.5-.276),.004),.32,.174,SEAL,side*sign_y*.68)
	var chair:=pane+Vector3(-w*.208,-h*.23,.007)
	rect(chair,w*.345,.32,STEEL)
	rect(chair+Vector3(0,-.167,.01),w*.368,.18,SEAL)
	for s:float in BOTH: rect(chair+X*s*w*.166,.087,.438,SEAL)
	var lamp:=pane+Vector3(-w*.13,h*.101,.014)
	rect(lamp+Y*.216,.036,.425,SEAL)
	face(lamp-X*.294,lamp+X*.294,lamp+X*.113+Y*.192,lamp-X*.113+Y*.192,COACH)
	rect(lamp-Y*.028+Z*.013,.48,.058,FLAX)
	var pot:=pane+Vector3(w*.194,.27-h*.5,.014)
	rect(pot+Y*.12,.415,.245,SEAL)
	rect(pot+Y*.249+Z*.01,.47,.061,COACH)
	for sign_x:float in BOTH:
		for k in 2:
			rect(pot+Vector3(sign_x*(.11+k*.06),.445+k*.135,.024),.108,.428,STEEL,-sign_x*(.74-.25*k))
	rect(pane+Z*.061,w*.029,h-.304,SEAL)
	if q>0:
		for i in (number%3)+1:
			rect(pane+Vector3(0,h*.5-.256-i*.115,.083),w-.39,.071,GREEN)
	block(p+Vector3(0,h*.5,.06),w+.08,.111,.52,STEEL)
	block(p+Vector3(0,-h*.5,.035),w+.08,.125,.36,GOLD)

func crew_gallery() -> void:
	# Projection towards the lane is above player height or at the contour.
	place(Vector3(24.11,0,-1.),-PI*.5)
	block(Vector3(0,3.62,-.81),10.18,2.032,1.6,SEAL)
	for i in 3: room(Vector3((i-1)*3.211,3.718,.147),3.091,1.716,i)
	block(Vector3(0,4.719,-.946),10.37,.265,2.56,COACH)
	block(Vector3(0,4.908,-.975),10.42,.16,2.79,CREAM)
	block(Vector3(0,2.727,.122),10.11,.117,.69,SEAL)
	for i in 4:
		var x:=(i-1.5)*3.216
		block(Vector3(x,3.75,.324),.125,2.05,.26,CREAM)
		block(Vector3(x,2.74,.34),.166,.275,.31,GREEN)
		rect(Vector3(x,2.728,.502),.084,.143,FLAX)
	# Enclosed insulated link to the control room over the maintenance road.
	axle(Vector3(0,3.78,-.644),Vector3(0,3.78,-4.47),.92,1.03,STEEL)
	place(Vector3(21.5,0,6.5),-.75*PI)
	block(Vector3(0,3.37,-.61),6.84,1.44,1.21,STEEL)
	for i in 2: room(Vector3((i-.5)*3.233,3.54,.133),3.083,1.57,i+2)
	block(Vector3(0,4.492,-.42),6.83,.198,1.48,COACH)
	# A pair of rolltop optical cabinets behind the east wall.
	place(Vector3(13.023,0,-15),-PI*.5)
	for s:float in BOTH:
		var c:=Vector3(s*1.94,1.59,.16)
		rect(c,3.23,1.823,SEAL)
		rect(c+Z*.015,3.03,1.66,STEEL)
		for j in 8:
			rect(c+Z*.026+Y*(.689-.189*j),2.98,.056,GREEN)
		var dial:=c-Z*.009
		hoop(dial+Z*.045,.639,.639,.099,.026,CREAM,24)
		hoop(dial+Z*.076,.54,.54,.533,.0,NIGHT,24)
		for j in 13:
			var t:=.32+j*.206
			rect(dial+.413*Vector3(cos(t),sin(t),0)+Z*.1,.074,.022,AQUA,t)
		var angle:=1.52+s*.71
		rect(dial+.163*Vector3(cos(angle),sin(angle),0)+Z*.115,.449,.039,AMBER,angle)
		hoop(dial+Z*.118,.071,.071,.069,.03,GOLD,10)

# Freight doors and an elevated compressor header behind the working hoist.
func freight() -> void:
	place(Vector3(-24.13,0,-1),PI*.5)
	block(Vector3(0,2.38,-.79),10.18,4.78,1.53,SEAL)
	for i in 2:
		var c:=Vector3((i-.5)*4.82,2.029,.251)
		rect(c,4.61,4.,GREEN)
		rect(c+Z*.009,4.26,3.8,BLACK)
		for j in 9:
			rect(c+Y*(1.654-j*.414)+Z*.026,4.143,.365,STEEL if j!=4 else COACH,0,CREAM if j==2 else GREEN)
		for j in 3:
			var p:=c+Y*.831+X*((j-1)*1.265)
			rect(p+Z*.057,1.092,.381,SEAL)
			rect(p+Z*.074,.939,.239,AMBER if i==0 else AQUA)
		for s:float in BOTH:
			block(c+X*(s*2.169),.22,4.08,.102,CREAM)
			for k in 6:
				rect(c+X*(s*2.169)+Y*(k*.208-1.715)+Z*.061,.218,.088,COACH,.46*s)
		rect(c+Z*.058,.075,3.83,SEAL)
		for k in 5: rect(c+Y*1.632+X*((k-2)*.325)+Z*.057,.141,.227,SAFFRON,-.462)
		block(c+Y*2.131,4.76,.324,.437,COACH)
		block(c+Y*2.121+Z*.244,3.723,.141,.063,SEAL)
		rect(c+Y*2.122+Z*.282,3.154,.061,FLAX)
	for k in 2:
		var p:=Vector3(-5.3,4.93+.49*k,-.455)
		axle(p,p+X*10.51,.224,.224,CREAM if k else COACH,8)
		for j in 7:
			axle(p+X*(.15+j*1.66),p+X*(.32+j*1.66),.273,.273,GREEN,8)
	for s:float in BOTH:
		block(Vector3(s*4.775,4.817,-.428),.234,1.45,.816,STEEL)
		block(Vector3(s*4.775,5.595,-.428),.354,.147,.878,GOLD)
	# Outboard switch lamps sit on existing crane posts, below its moving rail.
	place(Vector3(-18.53,0,4.7))
	for s:float in BOTH:
		var p:=Vector3(s*3.54,2.911,.358)
		block(p,.431,1.44,.184,SEAL)
		for j in 3:
			var c:=p+Y*((j-1)*.39)+Z*.099
			hoop(c,.171,.171,.051,.041,GOLD,14)
			hoop(c+Z*.041,.12,.12,.119,.052,[SILK,AMBER,AQUA][j],14)
		block(p+Y*.746,.588,.097,.481,STEEL)
	# Bridge above the gantry with a pair of dry service stacks.
	place(Vector3(-21.5,0,6.5),PI*.75)
	block(Vector3(0,3.03,-.531),6.95,1.58,1.11,COACH)
	for j in 3:
		var c:=Vector3((j-1)*2.22,3.147,.091)
		rect(c,1.96,.97,SEAL)
		rect(c+Z*.011,1.735,.815,NIGHT,0,AQUA)
		for i in 4: rect(c+Vector3((i-1.5)*.381,0,.026),.089,.938,GREEN,.123)
	block(Vector3(0,3.986,-.44),7.144,.399,1.46,CREAM)
	for i in 2:
		var p:=Vector3(-1.47+2.92*i,3.8,-1.37)
		axle(p,p+Y*1.97,.87,.82,STEEL,12)
		for j in 3: axle(p+Y*(.546+j*.572),p+Y*(.747+j*.572),.903,.903,GOLD,12)
		axle(p+Y*1.899,p+Y*2.245,.84,.079,GREEN,12)

func navigation() -> void:
	# A recessed roller shutter and service collar sized for the shuttle aft.
	place(Vector3(-15.2,0,-32.09))
	block(Vector3(0,2.42,-.57),9.49,4.88,1.07,GREEN)
	rect(Vector3(0,2.522,.229),8.83,4.79,SEAL)
	for i in 12:
		rect(Vector3(0,.274+i*.392,.249),8.42,.372,STEEL,0,GREEN)
	rect(Vector3(0,2.512,.261),.152,4.76,BLACK)
	for s:float in BOTH:
		var x:=4.473*s
		block(Vector3(x,2.387,.144),.354,4.77,.271,CREAM)
		block(Vector3(x,1.03,.185),.477,2.06,.233,COACH)
		rect(Vector3(x,2.773,.291),.121,1.177,FLAX)
		for k in 5: rect(Vector3(x,.41+k*.304,.31),.275,.135,BLACK,.511*s)
	hoop(Vector3(0,2.42,.257),2.248,2.248,.226,.069,GOLD,32)
	hoop(Vector3(0,2.42,.33),2.023,2.023,.203,-.033,COACH,32)
	for k in 12:
		var angle:=TAU*k/12.
		rect(Vector3(2.083*cos(angle),2.42+2.083*sin(angle),.356),.302,.122,FLAX if k%3==0 else SEAL,angle)
	block(Vector3(0,5.01,.061),9.816,.451,.817,COACH)
	block(Vector3(0,5.286,-.143),9.986,.153,1.316,CREAM)
	# Stage the two axes and the docking acknowledgement on the far side of the
	# vanilla z=-9.6 barrier. In this plane +Y points north, +Z points upward.
	place(Vector3(-7.5,0,-17.4),0,-PI*.5)
	for c:Vector3 in [Vector3(-1.5,0,.026),Vector3(1.5,0,.026),Vector3(0,2.6,.044)]:
		hoop(c,.817,.817,.206,0,SEAL,24)
		hoop(c+Z*.003,.805,.805,.056,0,GOLD,24)
		hoop(c+Z*.003,.659,.659,.056,0,CREAM,24)
		for j in 8:
			var t:=TAU*j/8
			rect(c+Vector3(.716*cos(t),.716*sin(t),.01),.122,.087,AMBER if j%2==0 else AQUA,t)
	for s:float in BOTH:
		var r:=s*.519
		rect(Vector3(.747*s,1.298,.033),.439,1.512,SEAL,r)
		rect(Vector3(.747*s,1.298,.035),.076,1.424,SAFFRON,r)
		rect(Vector3(2.617*s,.831,.02),.085,4.389,GOLD)
		for k in 7: rect(Vector3(2.787*s,k*.683-1.194,.021),.138,.244,AMBER if k%3==0 else CREAM,-r)
	# Directional inlays lead from the left-hand approach without painting over
	# the return-path rails or the established resource pads.
	for j in 5:
		for s:float in BOTH:
			var c:=Vector3(3.21+j*.611,-1.126-j*.355+s*.149,.022)
			rect(c,.084,.368,GOLD if j in [1,3] else CREAM,s*.701+.49)
	# Twin orbital scopes mounted on the existing dock stanchions. They never
	# cross camera or ray paths for the three activity controls.
	place(Vector3(-10.9,0,-23.77),PI*.5)
	for i in 2:
		var c:=Vector3(5.23 if i==0 else -5.23,1.301,.363)
		block(c,.645,.688,.073,SEAL)
		hoop(c+Z*.038,.295,.295,.043,.039,GOLD,24)
		hoop(c+Z*.079,.252,.252,.25,.007,NIGHT,24)
		hoop(c+Z*.092,.187,.187,.014,.0,AQUA,22)
		rect(c+Z*.097,.471,.012,AQUA)
		rect(c+Z*.099,.014,.474,AQUA)
		rect(c+Vector3(.077,-.071,.102),.044,.044,AMBER)
		for j in 3: rect(c+Vector3((j-1)*.118,-.42,.026),.077,.107,AMBER if j==1 else AQUA)

# The rear pressure sleeve is a frame, not a second portal. Dark cork liners
# preserve contrast immediately behind the existing illuminated exit label.
func rear_lock() -> void:
	place(Vector3(0,0,12.95),PI)
	block(Vector3(0,1.878,-.82),15.941,3.756,1.501,GREEN)
	block(Vector3(0,2.193,-.114),5.628,4.386,.377,BLACK)
	rect(Vector3(0,2.185,.089),5.179,4.29,SEAL)
	rect(Vector3(0,2.25,.094),4.728,4.376,BLACK)
	for s:float in BOTH:
		for j in 4:
			var p:=Vector3(s*(2.217+j*.217),.943,.097+j*.077)
			block(p,.226,1.887,.14,[STEEL,GOLD,PEARL,COACH][j])
		for j in 2:
			var c:=Vector3(s*(4.22+j*2.399),1.743,.158)
			block(c,2.166,3.372,.076,CREAM)
			rect(c+Z*.041,2.061,3.238,SEAL)
			rect(c+Z*.052,1.887,3.147,GREEN)
			rect(c+Y*.937+Z*.063,1.701,.97,BLACK)
			rect(c+Y*.931+Z*.071,1.59,.817,NIGHT,0,SILK)
			for k in 3: rect(c+Y*(1.029+.114*k)+Z*.079,1.561,.067,STEEL)
			rect(c+Y*.629+Z*.089,1.142,.068,AQUA if j else AMBER)
			for k in 6: rect(c+Y*(-1.327+.103*k)+Z*.072,1.472,.053,SEAL)
			block(c+Y*.134+Z*.094,1.988,.202,.156,COACH)
			block(c+Y*.146+Z*.228,.81,.103,.119,GOLD)
			for k in 3:
				rect(c+Vector3((k-1)*.146,-.346,.076),.063,.147,CREAM,-.28)
		# Low edge marker on the seam, not on the portal or its mesh.
		var p:=Vector3(s*2.346,1.14,.383)
		block(p,.526,1.153,.179,SEAL)
		for i in 3: rect(p+Y*((i-1)*.288)+Z*.103,.284,.154,AMBER if i==2 else AQUA)
	var h:=Y*1.877
	for j in 4:
		var r:=2.107+j*.217
		hoop(h+Z*(.166+j*.077),r+.223,r+.223,.223,0,[STEEL,GOLD,PEARL,COACH][j],32,0,PI)
		hoop(h+Z*(.166+j*.077),r,r,0,-.17,GREEN,32,0,PI)
	for i in 14:
		var t:=PI*(i+.5)/14.
		rect(h+Vector3(2.638*cos(t),2.638*sin(t),.346),.099,.382,FLAX if i%4!=3 else GREEN,t)
	for s:float in BOTH:
		block(Vector3(s*5.451,3.739,-.182),5.108,.287,.765,CREAM)
		rect(Vector3(s*5.422,3.729,.227),4.716,.121,SEAL)
		rect(Vector3(s*5.409,3.731,.239),4.314,.059,FLAX)
