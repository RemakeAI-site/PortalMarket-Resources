extends RefCounted

# Астральный Рубеж / Серебряная широта. The old observatory is functional:
# sights at each wing flank the chart; the old meridian points to the great
# refractor. All stone trim follows existing plinths, columns and barriers.
# No collision, additional lights, frame updates, animated replacements or sky.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIGNS := [-1.,1.]
const WEST := Vector3(-15.3,0.,1.75)
const EAST := Vector3(16.95,0.,1.6)
const SUM := Vector3(-3.9,0.,-6.95)
const ATLAS := Vector3(-13.95,0.,-2.81)
const DOME := Vector3(0.,3.54,-25.15)

# Vertex alpha stores the finish family (opaque: stone, gilt, lit glass).
const SHADE := Color("121829")
const ONYX := Color("1e2943")
const BLUE := Color("223e61")
const SAPPHIRE := Color("1a6882")
const SURF := Color("519697")
const GREY := Color("525d81")
const EDGE := Color("8493ac")
const INK := Color("2c3252")
const LILAC := Color("756285")
const PEARL := Color("d7c6a9")
const JADE := Color("25777787")
const OLD := Color("92543988")
const GOLD := Color("d9975085")
const LEAF := Color("f6cb8480")
const ICE := Color("8ed8eb16")
const STAR := Color("ffe6af09")
const GLASS := Color("ffac5419")

# One opaque shader, one 128 px wash already mounted with the shared pack.
# Neither glass nor gold opens a transparent pass; distant islands use the
# same program. Per-vertex projection avoids per-pixel triplanar work.
const SH := """
shader_type spatial;
render_mode cull_disabled,shadows_disabled;
uniform sampler2D wash : repeat_enable,filter_linear_mipmap;
varying vec2 face_uv;
void vertex(){
    vec3 n=abs(NORMAL);
    face_uv=(n.y>max(n.x,n.z)?VERTEX.xz:vec2(n.x>n.z?VERTEX.z:VERTEX.x,VERTEX.y))*vec2(.65,.94);
}
void fragment(){
    vec3 dye=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
    float stone=smoothstep(.70,.94,COLOR.a);
    float lamp=1.-smoothstep(.05,.46,COLOR.a);
    float grain=texture(wash,face_uv).r;
    float alloy=1.-stone-lamp;
    ALBEDO=dye*(.24+.78*grain)*(1.-lamp*.73);
    METALLIC=.045+alloy*.45;
    ROUGHNESS=.24+stone*.36+.27*(1.-grain);
    SPECULAR=.34;
    EMISSION=dye*(.042+alloy*.063+lamp*.82);
}
"""
var q := 1
var scene: Node3D
var mat := ShaderMaterial.new()
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var tint := PackedColorArray()
var order := PackedInt32Array()

static func build(root: Node3D, app, quality: int) -> void:
	if not is_instance_valid(root) or root.has_node("AtlasPavilion"): return
	if app != null and int(app.s.world) != 11: return
	var kit = new()
	kit.scene=root
	kit.q=clampi(quality,0,2)
	var sh := Shader.new()
	sh.code=SH
	kit.mat.shader=sh
	kit.mat.resource_name="Frontier / nocturne cloisonné"
	kit.mat.set_shader_parameter("wash",load("res://portal_surfaces/textures/field_finish/stone_tone.png"))
	kit._chart()
	kit._garden(-1.)
	kit._commit("AtlasPavilion")
	kit._gallery()
	kit._garden(1.)
	kit._commit("MeridianConservatory")
	kit._dais()
	kit._cage()
	kit._commit("ObservatoryTruss")
	kit._procession()
	kit._commit("LapisCauseways")
	kit._landing()
	kit._commit("SouthernLunette")
	kit._islands()
	kit._commit("SunderedQuadrants")

func _commit(title: String) -> void:
	if order.is_empty(): return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=norms
	a[Mesh.ARRAY_COLOR]=tint
	a[Mesh.ARRAY_INDEX]=order
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var inst := MeshInstance3D.new()
	inst.name=title
	inst.mesh=shape
	inst.material_override=mat
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(inst)
	verts=PackedVector3Array()
	norms=PackedVector3Array()
	tint=PackedColorArray()
	order=PackedInt32Array()

# Face vertices read counter-clockwise. Use Godot's clockwise indices.
func _f(a:Vector3,b:Vector3,c:Vector3,col:Color,d:=Vector3.INF) -> void:
	var n:=(b-a).cross(c-a).normalized()
	var i:=verts.size()
	verts.append(a); verts.append(b); verts.append(c)
	norms.append(n); norms.append(n); norms.append(n)
	tint.append(col); tint.append(col); tint.append(col)
	order.append(i); order.append(i+2); order.append(i+1)
	if d==Vector3.INF: return
	verts.append(d); norms.append(n); tint.append(col)
	order.append(i); order.append(i+3); order.append(i+2)

func _panel(p:Vector3,a:Vector3,b:Vector3,c:Color) -> void:
	_f(p-a-b,p+a-b,p+a+b,c,p-a+b)

func _block(p:Vector3,x:Vector3,y:Vector3,z:Vector3,c:Color) -> void:
	_panel(p+z,x,y,c); _panel(p-z,y,x,c.darkened(.07))
	_panel(p+x,y,z,c.darkened(.10)); _panel(p-x,z,y,c.darkened(.18))
	_panel(p+y,z,x,c.lightened(.064)); _panel(p-y,x,z,c.darkened(.32))

func _beam(a:Vector3,b:Vector3,w:float,d:float,c:Color,ref:=Z) -> void:
	var y:=(b-a)*.5
	var x:=y.cross(ref).normalized()*w*.5
	if q==0 and w<.154:
		_panel((a+b)*.5,x,y,c)
		_panel((a+b)*.5,x.cross(y).normalized()*d*.5,y,c)
	else: _block((a+b)*.5,x,y,x.cross(y).normalized()*d*.5,c)

func _orb(p:Vector3,x:Vector3,y:Vector3,z:Vector3,col:Color) -> void:
	for s:float in SIGNS:
		var r:=p+x*s
		_f(r,p+y,p+z*s,col); _f(r,p+z*s,p-y,col.darkened(.23))
		_f(r,p-y,p-z*s,col.darkened(.32)); _f(r,p-z*s,p+y,col.darkened(.08))

