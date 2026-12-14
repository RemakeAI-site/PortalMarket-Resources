extends RefCounted

# Затонувший Порт, world 7. Coordinates are in the unmodified harbor atlas.
# Static opaque batches only. Wind is evaluated by the vertex shader on the
# free hems. No interaction proxies, frame callbacks, light sources or tide edits.
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BOTH := [-1.0,1.0]
const IRON := Color("242f3a")
const TAR := Color("362836")
const CEDAR := Color("85533e")
const OAK := Color("ba8051")
const ROPE := Color("be9560")
const SHADE := Color("442e2b")
const BRASS := Color("e9ab5d")
const OLD := Color("ad663d")
const GILT := Color("ffd288")
const IVORY := Color("ffe6af")
const JADE := Color("27857d")
const TEAL := Color("165361")
const DEEP := Color("103946")
const MINT := Color("7cd8b7")
const RED := Color("c6402c")
const LIGHT := Color("ff922c")

# Surface channels carried by UV2.x, not extra materials or draw calls.
const WOOD := 0.0
const METAL := 1.0
const LAMP := 2.0
const CLOTH := 3.0
const DECK := 4.0
const SAIL := 5.0
const ENAMEL := 6.0
const LINE := 7.0

const FINISH := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D wood : repeat_enable, filter_linear_mipmap;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
varying vec3 site;
void vertex() {
    site=VERTEX;
    if (UV2.y>0.0) {
        float wind=sin(site.x*2.8+site.z*1.7+TIME*1.7)+.30*sin(site.x*6.4+site.y*4.8-TIME*2.3);
        VERTEX.x-=UV2.y*wind*.18;
        VERTEX.z+=UV2.y*wind;
        VERTEX.y+=UV2.y*wind*.19;
    }
}
float edge(float d, float px) {return 1.-smoothstep(-px,px,d);}
void fragment() {
    vec3 col=COLOR.rgb;
    if(!OUTPUT_IS_SRGB) col=pow(col,vec3(2.2));
    float mode=floor(UV2.x+.5);
    float spots=texture(salt,site.xz*.62+vec2(site.y*.29,site.y*.91)).r;
    float rough=.64;
    float metal=.0;
    float glow=.044;
    vec3 shine=vec3(0.);
    if (mode==4.) {
        vec2 g=UV;
        float fiber=texture(wood,vec2(g.y*.41,g.x*1.63)).r;
        float hair=texture(wood,vec2(g.y*1.13,g.x*3.47)).r;
        float wet=smoothstep(.84,.99,spots+sin(g.x*16.+g.y)*.038);
        float transverse=min(g.y,1.-g.y);
        float end=min(g.x,1.-g.x);
        vec2 px=clamp(fwidth(g),vec2(.0002),vec2(.07));
        float bezel=smoothstep(.0,.038,transverse+.23*px.y)*smoothstep(.0,.009,end+.2*px.x);
        float abrasion=1.-smoothstep(.0,.022,abs(transverse-.041)+.48*px.y);
        col*=clamp(.93+1.35*(fiber-.86)+.68*(hair-.86)+.58*(spots-.85),.56,1.28);
        col*=mix(.53,1.,bezel);
        col+=vec3(.11,.076,.042)*abrasion;
        vec2 nail=vec2((end-.051)*3.35,(g.y-.5)*.381);
        float r=length(nail);
        float aa=clamp(length(px*vec2(3.35,.381))*.45,.001,.025);
        col=mix(col,vec3(.12,.09,.10),edge(r-.032,aa));
        col=mix(col,vec3(.80,.51,.28),edge(r-.021,aa));
        col=mix(col,vec3(.21,.15,.13),edge(r-.017,aa)*edge(abs(nail.x+nail.y)-.004,aa));
        rough=.62-.26*wet;
        metal=.09;
    } else if(mode==0.) {
        float fiber=texture(wood,vec2(site.x+site.z,site.y*.82)).r;
        col*=.94+1.64*(fiber-.86)+.45*(spots-.84);
        rough=.73;
    } else if(mode==1. || mode==6.) {
        metal=mode==1. ? .32 : .10;
        rough=.31+.23*(1.-spots);
        float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
        shine=vec3(.11,.15,.16)*rim*rim*rim;
        col*=1.+.95*(spots-.86);
        glow=mode==1. ? .17 : .11;
    } else if(mode==2.) {
        glow=.72+.32*abs(dot(NORMAL,VIEW))+.13*cos(UV.x*3.14159-1.57);
        col*=vec3(1.,.98,.91);
        rough=.18;
    } else if(mode==3. || mode==5.) {
        vec2 g=UV;
        if (mode==5.) {
            // A gilded oriole flying across a weather-stained, split topsail.
            vec2 p=(g-vec2(.50,.423))*vec2(1.,.70);
            float wing=abs(p.x);
            float pixel=clamp(length(fwidth(p))*.54,.001,.025);
            float upper=abs(wing-.168)*.61-.142;
            float lower=.087-.65*wing+pow(max(0.,wing-.244),2.)*4.0;
            float bird=edge(max(max(upper-p.y,p.y-lower),wing-.322),pixel);
            float tail=edge(max(max(wing-.014-p.y*.29,.042-p.y),p.y-.155),pixel);
            float beak=edge(length((p-vec2(.008,-.032))*vec2(.74,1.))-.034,pixel);
            float roundel=edge(abs(length(p)-.228)-.010,pixel);
            float border=min(min(g.x,1.-g.x),g.y*.85);
            float trim=edge(abs(border-.057)-.008,pixel)+edge(abs(border-.032)-.003,pixel);
            float join=abs(fract(g.x*8.)-.5);
            float faded=(1.-smoothstep(.0,.07,join))*(1.-smoothstep(.02,.13,fwidth(g.x)*8.));
            col*=.90+.13*sin(g.x*24.+g.y*2.6)+.11*faded;
            col=mix(col,vec3(.99,.74,.36),clamp(max(max(bird,max(tail,beak)),max(roundel*.84,trim)),0.,1.));
            col*=1.-.33*smoothstep(.64,1.,g.y);
        }
        col*=1.+.87*(spots-.86);
        rough=.87;
        glow=.19;
    } else {
        col*=.99+.89*(spots-.85);
        rough=.85;
    }
    ALBEDO=col;
    ROUGHNESS=rough;
    METALLIC=metal;
    SPECULAR=.37;
    EMISSION=col*glow+shine;
}
"""

var st: SurfaceTool
var frame := Transform3D.IDENTITY
var detail := false
var material: ShaderMaterial
var triangles := 0

static func decorate(parent: Node3D, quality: int) -> void:
	var kit = new()
	kit.detail = quality > 0
	kit.material = ShaderMaterial.new()
	var fx := Shader.new()
	fx.code = FINISH
	kit.material.shader = fx
	kit.material.set_shader_parameter("wood", load("res://portal_surfaces/textures/field_finish/wood_tone.png"))
	kit.material.set_shader_parameter("salt", load("res://portal_surfaces/textures/field_finish/metal_tone.png"))
	kit.begin()
	kit.boardwalk()
	kit.finish(parent,"SaltwoodQuay")
	kit.begin()
	kit.archway()
	kit.frontage()
	kit.finish(parent,"HarbormasterArch")
	kit.begin()
	kit.oriole()
	kit.finish(parent,"OrioleRigging")
	kit.begin()
	kit.piles()
	kit.finish(parent,"FishingPierLamps")
	kit.begin()
	kit.lightstation()
	kit.finish(parent,"BeaconGallery")

func begin() -> void:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	frame=Transform3D.IDENTITY
	triangles=0

func finish(parent: Node3D, label: String) -> void:
	var batch:=MeshInstance3D.new()
	batch.name=label
	st.index()
	batch.mesh=st.commit()
	batch.material_override=material
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.extra_cull_margin=.14
	batch.set_meta("triangles",triangles)
	parent.add_child(batch)

func vertex(p: Vector3, uv: Vector2, style: float, swing: float=0.) -> void:
	st.set_uv(uv)
	st.set_uv2(Vector2(style,swing))
	st.add_vertex(frame*p)

func tri(a: Vector3,b: Vector3,c: Vector3,col: Color,style: float=METAL) -> void:
	st.set_normal(frame.basis*(c-a).cross(b-a).normalized())
	st.set_color(col)
	vertex(a,Vector2.ZERO,style)
	vertex(b,Vector2.RIGHT,style)
	vertex(c,Vector2.ONE,style)
	triangles+=1

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,style: float=METAL) -> void:
	st.set_normal(frame.basis*(d-a).cross(b-a).normalized())
	st.set_color(col)
	vertex(a,Vector2.ZERO,style)
	vertex(b,Vector2.RIGHT,style)
	vertex(c,Vector2.ONE,style)
	vertex(a,Vector2.ZERO,style)
	vertex(c,Vector2.ONE,style)
	vertex(d,Vector2.DOWN,style)
	triangles+=2

func rod(a: Vector3,b: Vector3,r: float,col: Color,style: float=METAL,sides: int=4,ratio: float=1.,cap: bool=false) -> void:
	var axis:=(b-a).normalized()
	var dx:=(axis.cross(Y if absf(axis.y)<.96 else Z)).normalized()*r
	var dz:=axis.cross(dx)
	var u:=dx
	for j in sides:
		var t:=TAU*float(j+1)/sides
		var v:=dx*cos(t)+dz*sin(t)
		quad(a+u,b+u*ratio,b+v*ratio,a+v,col,style)
		if cap:
			tri(a,a+u,a+v,col.darkened(.21),style)
			tri(b,b+v*ratio,b+u*ratio,col.lightened(.08),style)
		u=v

func arc(a: Vector3,b: Vector3,drop: float,t: float) -> Vector3:
	return a.lerp(b,t)-Y*(4.*drop*t*(1.-t))

func cord(a: Vector3,b: Vector3,drop: float,r: float=.021,steps: int=6,col: Color=ROPE) -> void:
	var u:=a
	for i in steps:
		var v:=arc(a,b,drop,float(i+1)/steps)
		rod(u,v,r,col,LINE,3)
		u=v

func lamp(pos: Vector3,scale: float=1.) -> void:
	# pos is the suspension eye, shell narrows above the oil reservoir.
	var a:=pos-Y*(.08*scale)
	var b:=pos-Y*(.21*scale)
	var c:=pos-Y*(.57*scale)
	rod(pos,a,.053*scale,OLD,METAL,5)
	rod(a,b,.073*scale,TEAL,ENAMEL,6,2.38)
	rod(b,c,.132*scale,LIGHT,LAMP,6,.83)
	rod(c,c-Y*.067*scale,.148*scale,BRASS,METAL,6,.71,true)
	for j in 3:
		var v:=(X*cos(TAU*j/3.)+Z*sin(TAU*j/3.))*scale
		rod(b+v*.148,c+v*.117,.016*scale,IRON,METAL,3)

func boardwalk() -> void:
	# The walk is flush with the original curb, never higher than the floor trim.
	var front:=9.96
	var step:=.375
	var timber:=[Color("99644b"),Color("925e4a"),Color("845742"),Color("a06a4f"),Color("86543f")]
	quad(Vector3(-1.68,.012,-7.29),Vector3(1.68,.012,-7.29),Vector3(1.68,.012,front),Vector3(-1.68,.012,front),TAR,WOOD)
	for j in 46:
		var z:=front-(j+.5)*step
		var top:=.050+.0023*sin(float(j)*1.71)
		var a:=Vector3(-1.67,top,z-.182)
		var b:=Vector3(1.67,top,z-.182)
		var d:=Vector3(-1.67,top,z+.182)
		var c:=Vector3(1.67,top,z+.182)
		quad(a,b,c,d,timber[(j*3+j/4)%timber.size()],DECK)
		quad(d,c,c-Y*.044,d-Y*.044,SHADE,WOOD)
		quad(b,a,a-Y*.044,b-Y*.044,SHADE,WOOD)
	for s in BOTH:
		for i in 12:
			var a:=Vector3(s*1.615,.059,front-i*1.4375-.016)
			var b:=a-Z*1.408
			var w:=X*.067
			quad(a-w,a+w,b+w,b-w,TEAL if i%3 else DEEP,ENAMEL)
			quad(a-w-X*.018,a-w,b-w,b-w-X*.018,BRASS)
			quad(a+w,a+w+X*.014,b+w+X*.014,b+w,OLD)
			for j in 2:
				var p:=a-Z*(.08+1.24*j)+Y*.003
				quad(p-X*.031,p-Z*.05,p+X*.031,p+Z*.05,GILT)
	# Inlaid sounding compass: bronze outer ring, enamel winds, mother-of-pearl.
	var p:=Vector3(0,.064,5.23)
	var segs:=64 if detail else 48
	for i in segs:
		var a:=TAU*float(i)/segs
		var b:=TAU*float(i+1)/segs
		var u:=-Z*cos(a)+X*sin(a)
		var v:=-Z*cos(b)+X*sin(b)
		tri(p,p+u*1.32,p+v*1.32,DEEP if i%2 else Color("194653"),ENAMEL)
		quad(p+u*1.32,p+v*1.32,p+v*1.32-Y*.016,p+u*1.32-Y*.016,OLD)
		var o:=p+Y*.0025
		quad(o+u*1.26,o+v*1.26,o+v*1.32,o+u*1.32,BRASS if i%4 else GILT)
		quad(o+u*1.065,o+v*1.065,o+v*1.107,o+u*1.107,OLD if i%2 else BRASS)
		var normal:=(v-u).normalized()*.012
		var size:=1.108 if i%(segs/8)==0 else 1.173
		quad(o+u*size-normal,o+u*size+normal,o+u*1.26+normal,o+u*1.26-normal,IVORY)
	for i in 16:
		var a:=float(i)*TAU/16.
		var u:=X*sin(a)-Z*cos(a)
		var v:=(Z*sin(a)+X*cos(a))*(.125 if i%2==0 else .058)
		var o:=p+Y*(.005 if i%2 else .007)
		var r:=.68 if i%2 else (.89 if i%4 else 1.047)
		var point:=o+u*r
		tri(o,point,o+u*.285-v,RED if i==0 else (IVORY if i%2==0 else MINT),ENAMEL)
		tri(o,o+u*.285+v,point,OLD if i%2==0 else JADE)
	rod(p+Y*.007,p+Y*.025,.145,BRASS,METAL,12,.87,true)
	rod(p+Y*.024,p+Y*.038,.084,JADE,ENAMEL,8,.67,true)

func crest(c: Vector3,r: float) -> void:
	# Enamel medallion and wrought, split-fluke anchor.
	for i in 20:
		var a:=TAU*i/20.
		var b:=TAU*(i+1)/20.
		var u:=(X*cos(a)+Y*sin(a))*r
		var v:=(X*cos(b)+Y*sin(b))*r
		tri(c,c+v*.88,c+u*.88,DEEP,ENAMEL)
		quad(c+u*.88,c+v*.88,c+v,c+u,BRASS)
		quad(c+u,c+v,c+v-Z*r*.21,c+u-Z*r*.21,OLD)
	var p:=c+Z*r*.054
	rod(p-Y*r*.57,p+Y*r*.43,r*.069,GILT,METAL,5)
	rod(p-X*r*.4+Y*r*.23,p+X*r*.4+Y*r*.23,r*.053,GILT)
	for i in 9:
		var a:=TAU*i/9.
		var b:=TAU*(i+1)/9.
		var o:=p+Y*r*.55
		var u:=(X*cos(a)+Y*sin(a))*r
		var v:=(X*cos(b)+Y*sin(b))*r
		quad(o+v*.092,o+u*.092,o+u*.176,o+v*.176,GILT)
	for s in BOTH:
		var dx:Vector3=X*r*s
		var u:=p-Y*r*.54
		var v:=p+dx*.38-Y*r*.38
		var end:=p+dx*.58-Y*r*.12
		rod(u,v,r*.062,GILT)
		rod(v,end,r*.061,GILT)
		tri(p+dx*.65-Y*r*.018,p+dx*.39-Y*r*.124,p+dx*.615-Y*r*.27,GILT)

func pennants(a: Vector3,b: Vector3,drop: float,count: int) -> void:
	cord(a,b,drop,.026,10,SHADE)
	var colors:=[RED,IVORY,TEAL,BRASS,JADE,IVORY,RED]
	for i in count:
		var t:=(i+1.)/(count+1.)
		var u:=arc(a,b,drop,t-.30/(count+1.))
		var v:=arc(a,b,drop,t+.30/(count+1.))
		var w:=(u+v)*.5-Y*(.46+.085*sin(i*2.7))+Z*.098+X*.08
		var color:Color=colors[i%colors.size()]
		tri(u,v,w,color,CLOTH)
		if i%2==0:
			quad(u.lerp(w,.25)+Z*.008,v.lerp(w,.25)+Z*.008,v.lerp(w,.40)+Z*.008,u.lerp(w,.40)+Z*.008,IVORY,CLOTH)

func archway() -> void:
	var center:=Vector3(0,3.24,-1.138)
	# Repoussé copper follows the existing arch rather than replacing its stone.
	for i in 32:
		var a:=PI*float(i)/32.
		var b:=PI*float(i+1)/32.
		var u:=Vector3(3.24*cos(a),1.86*sin(a),0)
		var v:=Vector3(3.24*cos(b),1.86*sin(b),0)
		var m:=Vector3(cos(a)/3.24,sin(a)/1.86,0).normalized()
		var n:=Vector3(cos(b)/3.24,sin(b)/1.86,0).normalized()
		for j in 3:
			var lo:float=[-.207,-.166,-.044][j]
			var hi:float=[-.166,-.044,.0][j]
			quad(center+u+m*lo,center+v+n*lo,center+v+n*hi,center+u+m*hi,TEAL if j==1 else BRASS)
		if i%2==0:
			var stud:=center+u-m*.103
			quad(stud+Y*.037+Z*.009,stud+X*.037+Z*.009,stud-Y*.037+Z*.009,stud-X*.037+Z*.009,GILT)
	# The nameplate and all game labels are original and untouched.
	var plate:=Vector3(0,4.63,-1.101)
	for s in BOTH:
		var x:float=3.24*s
		var base:=Vector3(x,.23,-1.62)
		for y in [.123,.235,2.77,2.89]:
			for face in 4:
				var p:Vector3=base+Y*y
				var dx:=X.rotated(Y,PI*.5*face)*.414
				var out:=Z.rotated(Y,PI*.5*face)*.414
				quad(p+out-dx,p+out+dx,p+out+dx+Y*.075,p+out-dx+Y*.075,BRASS if y<.15 or y>2.8 else TEAL)
		# Salt-streaked hanging tabard on each existing pier.
		var top:=Vector3(x,2.97,-1.18)
		var end:=top-Y*1.61+Z*.042
		quad(top-X*.255,top+X*.255,end+X*.255,end-X*.255,TEAL,CLOTH)
		tri(end-X*.255,end+X*.255,end-Y*.271,TEAL,CLOTH)
		for edge in BOTH:
			var dx:Vector3=X*edge
			quad(top+dx*.229+Z*.006,top+dx*.246+Z*.006,end+dx*.246+Z*.006,end+dx*.229+Z*.006,BRASS)
			rod(end+dx*.251,end-Y*.271,.018,BRASS)
		var pc:=top-Y*.716+Z*.071
		tri(pc-X*.153,pc+Y*.389,pc,IVORY,METAL)
		tri(pc+X*.153,pc+Y*.389,pc,OLD,METAL)
		tri(pc-X*.153,pc-Y*.389,pc,OLD,METAL)
		tri(pc+X*.153,pc-Y*.389,pc,IVORY,METAL)
		var beam:=Vector3(s*2.46,3.25,-1.065)
		rod(Vector3(x,3.27,-1.22),beam,.066,BRASS,METAL,5)
		rod(Vector3(x,2.76,-1.18),beam,.041,OLD)
		rod(beam,beam-Y*.143,.024,ROPE,LINE)
		lamp(beam-Y*.143,1.08)
		# High rigging; even the lowest free hem clears the player and station UI.
		var start:=Vector3(x,4.67,-1.59)
		var tie:=Vector3(-7.65,4.27,1.7) if s<0. else Vector3(8.35,5.1,-4.02)
		rod(Vector3(x,3.28,-1.59),start,.088,CEDAR,WOOD,6,.63,true)
		rod(tie-Y*1.15,tie,.072,CEDAR,WOOD,5,.64,true)
		rod(start-Y*.14,start+Y*.024,.083,BRASS,METAL,6,.61,true)
		pennants(start-Y*.107,tie-Y*.01,.56,7 if s<0. else 8)
		rod(plate-X*1.714+Y*.234*s,plate+X*1.714+Y*.234*s,.039,BRASS)
		rod(plate+X*1.714*s-Y*.234,plate+X*1.714*s+Y*.234,.037,BRASS)
		rod(Vector3(x,3.43,-1.52),Vector3(s*1.42,4.86,-1.42),.038,OLD,LINE)
	crest(Vector3(0,5.45,-1.02),.581)

# Same station curve as the original hull shell. The gap on port and broken
# starboard stern are intentional; strakes end there, exposing the ribs.
func sheer(t: float,f: float,side: float) -> Vector3:
	var z:=-4.55+t*8.89
	var beam:=.11+2.03*pow(maxf(.0001,sin(t*PI)),.68)
	var bow:=.66*pow(absf(t-.48)*2.,2.8)
	return Vector3(side*(beam*pow(f,.61)+.025),.09+(1.05+bow)*f,z)

func strakes() -> void:
	for s in BOTH:
		for i in 24:
			if s>0. and i in [3,4,5]: continue
			var a:=float(i)/24.
			var b:=float(i+1)/24.
			var levels:=[.48,.526,.757,.906,.945]
			for k in [0,2,3]:
				if s<0. and i in [11,12] and k>=2: continue
				var color:Color=[OLD,IRON,TEAL,BRASS][k]
				quad(sheer(a,levels[k],s),sheer(b,levels[k],s),sheer(b,levels[k+1],s),sheer(a,levels[k+1],s),color,ENAMEL if k==2 else METAL)
			if i in [6,9,14,17,20]:
				var c:Vector3=sheer((a+b)*.5,.83,s)+X*(s*.057)
				var d:=(sheer(b,.83,s)-sheer(a,.83,s)).normalized()
				var l:=(sheer((a+b)*.5,.93,s)-sheer((a+b)*.5,.73,s)).normalized()
				var n:Vector3=d.cross(l).normalized()*-s
				for j in 8:
					var f:=TAU*j/8.
					var g:=TAU*(j+1)/8.
					var u:=d*cos(f)+l*sin(f)
					var v:=d*cos(g)+l*sin(g)
					quad(c+u*.125,c+v*.125,c+v*.083+n*.024,c+u*.083+n*.024,BRASS)
					tri(c+n*.021,c+u*.083+n*.024,c+v*.083+n*.024,IRON if i%2 else LIGHT,ENAMEL if i%2 else LAMP)
					quad(c+u*.125,c+v*.125,c+v*.125-X*s*.103,c+u*.125-X*s*.103,OLD)
	for t in [0.,1.]:
		var f:=1. if t>0. else -1.
		for i in 7:
			var a:=maxf(.001,float(i)/7.)
			var b:=(i+1.)/7.
			quad(sheer(t,a,-1.),sheer(t,a,1.),sheer(t,b,1.),sheer(t,b,-1.),CEDAR if i%2 else OAK,WOOD)
		var toe:=sheer(t,.015,1.)-X*.027
		var head:=sheer(t,1.,1.)-X*.13+Y*.18+Z*f*.06
		rod(toe,head,.109,CEDAR,WOOD,6,1.35,true)
		rod(head-Y*.233,head-Y*.132,.165,BRASS,METAL,6)

func cloth_point(u: float,v: float) -> Vector3:
	# Square topsail set obliquely to the old yard. Real torn edge geometry
	# keeps it opaque on WebGL and gives it a legible silhouette at distance.
	var x:=(u-.5)*(3.85-.24*v)
	var hem:=.105*sin(u*35.)+.088*sin(u*71.)+.084*sin(u*13.)
	hem+=.43*exp(-absf(u-.79)*67.)+.36*exp(-absf(u-.207)*41.)
	var billow:=sin(u*PI)*sin(v*PI)
	return Vector3(-.84+x-.43*v+.17*billow,6.45+.168*x-v*(2.11-hem)-.16*billow,2.355+.52*x+.497*billow+.065*v*sin(u*19.))

func topsail() -> void:
	var nx:=32 if detail else 20
	var ny:=11 if detail else 7
	for i in nx:
		for j in ny:
			var u:=float(i)/nx
			var v:=float(j)/ny
			var a:=cloth_point(u,v)
			var b:=cloth_point(u+1./nx,v)
			var d:=cloth_point(u,v+1./ny)
			st.set_normal(frame.basis*(d-a).cross(b-a).normalized())
			st.set_color(RED)
			for k in [0,1,2,0,2,3]:
				var p:=u+(1./nx if k==1 or k==2 else 0.)
				var q:=v+(1./ny if k>=2 else 0.)
				vertex(cloth_point(p,q),Vector2(p,q),SAIL,q*.104*sin(p*PI))
			triangles+=2

func oriole() -> void:
	var w:=Transform3D(Basis(Y,-.44),Vector3(17.2,0,-1.6))
	frame=w*Transform3D(Basis(Z,-.13),Vector3(0,.03,0))
	strakes()
	var heel:=Vector3(-.613,4.08,2.25)
	var peak:=Vector3(-.898,6.94,2.355)
	var left:=cloth_point(0.,0.)
	var right:=cloth_point(1.,0.)
	var aft:=Vector3(-.63,4.87,-1.1)
	rod(heel-Y*.12,peak,.122,CEDAR,WOOD,7,.54,true)
	rod(left-(right-left)*.054,right+(right-left)*.054,.085,OAK,WOOD,6,.84,true)
	for j in [.036,.093,.779,.835,.951]:
		var p:=heel.lerp(peak,j)
		rod(p,p+Y*.065,.139-.054*j,ROPE if j<.8 else BRASS,METAL,6)
	topsail()
	cord(peak-Y*.048,aft,.17,.028,8)
	cord(peak-Y*.13,left,.09,.024,5)
	cord(peak-Y*.13,right,.09,.024,5)
	var sprit:=Vector3(-.055,2.566,5.39)
	rod(Vector3(0,1.486,3.33),sprit,.116,CEDAR,WOOD,6,.53,true)
	cord(heel,sprit,.108,.023,6)
	cord(sprit,Vector3(0,.56,4.329),.125,.03,4)
	cord(aft,Vector3(0,1.77,-4.567),.18,.029,5)
	cord(heel,aft,.337,.027,6)
	for s in BOTH:
		var yard:=left if s<0. else right
		var clew:=cloth_point(0. if s<0. else 1.,1.)
		var a:=sheer(.706,1.,s)
		var b:=sheer(.841,1.,s)
		cord(clew,a,.105,.023,4)
		cord(yard,b,.137,.024,5)
		cord(heel,a,.098,.024,4)
		cord(heel,b,.09,.025,4)
		for i in (8 if detail else 5):
			var t:=.23+i*(.081 if detail else .137)
			rod(arc(heel,a,.098,t),arc(heel,b,.09,t),.016,ROPE,LINE,3)
		if s<0.:
			rod(aft+X*.88-Y*.238,aft+X*.88-Y*.524,.027,ROPE,LINE)
			lamp(aft+X*.88-Y*.524,.94)
	# Back the detached sign with supports, and anchor a lantern to the bowsprit.
	lamp(sprit-Y*.03,.78)
	rod(sprit,sprit-Y*.06,.024,ROPE,LINE)
	frame=w
	for s in BOTH:
		var p:=Vector3(1.55+1.14*s,0.,4.315)
		rod(p,p+Y*1.29,.072,CEDAR,WOOD,6,.86,true)
		rod(p+Y*1.21,p+Y*1.28,.083,BRASS,METAL,6)
		rod(p+Y*.52,p+Y*.66,.077,ROPE,LINE,6)
		var y:float=.98+s*.226
		rod(Vector3(.125,y,4.461),Vector3(2.975,y,4.461),.026,BRASS)

func fender(c: Vector3,u: Vector3,v: Vector3,r: float) -> void:
	var n:=u.cross(v).normalized()
	var count:=32 if detail else 24
	for j in count:
		var a:=TAU*j/count
		var b:=TAU*(j+1)/count
		var p:=(u*cos(a)+v*sin(a))*r
		var q:=(u*cos(b)+v*sin(b))*r
		var color:=IVORY if j%(count/4)<count/12 else RED
		quad(c+p*.58,c+q*.58,c+q*.74+n*r*.15,c+p*.74+n*r*.15,color,CLOTH)
		quad(c+p*.74+n*r*.15,c+q*.74+n*r*.15,c+q*.93+n*r*.113,c+p*.93+n*r*.113,color,CLOTH)
		quad(c+p*.93+n*r*.113,c+q*.93+n*r*.113,c+q,c+p,color.darkened(.24),CLOTH)

func pile_lamp(base: Vector3,side: float) -> void:
	var h:=base+Y*2.28
	var reach:=X*side
	var e:=h+reach*.752
	rod(base+Y*.402,h+Y*.173,.109,CEDAR,WOOD,7,.815,true)
	rod(h-reach*.19,e,.079,OAK,WOOD,6,.83,true)
	rod(h-Y*.68,h+reach*.53,.056,TEAL,ENAMEL,5)
	for j in [1.01,1.08,1.15,2.156,2.382]:
		var a:Vector3=base+Y*j
		rod(a,a+Y*.055,.123,ROPE if j<1.6 else BRASS,METAL,6)
	rod(e,e-Y*.107,.033,IRON,METAL,4)
	lamp(e-Y*.106,.91)

func piles() -> void:
	# Lamps project outboard, leaving the pier and all ten deposits accessible.
	for side in BOTH:
		var x:=13.13 if side>0. else -12.93
		var d:=2.34 if side>0. else 2.10
		var z:=-3.515 if side>0. else -3.605
		var forward:=Vector3(x+side*d*.47,0,z+1.53*5.)
		var rear:=Vector3(x-side*d*.47,0,z)
		pile_lamp(forward,side)
		pile_lamp(rear,-side)
		for j in [0,3]:
			var foot:=Vector3(x+side*d*.47,.652,z+1.53*j)
			cord(foot,foot+Z*1.53,.174,.031,5)
			cord(foot+Z*1.53,foot+Z*3.06,.183,.031,5)
		fender(forward+Y*1.031+Z*.13,X,Y,.403)
		for s in BOTH:
			var start:Vector3=forward+Y*1.51+Z*.032
			rod(start,forward+X*.248*s+Y*1.295+Z*.137,.024,ROPE,LINE,3)
	# Maritime signal flags above the dry net at the fishing pier.
	for z in [8.25,10.17]:
		var a:=Vector3(13.19,2.068,z)
		var b:=Vector3(15.21,2.131,z)
		rod(a,a+Y*.571,.048,OAK,WOOD,5,.87,true)
		rod(b,b+Y*.571,.048,OAK,WOOD,5,.87,true)
		pennants(a+Y*.567,b+Y*.567,.089,4)

func lightstation() -> void:
	frame.origin=Vector3(-17.75,0,-.85)
	# Bronze gallery rail, gallery struts, Fresnel bands, original beam free.
	for i in 16:
		var a:=TAU*i/16.
		var b:=TAU*(i+1)/16.
		var u:=X*cos(a)+Z*sin(a)
		var v:=X*cos(b)+Z*sin(b)
		var p:=u*1.306
		var q:=v*1.306
		for h in [5.82,6.118]:
			rod(p+Y*h,q+Y*h,.038,BRASS,METAL,4)
		rod(p+Y*5.536,p+Y*6.129,.034,TEAL,ENAMEL,4)
		if i%2==0:
			rod(u*.952+Y*4.678,p+Y*5.237,.059,OLD,METAL,4)
		for h in [6.06,6.58]:
			rod(u*.9+Y*h,v*.9+Y*h,.037,BRASS,METAL,4)
		quad(u*1.21+Y*6.819,v*1.21+Y*6.819,v*1.213+Y*6.908,u*1.213+Y*6.908,BRASS)
		rod(u*1.176+Y*6.886,u*.143+Y*7.655,.028,OLD,METAL,3)
	# Tall narrow windows facing the approach along the pier.
	for i in 3:
		var h:=1.52+1.014*i
		var r:=1.386-.119*i
		var normal:=(X*.927+Z*.375).normalized()
		var dx:=Vector3(-normal.z,0,normal.x)
		var c:=normal*r+Y*h
		var a:=c-dx*.197-Y*.346
		var b:=c+dx*.197-Y*.346
		quad(a,b,b+Y*.69,a+Y*.69,IRON,ENAMEL)
		for p in [a,b]:
			quad(p,p-normal*.19,p-normal*.19+Y*.69,p+Y*.69,OLD)
		quad(a+dx*.057+Y*.058+normal*.01,b-dx*.057+Y*.058+normal*.01,b-dx*.057+Y*.631+normal*.01,a+dx*.057+Y*.631+normal*.01,LIGHT,LAMP)
		rod(c-dx*.18+normal*.026,c+dx*.18+normal*.026,.022,OLD)
		rod(a+normal*.023,b+normal*.023,.052,BRASS)
		rod(a+normal*.023+Y*.681,b+normal*.023+Y*.681,.052,BRASS)
	# Two feet on the quay sign, clear of the pearl deposit to the south.
	for s in BOTH:
		var foot:=Vector3(.47+2.01+1.31*s,.0,2.822)
		rod(foot,foot+Y*1.35,.067,CEDAR,WOOD,6,.86,true)
		rod(foot+Y*.644,foot+Y*.729,.083,BRASS,METAL,6)

func bay(c: Vector3,dir: float,lit: bool) -> void:
	var out:Vector3=X*dir
	var p:=c-Z*.296-Y*.417
	var q:=c+Z*.296-Y*.417
	quad(p,q,q+Y*.834,p+Y*.834,TAR,WOOD)
	var a:=p+Z*.063+Y*.067+out*.008
	var b:=q-Z*.063+Y*.067+out*.008
	quad(a,b,b+Y*.697,a+Y*.697,LIGHT if lit else TEAL,LAMP if lit else ENAMEL)
	for s in BOTH:
		var dx:Vector3=Z*s
		var edge:=c+dx*.32-Y*.407
		var tip:=edge+dx*.194+out*.093
		quad(edge,tip,tip+Y*.813,edge+Y*.813,TEAL,WOOD)
		for j in 6:
			var u:=edge+Y*(.022+j*.132)+out*.014
			var v:=tip+Y*(.022+j*.132)+out*.014
			quad(u,v,v+Y*.108,u+Y*.108,JADE if j%2==0 else TEAL,ENAMEL)
	rod(c-Y*.374+out*.019,c+Y*.374+out*.019,.026,OLD)
	rod(c-Z*.276+out*.019,c+Z*.276+out*.019,.026,OLD)
	rod(p-Z*.057+out*.018,q+Z*.057+out*.018,.073,OAK,WOOD,4,1.,true)
	rod(p+Y*.823+out*.018,q+Y*.823+out*.018,.043,OAK,WOOD,4)

func gable(y: float,w: float,peak: float,z: float) -> void:
	# Close the see-through gap over the lintel where two roof planes meet.
	var a:=Vector3(-w*.5,y,z)
	var b:=Vector3(w*.5,y,z)
	var c:=Vector3(0,peak,z)
	tri(a,b,c,TEAL,WOOD)
	rod(a,b,.055,CEDAR,WOOD,4)
	for p in [a,b]:
		rod(p,c,.053,OLD)
		rod(p.lerp(c,.52),a.lerp(b,.50),.039,JADE,ENAMEL)
	rod(c,a.lerp(b,.50),.047,CEDAR,WOOD)

func frontage() -> void:
	frame.origin=Vector3(-7.65,0,1.1)
	gable(2.24,3.96,3.293,1.302)
	gable(2.24,3.96,3.293,-1.327)
	for j in 2:
		bay(Vector3(1.909,1.336,-.682+1.264*j),1.,j==1)
	rod(Vector3(1.913,2.222,-1.448),Vector3(1.913,2.222,1.366),.082,CEDAR,WOOD)
	frame=Transform3D(Basis(Y,.18),Vector3(7.87,0,-4.43))
	frame.origin=frame*Vector3(.64,0,-1.15)
	gable(3.393,3.29,4.264,1.289)
	gable(3.393,3.29,4.264,-1.277)
	for j in 2:
		bay(Vector3(-1.767,1.052+j*1.371,.136),-1.,j==0)
	for s in BOTH:
		rod(Vector3(-1.766,.316,s*1.11),Vector3(-1.766,3.424,s*1.11),.084,CEDAR,WOOD,5)
	for h in [1.73,3.34]:
		rod(Vector3(-1.784,h,-1.231),Vector3(-1.784,h,1.279),.078,OAK,WOOD)
	frame.origin=frame*Vector3(3.28,0,-.81)
	gable(2.712,2.825,3.528,1.198)
