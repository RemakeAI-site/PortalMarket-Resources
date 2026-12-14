extends RefCounted

# Янтарный Сад. Decorative meshes only. Reserve the middle aisle, the gate
# at z=-9.6, both banks of the irrigation run and all harvest/quest sockets.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BARK := Color("59341f08")
const BURL := Color("9b552c0a")
const WOOD := Color("74412909")
const MOSS := Color("6278310a")
const SLATE := Color("39464309")
const ROCK := Color("68706206")
const TEAL := Color("15685e17")
const JADE := Color("143c3610")
const AGED := Color("81482511")
const BRASS := Color("cd873e20")
const GOLD := Color("fdb84c48")
const FLOW := Color("ff9317dc")
const WAX := Color("ffc44dae")
const PALE := Color("ffe6a4b8")
const LEAF := [Color("17604c09"), Color("52843115"), Color("97ac391e"), Color("c4882613")]
const TONE := "res://portal_surfaces/textures/field_finish/stone_tone.png"
const SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D mineral : filter_linear_mipmap,repeat_enable;
uniform int surface_kind;
varying vec3 wp;
varying vec3 wn;

float hash2(vec2 xy) {
    vec3 q=fract(xy.xyx*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 xy) {
    vec2 k=floor(xy), f=fract(xy);
    f=f*f*(3.-2.*f);
    return mix(mix(hash2(k),hash2(k+vec2(1.,0.)),f.x),
           mix(hash2(k+vec2(0.,1.)),hash2(k+vec2(1.)),f.x),f.y);
}
void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
    vec3 n=normalize(wn);
    vec3 ink=vec3(0.), glow=vec3(0.);
    if (surface_kind==1) {
        vec2 p=wp.xz;
        float scatter=noise2(p*3.2);
        float loam=noise2(p*.83);
        float fines=clamp((texture(mineral,p*.92).r-.875)*5.2+.49,0.,1.);
        float scruff=.57*(loam-.5)+.28*(scatter-.5)+.17*(fines-.5);
        // Open patches are broad enough to read at ground level. The hollow
        // below the living arch and the channel banks stay cool and damp.
        float spine=abs(p.x-.33*sin(p.y*.49))+scruff;
        float aisle=1.-smoothstep(.88,1.77,spine);
        float fork=1.-smoothstep(.48,1.11,abs(p.y-5.24-.46*sin(abs(p.x)*.37-1.4))+scruff);
        float track=max(aisle,fork*.89);
        float grotto=length(vec2(abs(p.x)*.25,(p.y+1.67)*.31));
        float crown=noise2(p*vec2(.31,.24)+2.17);
        float sun=smoothstep(.35,.68,crown*.72+.2*loam+.08*scatter)*smoothstep(.4,1.4,grotto);
        float contact=1.-smoothstep(.16,2.1,distance(vec2(abs(p.x),p.y),vec2(3.21,-1.7)));
        float bank=(1.-smoothstep(.46,1.35,abs(abs(p.x)-5.17)))*(1.-smoothstep(8.9,10.1,abs(p.y+10.2)));
        float verge=smoothstep(.62,1.82,spine)*(1.-smoothstep(1.8,2.57,spine))*(1.-fork);
        vec3 green=mix(vec3(.045,.127,.117),vec3(.34,.476,.163),loam*.76+.24*scatter);
        vec3 clay=mix(vec3(.249,.149,.104),vec3(.658,.453,.245),.26+.54*loam+.2*scatter);
        ink=mix(green,clay,track)*(.78+.36*fines+.13*scatter);
        ink*=.80+.20*sun-.43*contact-.18*verge-.32*bank;
        ink=mix(ink,vec3(.066,.187,.142),bank*.34);
        float grit=smoothstep(.76,.97,fines*.50+scatter*.50);
        ink=mix(ink,vec3(.78,.48,.19),grit*(.11+.45*verge));
        glow=ink*(.12+.31*sun)+vec3(.038,.023,.003)*sun;
    } else if (surface_kind==2) {
        // Cold fractured strata. Resin appears in local faults rather than
        // drawing continuous luminous contour lines around the entire map.
        vec2 p=vec2(wp.x+.77*wp.z,wp.y+.27*wp.z);
        float pebble=clamp((texture(mineral,p*.48).r-.875)*5.8+.48,0.,1.);
        float slabs=noise2(p*vec2(.62,.85));
        float split=noise2(p*vec2(1.2,.43)+8.);
        float fault=noise2(p*.29+3.1);
        float stratum=p.y+.25*p.x+.94*slabs+.74*fault+.23*split;
        float bed=abs(fract(stratum*.51)-.5);
        float line=clamp(fwidth(stratum)*.5,.008,.075);
        float bloom=smoothstep(.54,.84,.59*fault+.37*split+.13*pebble);
        float seam=1.-smoothstep(.004+.05*bloom,.017+.05*bloom+line,bed);
        float vein=seam*bloom;
        float rind=.84+.16*step(.19,bed)+.09*step(.43,bed);
        float lichen=smoothstep(.42,.93,.35*slabs+.31*split+.2*pebble+.50*max(n.y,0.));
        ink=mix(vec3(.072,.103,.119),vec3(.446,.340,.228),.48*slabs+.32*pebble+.20*split);
        ink=mix(ink,vec3(.194,.327,.134),lichen*.87)*rind*(.68+.54*pebble);
        ink*=.68+.32*smoothstep(-.3,1.8,wp.y);
        ink=mix(ink,vec3(.96,.462,.066),vein);
        glow=ink*.135+vec3(.79,.328,.017)*bloom*(seam*.51+.20*(1.-smoothstep(.04,.16,bed)));
    } else {
        // COLOR.a stores reflected amber light; no alpha pipeline.
        float grit=texture(mineral,vec2(wp.x+.72*wp.z,wp.y+.53*wp.z)*1.17).r;
        ink=COLOR.rgb*(.25+.84*grit);
        // Long, darker furrows wrap ochre roots. Enamel, shale and glowing
        // resin use their own vertex treatment instead of wood grain.
        if (COLOR.r>COLOR.g*1.38 && COLOR.a<.056) {
            vec2 grain=vec2(wp.x+wp.z*.68,wp.y)*vec2(1.7,.22);
            grain.x+=.115*sin(wp.y*3.1+wp.x*.72);
            float scale=clamp((texture(mineral,grain).r-.875)*3.2+.49,0.,1.);
            ink*=mix(vec3(.48,.62,.56),vec3(1.,.92,.8),scale);
        }
        glow=ink*(.115+1.04*COLOR.a);
    }
    ALBEDO=ink;
    EMISSION=glow;
    ROUGHNESS=.85;
}
"""

var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var grade := 0
var holder:Node3D
var paint:ShaderMaterial

static func build(root:Node3D, app, quality:int) -> void:
	if not is_instance_valid(root) or root.has_node("HoneyRavine"): return
	var level:Node3D = app.level if app!=null and is_instance_valid(app.level) else root
	var atlas := level.find_child("AmberGardenAtlas",true,false) as Node3D
	if not atlas: return
	var garden = new()
	garden.grade=clampi(quality,0,2)
	garden.rng.seed=907192
	garden.holder=Node3D.new()
	garden.holder.name="HoneyRavine"
	root.add_child(garden.holder)
	garden._trim_brush(atlas)
	garden._finish(level,atlas)
	garden._wayfinding(atlas)
	garden._landscape()

func _finish(level:Node3D, atlas:Node3D) -> void:
	var sh:=Shader.new()
	sh.code=SHADER
	var tone:=load(TONE)
	var skins:Array[ShaderMaterial]=[]
	for i in 3:
		var skin:=ShaderMaterial.new()
		skin.shader=sh
		skin.set_shader_parameter("surface_kind",i)
		skin.set_shader_parameter("mineral",tone)
		skins.append(skin)
	paint=skins[0]
	var ground:=atlas.get_node_or_null("AmberGround")
	if ground:
		for n in ground.get_children():
			if n is MeshInstance3D and n.mesh is PlaneMesh: n.material_override=skins[1]
	var ravine:=atlas.get_node_or_null("AmberRavineWalls")
	if ravine:
		for n in ravine.get_children():
			if n is MeshInstance3D and n.mesh is ArrayMesh: n.material_override=skins[2]
	for path in ["WorldPerimeter/TerrainFace","WorldPerimeter/Crest","GlobalWorldVisuals/HoneySlate"]:
		var mesh:=level.get_node_or_null(path) as MeshInstance3D
		if mesh: mesh.material_override=skins[2]

# These are local, generated MultiMeshes. Never edit the original cached
# CylinderMesh, the survey seed, or the interleaved quality-dependent counts.
func _trim_brush(atlas:Node3D) -> void:
	var reduced:Dictionary={}
	for zone in ["AmberOrchard","LivingAmberArch","AmberGlasshouse","AmberTerraces","ResinWaterfall","OrchardFountain","SeedArchive"]:
		var group:=atlas.get_node_or_null(zone)
		if not group: continue
		for n in group.get_children():
			if not n is MultiMeshInstance3D or not n.multimesh: continue
			var mm:MultiMesh=n.multimesh
			if mm.instance_count<25: continue
			var shaft:=mm.mesh as CylinderMesh
			if shaft and shaft.top_radius==shaft.bottom_radius:
				var skin:=n.material_override as ShaderMaterial
				if not skin: continue
				var tint:Variant=skin.get_shader_parameter("tone")
				if not tint is Color: continue
				var code:String=tint.to_html(false)
				if code not in ["303d34","332c26","493327","98623c"]: continue
				var fine:bool=code in ["303d34","98623c"]
				var sides:=5 if fine else (8 if grade>0 else 6)
				var key:=[shaft,sides]
				if not reduced.has(key):
					var low:=shaft.duplicate() as CylinderMesh
					low.rings=0
					low.radial_segments=mini(sides,shaft.radial_segments)
					reduced[key]=low
				mm.mesh=reduced[key]
				if fine: n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif mm.mesh is SphereMesh and zone!="LivingAmberArch":
				# Small fruit and individual petals sit within a much larger
				# plant silhouette. The trunk and large architectural casts stay.
				n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for key in ["WildFernUnderstory","WindborneCanopies"]:
		var plant:=atlas.find_child(key,true,false) as MultiMeshInstance3D
		if not plant or not plant.multimesh or not plant.has_meta("full_render_mesh"): continue
		var fern:bool=key=="WildFernUnderstory"
		var full:=_fern(false) if fern else _blade()
		plant.set_meta("full_render_mesh",full)
		if fern: plant.set_meta("quick_render_mesh",_fern(true))
		plant.multimesh.mesh=plant.get_meta("quick_render_mesh") if grade==0 else full

func _blade() -> ArrayMesh:
	# Two shoulders and a folded tip, retaining the existing animated UVs.
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv:=[Vector2(.5,0),Vector2(.02,.34),Vector2(.1,.73),Vector2(.5,1),Vector2(.9,.73),Vector2(.98,.34)]
	for i in [0,1,5,1,2,5,5,2,4,2,3,4]:
		var v:Vector2=uv[i]
		mesh.set_uv(v)
		mesh.add_vertex(Vector3(v.x-.5,v.y-.37,.163*sin(PI*v.y)))
	mesh.generate_normals()
	return mesh.commit()

func _fern(fast:bool) -> ArrayMesh:
	# Continuous bent rachis anchors each leaflet, even in the low setting.
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spokes:=4 if fast else 6
	var pairs:=4 if fast else 6
	for i in spokes:
		var rad:=TAU*i/spokes
		var out:=Vector3(cos(rad),0,sin(rad))
		var across:=Vector3(-out.z,0,out.x)
		var prev:=Vector3.ZERO
		for j in pairs:
			var u:float=(j+1.)/pairs
			var mid:=out*u+Y*(.33*sin(u*2.32)+u*.32)
			var w:=across*(.021-.012*u)
			for p in [prev-w,prev+w,mid+w,mid+w,mid-w,prev-w]:
				mesh.set_uv(Vector2(p.dot(out),0))
				mesh.add_vertex(p)
			for side in [-1.,1.]:
				var tip:Vector3=mid+across*side*(.29*sin(PI*u*.91)+.025)+out*.136+Y*.052
				var fold:=mid.lerp(tip,.5)+Y*.026
				for p in [mid,fold-out*.083,tip,tip,fold+out*.083,mid]:
					mesh.set_uv(Vector2(u,clampf(mid.distance_to(p)*3.1,0.,1.)))
					mesh.add_vertex(p)
			prev=mid
	mesh.generate_normals()
	return mesh.commit()

func _landscape() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_arch()
	_batch("Heartwood")
	_way()
	_batch("SunkenPath")
	_glasshouse()
	_batch("OrchidHouse")
	_steps()
	_batch("SunBeds")
	_cascade()
	_batch("ResinSource")
	_rims()
	_batch("RootedFaults")
	_return_bank()
	_batch("SouthBank")

func _batch(title:String) -> void:
	var mesh:=MeshInstance3D.new()
	mesh.name=title
	mesh.mesh=st.commit()
	mesh.material_override=paint
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mesh)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _tint(col:Color, k:float) -> Color:
	return Color(col.r*k,col.g*k,col.b*k,col.a)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	st.set_normal((c-a).cross(b-a).normalized())
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _stem(path:Array,width:Array,col:Color,sides:int=5) -> void:
	# Corner-cut only thick woody limbs. Inexpensive stems retain their
	# original joints; small canopy details remain within a single draw.
	if grade>0 and sides>=6 and path.size()>=4 and col in [BARK,WOOD,BURL]:
		var smooth:=[path[0]]
		var radii:=[width[0]]
		for j in range(1,path.size()-1):
			for neighbor in [j-1,j+1]:
				smooth.append(path[j].lerp(path[neighbor],.215))
				radii.append(lerpf(width[j],width[neighbor],.215))
		smooth.append(path[-1])
		radii.append(width[-1])
		path=smooth
		width=radii
	var last:=PackedVector3Array()
	var normal:=Z
	for i in path.size():
		var axis:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		if absf(axis.dot(normal))>.98: normal=X if absf(axis.x)<.95 else Y
		var right:=axis.cross(normal).normalized()
		normal=right.cross(axis).normalized()
		var ring:=PackedVector3Array()
		for j in sides:
			var a:=TAU*j/sides
			var r:float=width[i]*(1.+.118*cos(j*2.7+.35*i))
			ring.append(path[i]+(right*cos(a)+normal*sin(a))*r)
		if i>0:
			for j in sides:
				var k:=(j+1)%sides
				_quad(last[j],last[k],ring[k],ring[j],_tint(col,.91+.19*cos(j*2.72)))
		last=ring

func _bar(a:Vector3,b:Vector3,r:float,col:Color) -> void:
	_stem([a,b],[r,r],col,4)

func _gem(p:Vector3,r:float,h:float,col:Color) -> void:
	var last:=p+X*r
	for i in 5:
		var a:=TAU*(i+1)/5.
		var q:=p+Vector3(cos(a),0,sin(a))*r
		_tri(p+Y*h,last,q,_tint(col,.84+.19*sin(i)))
		_tri(q,last,p-Y*h*.58,col)
		last=q

func _blade_at(p:Vector3,dir:Vector3,w:float,col:Color) -> void:
	var along:=dir.normalized()
	var across:=along.cross(Y if absf(along.y)<.8 else Z).normalized()*w
	var mid:=p+dir*.43
	var spine:=mid+Y*.38*w
	_tri(p,mid-across,spine,_tint(col,.82))
	_tri(p,spine,mid+across,col)
	_tri(mid-across,p+dir,spine,_tint(col,1.04))
	_tri(spine,p+dir,mid+across,_tint(col,1.18))

func _tuft(p:Vector3,scale:float,phase:float) -> void:
	for i in (4 if grade==0 else 7):
		var angle:=phase+i*2.4
		var axis:=Vector3(cos(angle),.67+.55*cos(i+phase),sin(angle))
		_blade_at(p,axis*scale*(.78+.22*sin(i+phase)),.17*scale,LEAF[i%3])

func _bloom(p:Vector3,r:float,color:Color) -> void:
	for i in 6:
		var a:=TAU*i/6.
		var dir:=Vector3(cos(a),.30+.24*cos(a*3.),sin(a))
		_blade_at(p,dir*r,r*.33,color if i%2 else _tint(color,.87))
	_gem(p+.19*r*Y,r*.24,r*.31,WAX)

func _pendent(p:Vector3,length:float,phase:float,lit:bool) -> void:
	var path:=[p]
	var radii:=[.031]
	var n:=4 if grade==0 else 7
	for i in n:
		var u:float=(i+1.)/n
		var q:=p+Vector3(.112*sin(phase+u*5.7),-length*u,.100*cos(phase+u*4.))
		path.append(q)
		radii.append(.028-.019*u)
		var a:=phase+2.4*i
		_blade_at(q,Vector3(cos(a),-.76,sin(a))*(.36-.18*u),.10-.055*u,LEAF[i%3])
		if lit and i%2==0:
			var radius:=.093-.052*u
			_gem(q-Y*radius*1.76,radius,radius*1.88,FLOW if i%4==0 else WAX)
	_stem(path,radii,MOSS,3)

func _shale(p:Vector3,w:float,h:float,d:float,a:float,col:Color,cap:Color) -> void:
	var count:=4 if w<.28 else 6
	var foot:=PackedVector3Array()
	var brow:=PackedVector3Array()
	var top:=PackedVector3Array()
	var peak:=p+Vector3(w*.18,h,d*.13)
	for i in count:
		var t:=TAU*i/count+a
		var axis:=Vector3(cos(t)*w,0,sin(t)*d)*(.94+.09*sin(3.21*i+a))
		foot.append(p+axis)
		brow.append(p+axis*.86+Y*h*(.64+.13*cos(3.1*i+a))+X*.14*w)
		top.append(peak+axis*(.67+.09*sin(i))-.106*h*Y)
	for i in count:
		var j:=(i+1)%count
		_quad(foot[i],foot[j],brow[j],brow[i],_tint(col,.60+.35*sin(i+a)))
		_quad(brow[i],brow[j],top[j],top[i],_tint(col,1.+.22*cos(i*2.16)))
		_tri(peak,top[i],top[j],_tint(cap,.92+.16*sin(a+i)))

func _arch() -> void:
	# Splayed buttresses wrap the two original load-bearing stems. Leave
	# headroom above the plaque and keep the near left deposit clear.
	for side in [-1.,1.]:
		var oak:=Vector3(side*3.13,0,-1.69)
		var away:=X*float(side)
		for j in 4:
			var v:=away*(.29+j*.49)+Z*(1.74-j*.85)
			var start:=oak+Y*(1.52+.37*sin(j*.95+side))+Z*.11
			var tips:=[start,oak+Y*1.06+v*.19,oak+Y*.64+v*.34+Z*.13,oak+Y*.22+v*.58,oak+Y*.16+v*.82+Z*.14,oak+v*1.18-Y*.082]
			_stem(tips,[.18,.27,.25,.18,.115,.041],BARK if j%2 else WOOD,7)
			var spur:Vector3=tips[2]+Z*.15
			_stem([tips[1],spur,tips[3]+Z*.22,tips[4]+Z*.58-Y*.21],[.08,.087,.063,.016],BURL,4)
			if j%2==0: _tuft(tips[3],.47,j)
		var high:=oak+Y*2.75
		var shoulder:=high+away*.79+Y*1.17+Z*.25
		var tip:=shoulder+away*2.85+Y*.55-Z*.31
		_stem([oak+Y*1.33,high+Z*.19,shoulder,shoulder+away*1.1+Y*.60,tip],[.23,.29,.26,.18,.04],WOOD,8)
		# A cambium wound framed by bark ribs rather than a straight gold stripe.
		var seam:=[oak+away*.16+Z*.85+Y*.48,oak-away*.03+Z*.54+Y*1.16,oak-away*.17+Z*.34+Y*1.70,oak+away*.21+Z*.36+Y*2.39,high+away*.16+Z*.41,shoulder+Z*.24,shoulder+away*.95+Y*.49+Z*.11]
		_stem(seam,[.085,.137,.092,.075,.105,.06,.02],BURL,5)
		_stem([seam[1],seam[2]-away*.17,seam[3]-away*.14,seam[4],seam[5]-away*.26-Y*.15],[.046,.072,.062,.047,.015],BARK,5)
		_stem([seam[1],seam[2]-away*.06+Z*.102,seam[3]+Z*.079,seam[4]+Z*.076],[.011,.023,.013,.008],GOLD,3)
		_tuft(seam[3],.38,1.3*side)
		# Young aerial roots live beneath the existing canopy, not new trees.
		for i in 4:
			var end:=shoulder.lerp(tip,i*.23)+Y*(.37*sin(i*.88))
			var hook:=end+Z*(.64+.24*sin(i))+away*.36+Y*.12
			_stem([end,hook,hook+Z*.18-Y*.32],[.125,.076,.035],BARK)
			_tuft(hook,.56,i+.3*side)
			_pendent(hook+Z*.12,.97+.55*cos(i*2.1+side),i+side,i%3!=2)
		var hinge:=oak+Vector3(-.15*side,2.52,.26)
		_stem([hinge,hinge-away*.44+Y*.75,hinge-away*1.19+Y*1.42,hinge-away*1.80+Y*1.84],[.19,.15,.08,.04],BURL)
		_pendent(hinge-away*.42+Y*.8,.75,side,true)
		for j in 3:
			var q:=oak+Z*(.71+.28*j)+away*(.48+.38*j)
			_shale(q-Y*.13,.47,.51+.2*cos(j),.47,j,SLATE,MOSS)
			_bloom(q+Y*(.37+.2*cos(j)),.245,PALE)

func _way() -> void:
	for s in [-1.,1.]:
		# Tumbled shale underfoot. Only short fragments reach the worn aisle.
		for i in (20 if grade==0 else 34):
			var z:=rng.randf_range(-15.,10.)
			var x:float=.36*sin(z*.49)+s*rng.randf_range(.91,1.91)
			var p:=Vector3(x,-.027,z)
			var f:=rng.randf_range(.061,.227)
			_shale(p,f,.034+f*.23,f*.64,i,SLATE,ROCK if i%3 else MOSS)
		for i in 6:
			var point:=Vector3(s*(2.58+.93*i),-.04,6.31+.46*sin(i+.16*s))
			if i==0: continue
			_shale(point,.43,.20,.27,.5*i,SLATE,ROCK)
			_tuft(point+Y*.16,.41,.8*i)
			if i%2: _bloom(point+Y*.18,.215,WAX if s>0 else PALE)
		# Low timber sluices spanning the two existing canals.
		for z in [-2.76,-13.94]:
			var p:=Vector3(s*5.17,0,z)
			for k in [-1.,1.]:
				var foot:Vector3=p+X*(.5*k)
				_stem([foot-Y*.04,foot+Y*.36,foot+Y*.40],[.115,.11,.08],WOOD,6)
				_gem(foot+Y*.40,.12,.074,BRASS)
				_bar(foot+Y*.31-Z*.48,foot+Y*.31+Z*.48,.049,AGED)
			for j in 5:
				_bar(p+X*.57+Y*.174+Z*(j-2)*.179,p-X*.57+Y*.174+Z*(j-2)*.179,.118,WOOD if j%2 else BURL)

# Rotate only the decorative torus rims into the plane of the stained flower.
# Rehang the original terrace lettering and its two bars above the crop rows.
func _wayfinding(atlas:Node3D) -> void:
	var rose:=atlas.get_node_or_null("AmberGlasshouse/CrownRose")
	if rose:
		for n in rose.get_children():
			if n is MeshInstance3D and n.mesh is TorusMesh and absf(n.rotation.x)<.001:
				n.rotation.x=PI*.5
	var beds:=atlas.get_node_or_null("AmberTerraces") as Node3D
	if not beds: return
	var old:=Vector3(-.72,1.38,4.03)
	var shift:=Transform3D(Basis(Y,-.69),BED_SIGN-beds.position)*Transform3D(Basis.IDENTITY,-old)
	var plaque:Array=[]
	for n in beds.get_children():
		if n is Label3D and n.text=="СЕМЕННЫЕ ТЕРРАСЫ": plaque.append([n,-1,n.transform])
		elif n is MultiMeshInstance3D and n.multimesh.mesh is BoxMesh:
			for i in n.multimesh.instance_count:
				var t:Transform3D=n.multimesh.get_instance_transform(i)
				if t.origin.distance_to(old)<.23 and t.basis.x.length()>3.2: plaque.append([n,i,t])
	if plaque.size()!=3: return
	for elem in plaque:
		if elem[1]==-1: elem[0].transform=shift*elem[2]
		else: elem[0].multimesh.set_instance_transform(elem[1],shift*elem[2])

func _glasshouse() -> void:
	var p:=Vector3(-16.91,0,.68)
	var center:=p+Y*3.71
	# Sunburst fanlight grows out of the flower, with open panes for sky.
	var last:=p+X*3.62+Y*2.56
	for i in 24:
		var a:=PI*(i+1)/24.
		var q:=p+X*cos(a)*3.62+Y*(2.56+sin(a)*2.09)
		var prev:=center.lerp(last,.42)
		var next:=center.lerp(q,.42)
		_bar(last,q,.085,TEAL)
		_bar(last+Z*.078,q+Z*.078,.033,BRASS)
		if i<8 or i>15:
			_quad(last,q,q.lerp(center,.22),last.lerp(center,.22),TEAL if i%2 else JADE)
			_bar(next,q,.03,GOLD)
			_bar(prev,next,.026,AGED)
			if i%2:
				var axis:=(q-center).normalized()
				_blade_at(center+axis*.65+Z*.037,axis*(q.distance_to(center)*.49),.126,GOLD)
		last=q
	for s in [-1.,1.]:
		var side:=X*float(s)
		var post:=p+side*2.24
		_bar(post+Y*.42,post+Y*2.59,.094,TEAL)
		_bar(post+Y*.48+Z*.089,post+Y*2.62+Z*.089,.026,GOLD)
		_stem([post+Y*2.10,post+Y*2.48-side*.12,post+Y*2.68-side*.46,p+Y*2.69],[.097,.125,.083,.061],TEAL)
		_stem([post+Y*2.63,post+Y*3.48-side*.18,p+side*.65+Y*3.81],[.061,.05,.024],BRASS)
		for j in 3:
			var q:=p+side*(2.39+.38*j)
			_bar(q+Y*1.98,q+Y*(3.74-.21*j),.035,BRASS)
			_gem(q+Y*(2.33+.13*sin(j)),.136,.23,WAX)
		# Raised terracotta planters, independently suspended from roof ribs.
		for j in 4:
			var z:=.55-j*1.765
			var foot:=Vector3(-16.91+2.07*s,2.1+.19*sin(j),z)
			for k in [-1.,1.]:
				_bar(foot+X*.31*k,Vector3(foot.x,4.29,z),.015,BRASS)
			_stem([foot-Y*.26,foot-Y*.13,foot,foot+Y*.048],[.10,.28,.36,.33],AGED,8)
			_stem([foot,foot+Y*.056],[.365,.355],GOLD,8)
			_tuft(foot,.54,j*1.7)
			_bloom(foot+Y*.18,.26,PALE)
			if j%2==0: _pendent(foot+Z*.25,.65,j,false)
		# Dress the existing stone pilasters; no new uprights along the route.
		for j in 5:
			var base:=Vector3(-16.91+3.59*s,0,.55-j*1.765)
			for height in [.50,1.98,2.42]:
				var o:Vector3=base+Y*height
				_stem([o-Y*.07,o,o+Y*.09],[.39,.42,.39],TEAL,8)
				_stem([o,o+Y*.024],[.427,.427],BRASS,8)
			if j%2==0:
				_tuft(base+Y*2.62,.65,1.41*j+s)
				_pendent(base+Y*2.56+Z*.30+side*.22,1.15+.16*j,s+j,true)
		var lip:=p+side*3.64+Y*2.54
		_bar(lip,lip-Z*7.26,.092,JADE)
		_bar(lip+Y*.077,lip+Y*.077-Z*7.26,.034,GOLD)
		for i in 4:
			var v:=lip-Z*(.97+i*1.765)
			_stem([v+Z*.77,v-Y*.31+side*.12,v-Z*.77],[.033,.05,.033],BRASS)
			_gem(v-Y*.41+side*.12,.104,.18,WAX)
	# Support the other previously floating placards.
	for j in [Vector3(8.15,1.09,-1.68),Vector3(-11.76,1.07,-22.25)]:
		for s in [-1.,1.]:
			var q:Vector3=j+X*s*1.11-Z*.067
			_bar(Vector3(q.x,0,q.z),q+Y*.25,.068,WOOD)
			_gem(q+Y*.27,.084,.093,GOLD)

const BED_SIGN:=Vector3(15.56,2.91,.37)
func _steps() -> void:
	# Saffron espalier: irrigation risers at three intervals, bracketed
	# copper drip lines, deep green enamel and a sun-flower motif.
	var row:=Basis(Y,-.69).x
	for side in [-1.,1.]:
		var p:Vector3=BED_SIGN+row*1.54*side-Z*.09
		var foot:=Vector3(p.x,.13,p.z)
		_bar(foot,p+Y*.38,.073,JADE)
		_bar(foot+Y*.45+Z*.06,p+Y*.27+Z*.06,.023,BRASS)
		_gem(p+Y*.44,.119,.192,WAX)
	_bar(BED_SIGN-row*1.62+Y*.24,BED_SIGN+row*1.62+Y*.24,.039,BRASS)
	for i in 4:
		var p:=Vector3(15.+1.45*i,.35+.43*i,1.38)
		for j in 3:
			var base:=p-Z*(.10+j*2.83)-X*.51
			var head:=base+Y*(1.17+.27*i)
			_bar(base,head,.056,TEAL)
			_bar(head-X*.081,head+X*.55,.061,BRASS)
			_gem(head+Y*.046,.107,.118,WAX)
			_stem([head,head+X*.36-Y*.23,head+X*.46-Y*.31],[.045,.033,.026],AGED)
			if j!=2:
				_bar(head,head-Z*2.83,.051,TEAL)
				_stem([head,head+Vector3(.1,-.38,-1.41),head-Z*2.83],[.027,.023,.027],BRASS)
		for j in 8:
			var q:=p-Z*(.17+.697*j)-X*.18+Y*(.94+.18*sin(i+j))
			_bar(q-Y*.74,q,.024,MOSS)
			_bloom(q,.225+.086*sin(i+j),PALE if i%3==0 else WAX)
	# Leaf-shaped fabric baffles over the two top rows, open in the middle.
	for j in 2:
		var root:=Vector3(17.39,2.92,1.28-j*2.83)
		for k in 6:
			var a:=root-Z*k*.47
			var b:=a-Z*.45
			var edge:=X*1.45+Y*.70
			var belly:=X*.73+Y*.27
			var tint:=TEAL if (j+k)%3 else Color("60983718")
			_quad(a,b,b+belly,a+belly,tint)
			_quad(a+belly,b+belly,b+edge,a+edge,_tint(tint,.81))
			_bar(a+edge,b+edge,.041,GOLD)
			if k%2==0: _pendent(a,.6,.7*j+k,false)

func _cascade() -> void:
	var source:=Vector3(-13.49,0,-25.23)
	# Preserve the old animated sheet at z=-.754; flanking fissures expose
	# solidified layers and spill from the same shelf into the existing basin.
	for s in [-1.,1.]:
		var side:=X*float(s)
		for j in 3:
			var bed:=source+side*(1.9+.9*j)+Z*(.01+.31*j)-Y*.33
			var h:=4.94-.94*j+.39*cos(j+s)
			_shale(bed,.98,h,1.04,s+j*.31,SLATE,MOSS)
			_shale(bed+Z*.56,.91,h*.55,.84,j+1.,ROCK,MOSS)
			var spring:=bed+Y*h
			_tuft(spring,.85,j)
			_pendent(spring+Z*.36,1.39+.42*sin(j+s),j+s,true)
		var upper:=source+side*2.35+Y*4.77-Z*.32
		var heart:=source+Y*5.36-Z*.51
		_stem([source+side*3.93+Z*.81-Y*.13,source+side*3.7+Y*1.72+Z*1.24,source+side*2.97+Y*3.14+Z*.83,upper,heart,heart-side*.76+Z*.16-Y*.37],[.24,.39,.45,.52,.33,.13],BARK,8)
		_stem([source+side*3.42+Y*2.31+Z*1.3,source+side*2.38+Y*3.50+Z*1.18,upper+Z*.47,heart+Z*.35],[.13,.14,.19,.09],BURL)
		_tuft(upper+Y*.23,1.09,s)
		_pendent(upper+Z*.53,1.86,s,true)
		for j in 4:
			var a:=source+side*(.56+.21*j)+Z*(-.8+.071*j)
			var top:=a+Y*(4.68-.28*j)
			var foot:=a+Z*(.6+.12*sin(j))+Y*.032
			var flank:=[top+Z*.19,top-Y*.27+Z*.43,a+Y*3.39+Z*.34,a+Y*2.16+Z*.27,a+Y*1.53+Z*.51,foot+Y*.29,foot]
			_stem(flank,[.12,.14,.092,.084,.085,.141,.23],FLOW if j%2==0 else GOLD,5)
			if j%2==0: _stem([flank[0],flank[1]+Z*.121,flank[2]+Z*.082,flank[3]+Z*.091,flank[4]+Z*.056],[.029,.05,.024,.021,.014],PALE,3)
			_gem(top+Z*.45-Y*.36,.113,.44,WAX)
			_gem(foot+Y*.07,.23,.135,WAX)
		# A catch gutter pours into a bronze-banded receiving vessel.
		var jug:=source+side*1.42+Z*1.04
		_stem([jug,jug+Y*.12,jug+Y*.51,jug+Y*.67,jug+Y*.79],[.3,.42,.45,.33,.38],AGED,10)
		for k in [.15,.52,.746]:
			var point:=jug+Y*float(k)
			var r:=.47 if k<.6 else .408
			_stem([point,point+Y*.068],[r,r],BRASS,10)
		_gem(jug+Y*.788,.356,.049,FLOW)
		var tap:=jug+Y*1.3-Z*1.4
		_stem([tap,tap+Z*.74-Y*.21,jug+Y*.99,jug+Y*.89],[.135,.116,.13,.115],TEAL,6)
		_stem([jug+Y*.92,jug+Y*.752],[.072,.048],FLOW,5)
		for j in 6:
			var p:=source+side*1.83+Z*(2.32-j*.57)+Y*.30
			_bar(p-Z*.26,p+Z*.26,.059,AGED)
	_shale(source-Y*.11+Z*(-1.14),1.69,5.1,.19,.11,SLATE,MOSS)
	for j in 9:
		var x:float=(j-4)*.243
		var p:=source+Vector3(x,4.71+.075*sin(j),-.48)
		_gem(p,.19,.21+.17*cos(j*1.18),WAX if j%2 else FLOW)
		_tuft(p+Y*.44,.65,j)

func _bank(p:Vector3,tangent:Vector3,out:Vector3,h:float,phase:float) -> void:
	# Two levels of rock and an exposed spreading root, behind the existing
	# movement boundary. No new trees or collision bodies.
	var a:=p+out*.62-Y*.16
	var b:=p+out*1.16+Y*h
	_shale(a+out*.89,1.24,h+.24,1.18,phase,SLATE,MOSS)
	for i in 3:
		var rock:=a+tangent*(i-1)*.86+out*.04
		_shale(rock,.67,h*(.42+.18*cos(i+phase)),.65,phase+i,ROCK if i%2 else SLATE,MOSS)
	var crest:=b+tangent*.39
	var braids:=[crest+out*.42-Y*.23,crest,crest*.67+a*.33-out*.74,a+Y*h*.31-out*.52-tangent*.22,a+Y*.41-out*.40-tangent*.48,a-tangent*1.17]
	_stem(braids,[.15,.22,.21,.17,.13,.058],BARK,6)
	_stem([braids[1],braids[2]+tangent*.21,braids[3]+tangent*.39,braids[4]+tangent*.91,a+tangent*1.04],[.106,.102,.082,.062,.041],BURL)
	_stem([crest+out*.18,crest-out*.45,braids[2],braids[3]-tangent*.11],[.07,.064,.043,.012],MOSS,4)
	_tuft(braids[3],.47,phase+.1)
	_tuft(crest,.87,phase)
	_pendent(crest-out*.45,h*.55,phase,true)
	if grade:
		_tuft(braids[2],.54,phase+.1)
		_stem([crest,crest-tangent*.73-out*.19,b-out*.34-tangent*.55],[.082,.054,.03],MOSS,3)
		_pendent(b-out*.34-tangent*.55,h*.61,phase+1.,false)

func _rims() -> void:
	# Midpoints of the actual beveled contour, not an outer rectangle.
	var runs:=[
		[Vector2(14,11),Vector2(23,7)], [Vector2(23,7),Vector2(24,1)],
		[Vector2(24,1),Vector2(19,-4)], [Vector2(19,-4),Vector2(13,-7)],
		[Vector2(13,-7),Vector2(14,-11)], [Vector2(14,-11),Vector2(20,-15)],
		[Vector2(23,-22),Vector2(20,-29)], [Vector2(14,-31),Vector2(6,-29)],
		[Vector2(1,-25),Vector2(-6,-26)], [Vector2(-6,-26),Vector2(-14,-28)],
		[Vector2(-14,-28),Vector2(-22,-24)], [Vector2(-22,-24),Vector2(-24,-17)],
		[Vector2(-21,-11),Vector2(-15,-7)], [Vector2(-23,-2),Vector2(-24,5)],
		[Vector2(-24,5),Vector2(-19,10)]]
	for i in runs.size():
		var pair:Array=runs[i]
		var mid:Vector2=pair[0].lerp(pair[1],.5+.09*sin(i*2.72))
		var dir:Vector2=(pair[1]-pair[0]).normalized()
		var outward:=Vector3(-dir.y,0,dir.x)
		_bank(Vector3(mid.x,0,mid.y),Vector3(dir.x,0,dir.y),outward,3.54+1.58*sin(i*2.19),i*1.73)

func _return_bank() -> void:
	for s in [-1.,1.]:
		var side:=X*float(s)
		_bank(Vector3(s*3.33,0,13.),side,Z,3.62+.51*s,2.4*s)
		_bank(Vector3(s*6.28,0,12.7),side,Z,2.88,.5*s)
		# A small splash of amber behind the portal, never in front of it.
		var anchor:=Vector3(s*1.94,0,13.50)
		for j in 3:
			var p:=anchor+side*j*.54
			_shale(p-Y*.19,.67,.91+.27*cos(j+s),.48,s+j,SLATE,MOSS)
			_tuft(p+Y*(.64+.27*cos(j+s)),.60,j)
		var foot:=anchor+side*1.55
		var elbow:=anchor+side*.64+Y*2.57+Z*.12
		var toe:=anchor-side*.32
		var knuckle:=toe+Y*2.33+Z*.31
		_shale(foot+Z*.48-Y*.15,1.17,2.77,.84,.9+s,SLATE,MOSS)
		var cord:=[foot+Z*.18+Y*1.86,foot-side*.19+Y*2.34,elbow,knuckle,knuckle-Y*.39-Z*.26,toe+Y*1.23-Z*.13,toe+Y*.49+side*.28,toe-Y*.15+side*.11]
		_stem(cord,[.24,.31,.29,.235,.162,.13,.082,.035],BARK,7)
		_stem([cord[2],cord[3]+side*.19-Z*.17,cord[4]+side*.14-Z*.11,cord[5]-side*.11,cord[6]+side*.53],[.126,.094,.084,.049,.015],BURL)
		_stem([foot+Y*.18,foot+Y*1.31-Z*.23,elbow-Y*.39,elbow,knuckle+Y*.20,knuckle-Y*.34],[.13,.19,.159,.149,.081,.013],WOOD,6)
		_tuft(elbow,.72,s)
		_tuft(elbow-side*.67,.51,s+.37)
		_tuft(knuckle-Y*.44,.53,s)
		_pendent(elbow-Z*.21,1.17,s,true)
		_pendent(foot-side*.32+Y*2.34-Z*.17,1.45,s+.4,false)
		_bloom(knuckle+Y*.13,.26,WAX)