func _star(p:Vector3,x:Vector3,y:Vector3,c:Color,d:Color) -> void:
	if q==0:
		_f(p+x,p+y*.37,p-x,c)
		_f(p-x,p-y*.37,p+x,d)
		return
	var inner:=(x+y)*.19
	var other:=(x-y)*.19
	for s:float in SIGNS:
		var a:=p+x*s
		var b:=p+y*s
		_f(p,a,p+inner*s,c); _f(p,p+inner*s,b,d)
		_f(p,b,p-other*s,c); _f(p,p+other*s,a,d)

# Lathed collars share the silhouette of the game's octagonal masonry.
func _lathe(a:Vector3,b:Vector3,r0:float,r1:float,col:Color,n:=8,cap:=false) -> void:
	if q==0: n=5 if r0<.32 else 7
	var v:=(b-a).normalized()
	var x:=X if absf(v.x)<.001 else v.cross(Y if absf(v.y)<.98 else Z).normalized()
	var z:=x.cross(v)
	var prev:=x*cos(PI/n)-z*sin(PI/n)
	for i in n:
		var t:=(2.*i+1.)*PI/n
		var next:=x*cos(t)+z*sin(t)
		_f(a+prev*r0,b+prev*r1,b+next*r1,col if i%2==0 else col.darkened(.058),a+next*r0)
		if cap: _f(b,b+next*r1,b+prev*r1,col.lightened(.04))
		prev=next

# A continuous extruded arc, or a single flush ribbon where depth is zero.
func _arc(p:Vector3,x:Vector3,y:Vector3,r:float,h:float,w:float,d:float,c:Color,num:int,lo:=0.,hi:=TAU) -> void:
	if q==0:
		if num>=12: num=maxi(8,ceili(num*.625))
		if d<=.165 and w<.169: d=0.
	var z:=x.cross(y)*(d*.5)
	var a:=p+x*((r-w*.5)*cos(lo))+y*((h-w*.5)*sin(lo))
	var b:=p+x*((r+w*.5)*cos(lo))+y*((h+w*.5)*sin(lo))
	if d>0. and hi-lo<TAU-.01: _f(a-z,b-z,b+z,c,a+z)
	for j in num:
		var ang:=lerpf(lo,hi,float(j+1)/num)
		var u:=x*cos(ang)
		var v:=y*sin(ang)
		var inner:=p+u*(r-w*.5)+v*(h-w*.5)
		var outer:=p+u*(r+w*.5)+v*(h+w*.5)
		_f(a+z,b+z,outer+z,c,inner+z)
		if d>0.:
			_f(a-z,inner-z,outer-z,c,b-z)
			_f(a-z,a+z,inner+z,c.darkened(.26),inner-z)
			_f(b-z,outer-z,outer+z,c.lightened(.06),b+z)
		a=inner; b=outer
	if d>0. and hi-lo<TAU-.01: _f(a+z,b+z,b-z,c,a-z)

# A mosaic sector consists of separate keyed tiles, not a flat glowing decal.
func _tiles(p:Vector3,x:Vector3,y:Vector3,r0:float,r1:float,n:int,palette:Array,lo:=0.,hi:=TAU) -> void:
	for j in n:
		var t:=lerpf(lo,hi,(j+.018)/n)
		var v:=lerpf(lo,hi,(j+.982)/n)
		var u:=x*cos(t)+y*sin(t)
		var w:=x*cos(v)+y*sin(v)
		_f(p+u*r0,p+u*r1,p+w*r1,palette[j%palette.size()],p+w*r0)

func _ornament(p:Vector3,x:Vector3,y:Vector3,wide:float,high:float,n:int,accent:Color) -> void:
	var forward:=x.cross(y)
	_panel(p,x*wide,y*high,OLD)
	_panel(p+forward*.006,x*(wide-.036),y*(high-.036),SHADE)
	for k in n:
		var mid:=p+forward*.014+x*wide*((k+.5)*2./n-1.)
		var h:=minf(high*.79,wide/n*.9)
		var v:=x*h; var w:=y*h
		_f(mid+v,mid+w,mid-v,accent,mid-w)
		_star(mid+forward*.005,v*.87,w*.87,LEAF,GOLD)

func _chart() -> void:
	var x:=X.rotated(Y,.35)
	var z:=x.cross(Y)
	var c:=ATLAS+Y*2.19
	# Azimuth ring: nested bronze limbus and broken graduated outer plate;
	# the live stellar chart and its title on the lower step are kept clear.
	_arc(c-z*.04,x,Y,1.825,1.825,.164,.135,JADE,48,.011,PI-.011)
	_arc(c+z*.042,x,Y,1.914,1.914,.037,0.,LEAF,48,.011,PI-.011)
	for side:float in SIGNS:
		var p:=ATLAS+x*1.856*side
		_lathe(p+Y*.4,p+Y*.61,.358,.258,OLD,8,true)
		_lathe(p+Y*.61,p+Y*2.18,.221,.141,BLUE,8,true)
		_lathe(p+Y*1.9,p+Y*2.24,.222,.229,GOLD,8,true)
		var joint:=p+Y*2.19
		_lathe(joint-x*.21,joint+x*.21,.169,.169,OLD)
		_lathe(joint+z*.18,joint+z*.226,.173,.153,LEAF,10,true)
		_orb(joint+z*.236,x*.102,Y*.107,z*.093,ICE)
		_beam(p+Y*.66+z*.115,p+Y*1.96+z*.13,.083,.167,GOLD,z)
		if q>0:
			_beam(p+Y*.51+z*.68,p+Y*1.42,.09,.087,JADE,x)
			_beam(p+Y*.51-z*.68,p+Y*1.42,.09,.087,JADE,x)
	if q>0:
		for i in 45:
			var a:=(i+1.)*PI/46.
			var u:=x*cos(a)+Y*sin(a)
			_panel(c+u*1.826+z*.038,u*(.077 if i%3==1 else .043),z.cross(u)*.015,LEAF if i%3==1 else EDGE)
	# The instrument rests on a calibrated drum. Hidden portions of the old
	# plinth are not deleted. The decorated fan extends to either side of it.
	for j in 16:
		var a:=TAU*j/16.
		var dir:=X*cos(a)+Z*sin(a)
		var across:=Y.cross(dir)
		var lower:=ATLAS+dir*2.69+Y*.157
		_panel(lower,across*.506,Y*.133,BLUE)
		_panel(lower+dir*.012,across*.516,Y*.016,GOLD)
		_star(lower+dir*.017,across*.137,Y*.11,LEAF,OLD)
	_arc(ATLAS+Y*.322,X,-Z,2.52,2.52,.234,0.,JADE,48)
	_arc(ATLAS+Y*.329,X,-Z,2.454,2.454,.028,0.,LEAF,48)
	_arc(ATLAS+Y*.061,X,-Z,2.69,2.69,.176,.108,OLD,32)
	_tiles(ATLAS+Y*.014,X,-Z,2.716,3.713,40,[INK,BLUE,BLUE,INK,ONYX])
	_tiles(ATLAS+Y*.018,X,-Z,3.58,3.76,64,[JADE,PEARL,JADE,BLUE])
	_arc(ATLAS+Y*.024,X,-Z,2.84,2.84,.041,0.,GOLD,48)
	_arc(ATLAS+Y*.024,X,-Z,3.78,3.78,.057,0.,GOLD,64)
	for j in 20:
		var a:=(j+.5)*PI*.1
		var n:=Z*cos(a)+X*sin(a)
		var u:=Y.cross(n)
		var p:=ATLAS+Y*.022+n*3.23
		_star(p,u*.286,n*.311,LEAF if j%5==2 else JADE,GOLD if j%5==2 else SAPPHIRE)
		if q>0: _panel(p+Y*.004,n*.052,u*.042,PEARL)
	# A broken western apsis, with open sky above the face of the dial.
	var vault:=ATLAS+Y*3.154-Z*2.20
	for side:float in SIGNS:
		var base:=vault+X*(3.93*side)
		_capital(base,.39)
		_column_flutes(base-Y*2.7,.415,2.14)
		var lo:=0. if side>0. else PI-.99
		var hi:=.665 if side>0. else PI
		_arch_stones(vault,X,Y,3.93,2.59,.48,.71,lo,hi,7 if side>0. else 10)
		var crown:=base+Y*1.093
		_lathe(base+Y*.17,crown,.335,.16,JADE,8,true)
		_orb(crown,X*.137,Y*.41,Z*.137,STAR)
	_arc(vault-Z*.094,X,Y,4.14,2.813,.115,.118,GOLD,40,0.,PI)
	_arc(vault-Z*.094,X,Y,4.43,3.106,.054,.072,JADE,36,.406,PI-.22)
	for i in range(3,19):
		var a:=i*PI/20.
		var p:=vault+X*cos(a)*4.14+Y*sin(a)*2.813-Z*.094
		var n:=X*cos(a)+Y*sin(a)
		_beam(p,p+n*.338,.052,.061,GOLD)
		if i%2==0: _orb(p+n*.339,X*.081,Y*.136,Z*.08,STAR)
	_scope(ATLAS+X*1.26+Y*.497+Z*.91,Vector3(.32,.43,-.82),.84)

func _arch_stones(p:Vector3,x:Vector3,y:Vector3,r:float,h:float,w:float,d:float,lo:float,hi:float,n:int) -> void:
	for i in n:
		var a:=lerpf(lo,hi,(i+.012)/n)
		var b:=lerpf(lo,hi,(i+.988)/n)
		_arc(p,x,y,r,h,w,d,INK if i%3==0 else BLUE,1,a,b)
	var z:=x.cross(y)
	_arc(p+z*(d*.5+.011),x,y,r-w*.34,h-w*.34,w*.078,0.,GOLD,n,lo,hi)
	_arc(p+z*(d*.5+.012),x,y,r+w*.352,h+w*.352,w*.087,0.,PEARL,n,lo,hi)

func _capital(p:Vector3,r:float) -> void:
	_lathe(p-Y*.39,p-Y*.315,r*1.145,r*1.145,GOLD)
	_lathe(p-Y*.312,p-Y*.073,r*1.12,r*1.52,JADE)
	_lathe(p-Y*.08,p+Y*.065,r*1.56,r*1.51,OLD,8,true)
	_lathe(p+Y*.065,p+Y*.105,r*1.544,r*1.544,LEAF,8,true)
	if q>0:
		for j in 8:
			var a:=j*TAU/8.
			var n:=X*cos(a)+Z*sin(a)
			var m:=Y.cross(n)
			var c:=p-Y*.216+n*r*1.292
			_f(c-m*r*.248+n*.039+Y*.09,c-Y*.091-n*.054,c+m*r*.248+n*.039+Y*.09,GOLD)

func _column_flutes(p:Vector3,r:float,h:float) -> void:
	_lathe(p,p+Y*.089,r*1.256,r*1.206,OLD,8,true)
	_lathe(p+Y*.09,p+Y*.16,r*1.185,r*1.155,LEAF)
	for j in 8:
		var a:=j*PI*.25
		var n:=X*cos(a)+Z*sin(a)
		var side:=Y.cross(n)
		var c:=p+n*r+Y*(h*.5+.059)
		_panel(c,side*r*.231,Y*(h*.5-.061),BLUE)
		_panel(c+n*.008,side*r*.052,Y*(h*.5-.078),GOLD)
		if q>0: _star(c+n*.014,side*r*.191,Y*.139,LEAF,JADE)

# Refracting instruments: draw tube, brass collars, finder scope, iridescent
# objective and counterweight on the existing blocked terrace / atlas plinth.
func _scope(p:Vector3,look:Vector3,k:float) -> void:
	var dir:=look.normalized()
	var ax:=dir.cross(Y).normalized()
	var up:=ax.cross(dir)
	var pivot:=p+Y*k*.76
	_lathe(p,p+Y*k*.123,.247*k,.193*k,OLD,8,true)
	_lathe(p+Y*k*.12,pivot,.102*k,.056*k,JADE)
	_lathe(p+Y*k*.558,p+Y*k*.64,.128*k,.125*k,LEAF,8,true)
	_lathe(pivot-ax*.211*k,pivot+ax*.211*k,.08*k,.08*k,GOLD,8,true)
	for side:float in SIGNS:
		_beam(p+ax*.18*k*side,pivot-Y*.199*k,.052*k,.078*k,GOLD,dir)
		_orb(pivot+ax*.215*k*side,Y*.063*k,dir*.063*k,ax*.042*k,LEAF)
	for row:Array in [[-.69,-.545,.046,.048,OLD],[-.564,-.341,.069,.074,LEAF],[-.361,.267,.109,.133,BLUE],[.262,.586,.133,.178,JADE],[.551,.655,.198,.201,GOLD],[.655,.66,.16,.16,ICE]]:
		_lathe(pivot+dir*row[0]*k,pivot+dir*row[1]*k,row[2]*k,row[3]*k,row[4],10,true)
	if q>0:
		for step:float in [-.342,.227,.427]:
			_lathe(pivot+dir*step*k,pivot+dir*(step+.046)*k,.162*k,.162*k,GOLD,10,true)
		_beam(pivot+dir*.16*k,pivot+(dir*.16+up*.212)*k,k*.033,k*.06,LEAF,ax)
		_lathe(pivot+(up*.203-dir*.11)*k,pivot+(up*.203+dir*.35)*k,.035*k,.049*k,GOLD,6,true)

func _gallery() -> void:
	var start:=Vector3(10.,0.,-6.51)
	# Four bays hang from the original arcade. The high observatory roof
	# comprises segmental lamellae; the last bay has lost its copper infill.
	for j in 5:
		var col:=start+X*(2.43*j)
		_capital(col+Y*3.23,.395)
		_column_flutes(col+Y*.435,.41,2.38)
		var pin:=col+Y*4.429
		_lathe(pin-Y*.058,pin+Y*.16,.335,.203,BLUE,8,true)
		var top:=pin+Y*(1.464 if j!=4 else .55)
		_lathe(pin+Y*.16,top,.147,.076,GOLD,6)
		_orb(top,X*.09,Y*.187,Z*.09,STAR)
		# Swept, upward-curving eaves with supports above head height.
		if j!=2:
			var brace:=pin-Y*.084+Z*.153
			_beam(brace,brace+Z*2.35-Y*.527,.096,.091,GOLD,X)
			_beam(col+Y*2.52+Z*.334,brace+Z*1.72-Y*.378,.119,.086,JADE,X)
			_beam(brace+Z*2.32-Y*.53,brace+Z*2.32-Y*.613,.12,.12,OLD)
		if j<4:
			_beam(pin+Y*.246,pin+X*2.43+Y*.246,.091,.102,GOLD)
			var pocket:=Vector3(col.x+1.215,4.432,col.z)
			_arc(pocket,X,Y,1.201,1.242,.105,.15,JADE,12,0.,PI)
			_arc(pocket+Z*.089,X,Y,1.065,1.076,.053,0.,LEAF,12,0.,PI)
			if j!=3:
				# Alternating open glazing and lapis spandrels let the sky through.
				var a:=pocket-X*1.213
				var b:=pocket+X*1.213
				if j==0:
					for f in 4:
						var v0:=Z*(.152+f*.59)-Y*(.091+f*.132)
						var v1:=v0+Z*.586-Y*.132
						if (f+j)%3!=0:
							_f(a+v0,a+v1,b+v1,BLUE if f%2 else SAPPHIRE,b+v0)
				for s:float in SIGNS:
					_beam(pocket+X*s*.665, pocket+X*s*.665+Y*.956,.039,.096,GOLD)
				_panel(pocket+Y*.651+Z*.045,X*.021,Y*.425,GOLD)
				_star(pocket+Y*.684+Z*.066,X*.355,Y*.41,LEAF,JADE)
			elif q>0:
				_beam(pocket-X*.91,pocket-X*.64+Y*.9,.05,.06,GOLD)
	# Thin lower lip; candelabra end over the existing exhibit plinths.
	for side:float in SIGNS:
		var eave:=start+Vector3(4.86+side*3.646,3.814,2.5)
		_block(eave,X*1.324,Y*.059,Z*.062,OLD)
		_panel(eave+Z*.063,X*1.323,Y*.018,LEAF)
	for i in 3:
		var plinth:=Vector3(14.86+(i-1)*3.28,0.,-5.09)
		if i!=1:
			var l:=plinth+Y*3.814+Z*1.067
			_beam(l,l-Y*.347,.027,.027,OLD)
			_lathe(l-Y*.385,l-Y*.297,.131,.066,GOLD,8,true)
			_orb(l-Y*.503,X*.102,Y*.171,Z*.107,STAR)
		_ornament(plinth+Y*.242+Z*.544,X,Y,.559,.154,3,SAPPHIRE)
		_panel(plinth+Y*.088+Z*.556,X*.688,Y*.021,GOLD)
		var p:=plinth+Z*2.08+Y*.052
		_tiles(p,X,-Z,.55,1.068,24,[BLUE,JADE,BLUE,INK])
		_arc(p+Y*.004,X,-Z,1.084,1.084,.034,0.,GOLD,32)
		_arc(p+Y*.004,X,-Z,.553,.553,.037,0.,PEARL,24)
		_star(p+Y*.006,X*.49,Z*.49,GOLD,LEAF)
		if q>0: _star(p+Y*.009,(X+Z)*.21,(Z-X)*.21,SAPPHIRE,PEARL)
	# A contrasting rostrum, flush in the original five stone bays.
	for j in 5:
		var p:=start+X*(2.43*j)+Y*.053+Z*5.949
		_panel(p,X*1.183,-Z*.266,BLUE if j%2==0 else ONYX)
		_panel(p-Z*.247+Y*.004,X*1.183,-Z*.018,GOLD)
		_panel(p+Z*.247+Y*.004,X*1.183,-Z*.018,GOLD)
		for k in 5:
			var u:=p+X*(.459*(k-2))+Y*.005
			_f(u+X*.215,u-Z*.182,u-X*.215,SAPPHIRE if k!=2 else GOLD,u+Z*.182)
			if q>0: _star(u+Y*.004,X*.127,Z*.134,LEAF,PEARL)
	# The two old specimen gardens are now faceted sampling wells.

func _garden(side:float) -> void:
	var basin:=Vector3(side*20.8,.0,-.55)
	_arc(basin+Y*.47,X,-Z,1.278,1.407,.079,.087,JADE,24)
	_arc(basin+Y*.528,X,-Z,1.291,1.42,.053,0.,LEAF,24)
	for i in 10:
		var t:=TAU*i/10.
		var pos:=basin+Vector3(1.235*cos(t),.51,1.38*sin(t))
		_orb(pos,X*.091,Y*.092,Z*.091,ICE if i%2==0 else LEAF)
		if i%2==0:
			var u:=Vector3(cos(t),0,sin(t))
			_beam(pos-Y*.07,pos+u*.181-Y*.46,.093,.092,GOLD,Y.cross(u))
	if q>0:
		_arc(basin+Y*.016,X,-Z,1.791,1.927,.182,0.,BLUE,32)
		_arc(basin+Y*.021,X,-Z,1.893,2.029,.035,0.,GOLD,32)

func _dais() -> void:
	# Hand-cut risers are narrow reveals of the existing accessible ramp.
	for j in 10:
		var y:=(j+1)*.106
		var z:=-16.25-j*.429+.217
		_panel(Vector3(0,y-.051,z),X*1.748,Y*.045,BLUE)
		_panel(Vector3(0,y-.084,z+.006),X*1.74,Y*.008,GOLD)
		for s:float in SIGNS:
			_panel(Vector3(s*1.429,y+.006,z-.244),X*.284,-Z*.157,JADE)
			_star(Vector3(s*1.429,y+.011,z-.244),X*.191,Z*.124,LEAF,GOLD)
	for s:float in SIGNS:
		var px:=s*1.822
		var foot:=Vector3(px,.043,-16.035)
		var upper:=Vector3(px,1.128,-20.347)
		_beam(foot,upper,.192,.172,INK,X)
		_beam(foot+Y*.098,upper+Y*.098,.029,.142,GOLD,X)
		var base:=Vector3(5.713*s,0.,-20.19)
		# Cloisonné frieze fits *above* the old row of brass star bosses.
		_ornament(base+Y*1.319+Z*.009,X,Y,3.713,.18,17,SAPPHIRE)
		_panel(base+Y*1.55+Z*.023,X*3.727,Y*.022,LEAF)
		for j in 5:
			var p:=Vector3(s*(2.14+j*1.35),.653,-20.152)
			for sy:float in SIGNS:
				_panel(p+Y*sy*.167,X*.411,Y*.017,GOLD)
				_panel(p+X*sy*.418,X*.013,Y*.172,JADE)
		for z in [-28.48,-20.91]:
			var p:=Vector3(s*7.28,1.08,z)
			_capital(p+Y*3.843,.491)
			if z> -25. or q==2: _column_flutes(p+Y*.435,.489,2.919)
			if q>0:
				_arc(p+Y*4.235,X,Y,.337,.427,.052,.064,GOLD,14)
		# The terrace pillars carry working sight lines, not free-standing
		# props placed in the path. The observation controls remain below.
		var a:=Vector3(s*4.44,1.08,-21.61)
		_capital(a+Y*2.452,.342)
		_column_flutes(a+Y*.447,.343,1.616)
		_beam(a+Y*1.867,a+Y*2.405+Z*.77-X*s*.53,.153,.143,OLD)
		_beam(a+Y*2.355,a+Y*2.355+Z*.769-X*s*.528,.102,.136,GOLD)
		var focus:=Vector3(s*3.056,1.619,-20.384)
		_lathe(focus-Y*.013,focus+Y*.106,.274,.251,JADE,8,true)
		_scope(focus+Y*.105,Vector3(s*.485,.503,-.772),.946)
		# The inner surface marks the protected telescope sweep.
		var center:=Vector3(0.,1.087,-24.83)
		_tiles(center,X,-Z,2.858,3.653,31,[BLUE,JADE,INK],.01 if s>0 else PI+.01,PI-.01 if s>0 else TAU-.01)
		if q>0:
			_arc(center+Y*.004,X,-Z,3.48,3.48,.041,0.,PEARL,24,.01 if s>0 else PI+.01,PI-.01 if s>0 else TAU-.01)
	# Vertical bands on the large pedestal stop below the moving fork.
	for i in 20:
		var t:=TAU*i/20.
		var d:=X*cos(t)+Z*sin(t)
		var x:=Y.cross(d)
		var p:=Vector3(0,1.319,-24.83)+d*2.859
		_panel(p,x*.396,Y*.146,BLUE)
		_panel(p+d*.007,x*.372,Y*.02,GOLD)
		_star(p+d*.017,x*.113,Y*.123,LEAF,OLD)

func _cage() -> void:
	# The eight radial half-arches land on the old ellipse, which is not a
	# circle. Thin ties meet a secondary springing ring instead of filling
	# the open dome or interfering with the animated primary telescope.
	var p:=DOME
	var steps:=32 if q==0 else 48
	_arc(p+Y*.209,X,-Z,6.29,5.01,.209,.143,JADE,steps)
	_arc(p+Y*.287,X,-Z,6.29,5.01,.232,.029,LEAF,steps)
	_arc(p-Y*.173,X,-Z,6.29,5.01,.328,.085,OLD,steps)
	_arc(p-Y*.204,X,-Z,6.29,5.01,.349,.049,GOLD,steps)
	for j in 28:
		var a:=TAU*(j+.5)/28.
		var d:=Vector3(cos(a)/6.29,0,sin(a)/5.01).normalized()
		var x:=Y.cross(d)
		var lintel:=p+X*(cos(a)*6.29)+Z*(sin(a)*5.01)+d*.154
		_panel(lintel,x*.461,Y*.122,BLUE)
		_panel(lintel+d*.008,x*.428,Y*.013,LEAF)
		_star(lintel+d*.019,x*.115,Y*.114,LEAF,GOLD)
		if q>0:
			for sign_x:float in SIGNS:
				_panel(lintel+d*.018+x*.385*sign_x,x*.021,Y*.083,PEARL)
	# The open intercostal bays retain sky over the large optical axis.
	for i in 8:
		var a:=i*PI*.25
		var x:=X*cos(a)+Z*sin(a)
		var z:=x.cross(Y)
		var r:float=[6.29,5.55,5.01,5.55][i%4]
		var count:=12 if q==0 else 18
		_arc(p,x,Y,r+.335,5.821,.073,.103,GOLD,count,.026,PI*.483)
		if q>0: _arc(p+z*.057,x,Y,r+.34,5.833,.029,0.,LEAF,count,.026,PI*.483)
		var prev:=p+x*r+Y*.14
		var ties:=5 if q==0 else 9
		for j in ties:
			var t:=.033+(1.476-.033)*(j+1)/ties
			var n:=x*cos(t)+Y*sin(t)
			var mid:=p+x*r*cos(t)+Y*5.47*sin(t)
			var upper:=mid+n*.335
			var u:=x.cross(Y)*.033
			_f(prev-u,mid-u,upper-u,JADE if j%3!=1 else BLUE)
			if q>0:
				_f(prev-u,upper-u,upper+u,GOLD,prev+u)
			prev=mid
		var plumb:=p+x*r+Y*.372
		_lathe(plumb-Y*.191,plumb+Y*.134,.211,.142,GOLD,8,true)
		_orb(plumb+Y*.204,X*.116,Y*.233,Z*.116,ICE)
		# Three irregular surviving courses of patinated copper in the skirt.
		if i not in [1,2,6]:
			var b:=a+PI*.25
			var x2:=X*cos(b)+Z*sin(b)
			var r2:float=[6.29,5.55,5.01,5.55][(i+1)%4]
			var t:float=.185 if i==3 or i==7 else .347
			for j in 6:
				var u0:=j/6.
				var u1:=(j+1.)/6.
				var e:=(x*r).lerp(x2*r2,u0)
				var f:=(x*r).lerp(x2*r2,u1)
				e=e.normalized()*lerpf(r,r2,u0)
				f=f.normalized()*lerpf(r,r2,u1)
				var h:=t*(.64 if (i+j)%5==0 else 1.)
				var l0:=p+e+Y*.278
				var l1:=p+f+Y*.278
				var t0:=p+e*cos(h)+Y*5.47*sin(h)
				var t1:=p+f*cos(h)+Y*5.47*sin(h)
				_f(l0,t0,t1,JADE if j%2==0 else BLUE,l1)
				_f(t0,t0+Y*.053,t1+Y*.053,GOLD,t1)
				if q>0: _f(l0,l0+e*.008,t0+e*.008,OLD,t0)
	_arc(p+Y*5.671,X,-Z,1.189,1.189,.137,.116,JADE,24)
	_arc(p+Y*5.745,X,-Z,1.19,1.19,.166,.043,LEAF,24)

# Only shallow relief on walking surfaces. The original rose and its pointed
# tips remain visible through the gaps between the eight stone inserts.
func _procession() -> void:
	var center:=Vector3(0,.021,3.68)
	for i in 8:
		var a:=PI*.25*i
		var b:=a+PI*.25
		var mid:=(a+b)*.5
		var u:=X*cos(mid)-Z*sin(mid)
		var v:=Y.cross(u)
		var p:=center+u*2.88
		_arc(center,X,-Z,2.884,2.884,.886,0.,ONYX,7,a+.033,b-.033)
		_tiles(center+Y*.005,X,-Z,2.551,3.218,7,[BLUE,INK,BLUE,SAPPHIRE,BLUE,INK,BLUE],a+.044,b-.044)
		_arc(center+Y*.008,X,-Z,3.219,3.219,.042,0.,GOLD,7,a+.044,b-.044)
		_arc(center+Y*.008,X,-Z,2.536,2.536,.039,0.,GOLD,7,a+.044,b-.044)
		_star(p+Y*.009,u*.317,v*.296,LEAF,OLD)
		if q>0:
			for s:float in SIGNS:
				_star(p+Y*.011+v*.621*s-u*.057,u*.168,v*.148,SURF,JADE)
	for side:float in SIGNS:
		for span:Vector2 in [Vector2(7.139,10.15),Vector2(-16.02,.216)]:
			var c:=Vector3(side*1.697,.036,(span.x+span.y)*.5)
			var extent:=(span.y-span.x)*.5
			_block(c-Y*.02,X*.224,Y*.02,Z*extent,ONYX)
			_panel(c+X*.20+Y*.002,X*.016,-Z*extent,GOLD)
			_panel(c-X*.20+Y*.002,X*.016,-Z*extent,GOLD)
			var n:=ceili(extent*2.28)
			for k in n:
				var p:=c-Z*extent+Z*(k+.5)*2.*extent/n+Y*.003
				_panel(p,X*.174,-Z*(extent/n-.021),BLUE if k%2==0 else INK)
				_f(p+X*.138+Y*.007,p-Z*.306+Y*.007,p-X*.138+Y*.007,JADE if k%3 else OLD,p+Z*.306+Y*.007)
				if q>0 or k%3==0:
					_star(p+Y*.012,X*.114,Z*.193,LEAF if k%3==0 else EDGE,GOLD if k%3==0 else SAPPHIRE)
		# Cocked telescope targets are separate from the vanilla three nodes.
		var toe:=Vector3(side*8.15,0.,-5.58)
		_capital(toe+Y*2.831,.357)
		if q>0: _column_flutes(toe+Y*.45,.381,1.915)
		_lathe(toe+Y*2.937,toe+Y*3.126,.367,.313,BLUE,8,true)
		_orb(toe+Y*3.319,X*.153,Y*.298,Z*.14,ICE)
		_arc(toe+Y*3.377,X,Y,.331,.428,.048,.057,GOLD,14)
	# Segmented cross-aisles reach both observation cups. Gaps distinguish
	# them from the continuous brass meridian under the main arch.
	_link(Vector3(-3.53,0.,3.64),WEST)
	_link(Vector3(3.55,0.,3.34),EAST)
	_link(Vector3(-1.97,0.,-6.99),SUM)
	for p:Vector3 in [WEST,EAST,SUM]:
		var origin:=p+Y*.018
		_tiles(origin,X,-Z,.487,.911,24,[INK,BLUE,JADE,BLUE])
		_arc(origin+Y*.006,X,-Z,.523,.523,.042,0.,GOLD,24)
		_arc(origin+Y*.006,X,-Z,.917,.917,.043,0.,GOLD,24)
		for j in 4:
			var v:=X*cos(PI*.5*j)+Z*sin(PI*.5*j)
			_star(origin+v*.717+Y*.01,v*.184,Y.cross(v)*.148,LEAF,OLD)
	# A slight fan under each original signal makes it feel built into the
	# stone rather than temporarily placed on the deck.
	for p:Vector3 in [Vector3(-6,0,4),Vector3(6,0,0),Vector3(0,0,-8)]:
		_arc(p+Y*.052,X,-Z,.913,.913,.392,0.,ONYX,24)
		_arc(p+Y*.056,X,-Z,.773,.773,.044,0.,GOLD,24)
		_tiles(p+Y*.057,X,-Z,.892,1.046,32,[BLUE,BLUE,JADE,OLD])
		_arc(p+Y*.058,X,-Z,1.107,1.107,.046,0.,GOLD,24)
	# Shallow lapis facing in the stair approach.
	var threshold:=Vector3(0,.033,-15.521)
	_panel(threshold,X*1.421,-Z*.447,BLUE)
	for i in 7:
		var p:=threshold+X*.381*(i-3)
		_star(p+Y*.006,X*.161,Z*.315,GOLD if i==3 else SURF,OLD if i==3 else SAPPHIRE)

func _link(a:Vector3,b:Vector3) -> void:
	var d:=(b-a).normalized()
	var x:=Y.cross(d)
	var n:=ceili(a.distance_to(b))
	var step:=(a.distance_to(b)-1.04)/n
	for i in n:
		var c:=a+d*step*(i+.5)+Y*.021
		_panel(c,d*(step*.5-.021),x*.483,BLUE if i%2 else INK)
		for s:float in SIGNS:
			_panel(c+x*s*.407+Y*.006,d*(step*.5-.03),x*.031,GOLD)
		_star(c+Y*.009,x*.245,d*.319,JADE if i%3 else GOLD,SAPPHIRE if i%3 else LEAF)
		if q>0: _panel(c+Y*.014,x*.047,d*.047,PEARL)

func _landing() -> void:
	# Leave the portal, the reverse route, and the billboard intact. The
	# back of the old blue sign is a pocket chart with a hinged brass brim.
	var sign_back:=Vector3(2.22,1.32,9.192)
	_panel(sign_back,-X*.651,Y*.292,OLD)
	_panel(sign_back-Z*.004,-X*.623,Y*.264,BLUE)
	_panel(sign_back-Z*.008,-X*.581,Y*.221,ONYX)
	_arc(sign_back-Z*.012,-X,Y,.287,.174,.009,0.,GOLD,24)
	_arc(sign_back-Z*.016,(-X+Y*.29).normalized(),(X*.29+Y).normalized(),.499,.117,.012,0.,JADE,24)
	_star(sign_back-Z*.026,X*.111,Y*.157,LEAF,GOLD)
	for s:float in SIGNS:
		_star(sign_back+X*.418*s-Z*.027,X*.047,Y*.078,ICE,PEARL)
		_panel(sign_back+X*.632*s-Z*.019,-X*.017,Y*.248,LEAF)
		_beam(sign_back+X*.64*s+Y*.314,sign_back+X*.64*s-Y*.301,.045,.089,GOLD)
	# Southern ruins: a deep two-layer apse behind the portal, punctured by
	# glazed openings. No second ring in front of the usable return route.
	var p:=Vector3(0.,2.185,13.592)
	for s:float in SIGNS:
		var col:=p+X*3.393*s
		var upright:=col+X*s*2.995
		var lo:=0. if s<0. else PI-.942
		var hi:=.803 if s<0. else PI
		_arch_stones(p,-X,Y,3.396,2.273,.453,.414,lo,hi,7)
		_lathe(upright-Y*2.26,upright+Y*.141,.56,.365,BLUE,8,true)
		_capital(upright+Y*.12,.391)
		_arch_stones(col+X*s*1.499,-X,Y,1.499,1.344,.342,.373,0.,PI,12)
		var pin:=upright+Y*.249
		_lathe(pin-Y*.127,pin+Y*.849,.331,.074,JADE,8,true)
		_orb(pin+Y*.907,X*.136,Y*.288,Z*.136,GLASS)
		var sill:=col+X*s*1.499-Y*1.566
		_block(sill,X*1.494,Y*.187,Z*.224,INK)
		_block(sill+Y*.206,X*1.497,Y*.039,Z*.246,GOLD)
		for j in 4:
			var pillar:=col+X*s*(.363+.76*j)
			_lathe(pillar-Y*1.402,pillar+Y*.055,.136,.092,INK,6,true)
		for j in 3:
			var slat:=col+X*s*(.743+.76*j)
			_panel(slat+Y*.336-Z*.099,X*.019,Y*.365,OLD)
			_arc(slat,-X,Y,.38,.661,.074,.073,GOLD,8,0.,PI)
			_panel(slat-Y*.719-Z*.103,X*.034,Y*.601,GLASS)
			_star(slat-Z*.115,X*.125,Y*.177,LEAF,OLD)
		var shoulder:=Vector3(s*2.135,1.013,13.112)
		_block(shoulder,X*1.009,Y*.446,Z*.151,INK)
		_ornament(shoulder-Z*.159,-X,Y,.966,.349,3,JADE)
		_block(shoulder+Y*.465,X*1.057,Y*.044,Z*.181,GOLD)
		# Triangulation line from the archive, interrupted where the
		# upper storey of the north-facing arcade has fallen away.
		_beam(col+Y*.24,col+X*s*2.989+Y*.24,.094,.116,OLD)
	_arc(p+Z*.089,-X,Y,3.596,2.466,.123,.179,JADE,26,0.,PI)
	_arc(p-Z*.016,-X,Y,3.601,2.466,.041,0.,LEAF,26,0.,PI)
	for j in 13:
		var t:=(j+.5)*PI/13.
		var dir:=X*cos(t)+Y*sin(t)
		var a:=p+X*3.596*cos(t)+Y*2.466*sin(t)
		var b:=a+dir*(.653 if j==6 else .213)
		_beam(a,b,.055,.064,OLD)
		_orb(b,X*.076,Y*(.174 if j==6 else .107),Z*.076,STAR if j%2==0 else GOLD)
	var foot:=Vector3(0.,.019,11.55)
	_tiles(foot,X,-Z,1.358,1.961,27,[BLUE,JADE,INK],-.351,PI+.351)
	_arc(foot+Y*.006,X,-Z,1.392,1.392,.057,0.,GOLD,27,-.351,PI+.351)
	_arc(foot+Y*.006,X,-Z,1.931,1.931,.038,0.,LEAF,27,-.351,PI+.351)
	for i in 9:
		var t:=PI*(i+.5)/9.
		var d:=X*cos(t)-Z*sin(t)
		_star(foot+Y*.009+d*1.658,Y.cross(d)*.15,d*.216,LEAF,OLD)

# Only the mantle OUTSIDE the physical walking contour is used for these
# jagged ranges. The gaps are silhouette breaks, not holes in the floor.
func _islands() -> void:
	for s:float in SIGNS:
		var tower:=Vector3(-26.53,5.86,-4.88) if s<0. else Vector3(26.82,5.19,-3.87)
		var lower:=Vector3(-27.37,3.98,-16.46) if s<0. else Vector3(24.41,4.81,-18.54)
		_watchtower(tower,1.83 if s<0. else 1.56,s<0.)
		_watchtower(lower,1.49 if s<0. else 1.926,s>0.)
		var d:=(lower-tower).normalized()
		var lateral:=d.cross(Y).normalized()
		var half:=tower.distance_to(lower)*.5
		var p:=(lower+tower)*.5-Y*.648
		_arc(p,d,Y,half,4.513,.593,.763,INK,9,.128,1.21)
		_arc(p,d,Y,half,4.513,.593,.763,BLUE,8,2.12,PI-.15)
		for a:Vector2 in [Vector2(.137,1.187),Vector2(2.131,PI-.14)]:
			_arc(p+lateral*.396,d,Y,half,4.513,.084,0.,GOLD,9,a.x,a.y)
			_arc(p-lateral*.396,d,Y,half,4.513,.084,0.,GOLD,9,a.x,a.y)
		# A broken arc of voussoirs continues in free fall above the gully.
		for j in 3:
			var t:=1.363+j*.253
			var axis:=d*cos(t)+Y*sin(t)
			var pos:=p+d*half*cos(t)+Y*4.513*sin(t)+lateral*(.44*float(j-1))
			var width:=lateral.rotated(d,j*.361)
			var h:=axis.rotated(lateral,.124+j*.27)
			_block(pos+Y*(.305 if j!=1 else 1.15),h.cross(width)*(.466 if j==0 else .312),h*.282,width*.32,INK)
		# Named shards of the dark volcanic pedestal, with a quartz cleavage
		# on the inward face. Their tip heights follow the contour rather
		# than a periodic fence or a second closed wall.
		var spurs: Array = [[-24.,2.34,3.37],[-24.6,4.32,.741],[-24.6,3.71,-1.34],[-26.25,4.58,-6.62],[-25.51,2.95,-8.25],[-26.2,4.4,-12.1],[-25.12,3.23,-21.6],[-20.,4.64,-25.72]] if s<0 else [[24.63,3.12,3.97],[26.74,2.62,1.61],[26.34,4.32,-1.16],[25.4,4.18,-7.2],[24.78,4.55,-10.71],[23.74,3.66,-13.44],[24.33,4.39,-22.87],[25.06,5.74,-24.99]]
		for j in spurs.size():
			var v:Array=spurs[j]
			var tip:=Vector3(v[0]+s*1.51,v[1],v[2])
			_spur(tip,1.223+.43*sin(j*2.7),j)
		_commit("AtlasCrags" if s<0. else "SpectralCrags")
	# Archive at the rear of the moving tube. Its pointed apertures sit
	# below the optical axis, with a collapsed central section.
	for s:float in SIGNS:
		for j in 3:
			var p:=Vector3((2.59+2.536*j)*s,3.765+j*.43,-31.79-(1.4 if s>0 else 0.))
			var top:=p+Y*(.23 if j==0 else 1.55)
			_lathe(Vector3(p.x,-.16,p.z),top,.81,.503,BLUE,8,true)
			_lathe(top-Y*.08,top+Y*.238,.573,.737,OLD,8,true)
			_lathe(top+Y*.238,top+Y*.398,.737,.583,JADE,8,true)
			_orb(top+Y*.519,X*.165,Y*.304,Z*.165,STAR)
			if j>0:
				var c:=p-X*1.268*s
				_arc(c,X,Y,1.254,1.827,.342,.632,BLUE,10,0.,PI)
				_arc(c+Z*.329,X,Y,1.216,1.788,.061,0.,GOLD,10,0.,PI)
				_panel(c+Z*.114,X*.051,Y*1.513,GOLD)
				_star(c+Z*.187,X*.429,Y*.627,LEAF,JADE)
		var bank:=Vector3(s*12.7,0.,-33.12)
		for j in 4:
			_spur(bank+Vector3(s*1.69*j,3.872+2.071*cos(j*.79),j*.351),1.365,j+2)
	# Deliberately low fragment through the center, under the far line of sight.
	_block(Vector3(0,1.57,-32.58),X*3.4,Y*1.636,Z*.398,ONYX)
	_block(Vector3(.34,3.243,-32.58),X*3.6,Y*.081,Z*.472,JADE)
	for j in 8:
		var p:=Vector3((j-3.5)*.81,3.149,-32.042)
		_panel(p,X*.311,Y*.042,GLASS)

func _watchtower(c:Vector3,r:float,tall:bool) -> void:
	var foot:=Vector3(c.x,-.21,c.z)
	_lathe(foot,c,r*1.27,r,INK)
	_lathe(c-Y*.269,c,r*1.036,r*1.201,OLD,8,true)
	_lathe(c,c+Y*.179,r*1.213,r*1.16,EDGE,8,true)
	_lathe(c+Y*.18,c+Y*1.96,r*.905,r*.883,ONYX)
	_lathe(c+Y*1.96,c+Y*2.168,r*1.145,r*1.072,GOLD,8,true)
	for j in 8:
		var a:=j*PI*.25
		var d:=X*cos(a)+Z*sin(a)
		var x:=Y.cross(d)
		var light:=c+d*r*.836+Y*1.043
		_panel(light,x*r*.232,Y*.714,OLD)
		_panel(light+d*.023,x*r*.185,Y*.618,GLASS if j%3!=0 else SAPPHIRE)
		_panel(light+d*.047,x*.038,Y*.641,INK)
		_panel(light+d*.044+Y*.249,x*r*.211,Y*.039,INK)
		if q>0:
			var gap:=c+d*r*.997-Y*.918
			_panel(gap,x*r*.259,Y*.313,SHADE)
			_panel(gap+d*.014,x*r*.182,Y*.185,GLASS if j%2==1 else JADE)
	var apex:=c+Y*(4.44 if tall else 3.36)
	if tall:
		_lathe(c+Y*2.169,c+Y*3.864,r*1.083,r*.27,JADE)
		_lathe(c+Y*3.856,apex,r*.275,.108,GOLD,8,true)
		_orb(apex+Y*.222,X*.122,Y*.383,Z*.122,ICE)
		if q>0:
			for i in 8:
				var d:=X*cos((i+.5)*PI*.25)+Z*sin((i+.5)*PI*.25)
				var u:=Y.cross(d)*.041
				var a:=c+d*r*1.092+Y*2.148
				var b:=c+d*r*.278+Y*3.866
				_f(a-u,a+u,b+u,GOLD,b-u)
	else:
		var h:=c+Y*2.17
		_arc(h,X,Y,r*.911,r*.921,.109,.123,GOLD,12,0.,PI)
		_arc(h,Z,Y,r*.925,r*.943,.102,.127,JADE,12,0.,PI)
		_lathe(h,h+Y*1.24,.146,.069,OLD,6)
		_orb(h+Y*1.179,X*.149,Y*.242,Z*.131,STAR)

func _spur(tip:Vector3,r:float,number:int) -> void:
	var base:=Vector3(tip.x,-.124,tip.z)
	var apex:=tip+X*(.56*cos(number*.96))+Z*(.73*sin(number*1.23))
	var n:=5 if q==0 else 7
	for j in n:
		var t:=(j+.241)*TAU/n+number*1.26
		var u:=(j+1.241)*TAU/n+number*1.26
		var a:=X*cos(t)+Z*sin(t)
		var b:=X*cos(u)+Z*sin(u)
		var lo:=base+a*r
		var hi:=base+b*r
		var lip:=base.lerp(apex,.739+.131*sin(t*3.))+a*r*.728
		var rim:=base.lerp(apex,.739+.131*sin(u*3.))+b*r*.728
		var face:Color=[ONYX,INK,BLUE,INK,GREY][(number+j)%5]
		_f(lo,lip,rim,face,hi)
		_f(lip,apex,rim,LILAC if j==0 else face.lightened(.073))
		if j%4==0 and q>0:
			var ledge:=lip.lerp(rim,.181)
			_f(lip+a*.014,apex+a*.014,ledge+a*.014,JADE if j==0 else GREY)
