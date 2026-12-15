extends RefCounted

## Eastern icefall. One continuous ice surface around the Heart chamber,
## a glacial spillway and the crooked north reliquary. This package is loaded
## only with Archive ID 5. All authored coordinates are in the terrain frame.
const DATA := "res://scripts/frozen_glacier.bin"
const ROOT := "GreatGlacier"
const HEART := Vector3(18.14, 3.80, -7.04)
const SAMPLES := [Vector3(18.45, .085, -3.85), Vector3(18.35, .085, -11.2)]
const SOUTH := Vector2(13., .7)
const WEST := Vector2(11., -7.)
const NORTH := Vector2(16.5, -15.8)
const CROSSING := Vector2(15.5, -9.6)
const NAMES := ["HollowIcefall", "PressureFloor", "HeartOfTheGlacier", "ViewingGallery", "AncientCompass", "GlacialCurtain", "BlueNeedles", "GlacierRind", "ColdBleed"]
const MASK_SIZE := Vector2i(135, 195)
const MASK_MIN := Vector2(9.75,-17.25)

static func build(_a, root:Node3D, q:int, height:Callable) -> void:
	if not is_instance_valid(root) or root.has_node(ROOT): return
	var t := Time.get_ticks_usec()
	var file := FileAccess.open(DATA, FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "FGA1":
		push_error("Missing or incompatible frozen_glacier.bin")
		return
	var length := file.get_32()
	if length < 1 or length > 12582912:
		push_error("Invalid glacier mesh header")
		return
	file.seek(8 + MASK_SIZE.x * MASK_SIZE.y)
	var buffer := file.get_buffer(file.get_length() - file.get_position()).decompress(length, FileAccess.COMPRESSION_DEFLATE)
	file.close()
	if buffer.size() != length: return
	var gl := Node3D.new()
	gl.name = ROOT
	root.add_child(gl)
	# The surrounding terrain and both sampling pads share the same datum.
	if height.is_valid():
		var bed = height.call(SOUTH.x,SOUTH.y)
		if bed is float or bed is int: gl.position.y = float(bed)
		elif bed is Vector3: gl.position.y = bed.y
	var cursor := StreamPeerBuffer.new()
	cursor.data_array = buffer
	var pattern:PackedByteArray = cursor.get_var(false)
	var grain := Image.create_from_data(192,192,false,Image.FORMAT_RGBA8,pattern)
	grain.generate_mipmaps()
	var tex := ImageTexture.create_from_image(grain)
	var tri_count := 0
	var mat_cache := {}
	var groups := cursor.get_u32()
	for i in groups:
		var id := cursor.get_u32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for j in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			arrays[j] = cursor.get_var(false)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var part := MeshInstance3D.new()
		part.name = NAMES[id]
		mesh.resource_name = part.name
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := 0 if id < 7 else (1 if id == 7 else 2)
		if not mat_cache.has(m):
			var sh := Shader.new()
			sh.code = [ICE, GLAZE, VENTS][m]
			var mat := ShaderMaterial.new()
			mat.shader = sh
			if m < 2: mat.set_shader_parameter(&"grain",tex)
			mat.resource_name = ["Flow ice and enamel", "Blue ice rind", "Cold bleed"][m]
			mat_cache[m] = mat
		part.material_override = mat_cache[m]
		tri_count += int(arrays[Mesh.ARRAY_INDEX].size() / 3)
		gl.add_child(part)
	var walls := StaticBody3D.new()
	walls.name = "GlacierCollision"
	gl.add_child(walls)
	var surfaces:PackedVector3Array = cursor.get_var(false)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(surfaces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	walls.add_child(collider)
	gl.set_meta(&"glacier_triangles",tri_count)
	gl.set_meta(&"glacier_collision_faces",int(surfaces.size()/3))
	quality(_a,root,q)
	gl.set_meta(&"glacier_build_us",Time.get_ticks_usec()-t)

static func quality(_a,root:Node3D,q:int) -> void:
	var gl := root.get_node_or_null(ROOT)
	if not gl: return
	for part in gl.get_children():
		if not part is MeshInstance3D: continue
		var mat := part.material_override as ShaderMaterial
		if part.name == &"HollowIcefall":
			mat.set_shader_parameter(&"fine",q > 0)
		if part.name == &"ColdBleed":
			part.visible = q > 0
			part.visibility_range_end = 17. if q > 1 else 12.
		if part.name == &"BlueNeedles": part.visibility_range_end = [13.,21.,32.][clampi(q,0,2)]
		if part.name in [&"AncientCompass", &"GlacialCurtain"]:
			part.visibility_range_end = [15.,22.,32.][clampi(q,0,2)]
		if part.name == &"ViewingGallery": part.visibility_range_end = 24. if q == 0 else 37.
		if part.visibility_range_end > 0.: part.visibility_range_end_margin = 1.0

## Called by the thermal controller on a state change, not once per frame.
## Both the cold return union and upper windings share the same material.
static func set_balanced(root:Node3D, active:bool) -> void:
	if not is_instance_valid(root): return
	var reactor := root.get_node_or_null(ROOT + "/HeartOfTheGlacier") as MeshInstance3D
	if not reactor: return
	var mat := reactor.material_override as ShaderMaterial
	if mat: mat.set_shader_parameter(&"balanced",1. if active else 0.)

## Save migration checks one indexed, pre-dilated occupancy cell, not a
## bounding box. Keep legitimate in-cave saves including the north exit.
static func safe_spawn(pos:Vector2) -> bool:
	var cell := Vector2i(((pos - MASK_MIN) * 10.).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= MASK_SIZE.x or cell.y >= MASK_SIZE.y: return true
	var file := FileAccess.open(DATA, FileAccess.READ)
	if not file: return false
	file.seek(8 + cell.y * MASK_SIZE.x + cell.x)
	return file.get_8() == 0

# One draw per sculpted system. Vertex paint stores exposure, snow depth
# and contact shading. Diagonal low-frequency strata cross the fine breaks
# instead of being projected on the same axis as the stress pattern.
const ICE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool fine = true;
uniform float balanced = 0.0;
varying vec3 site;
varying vec3 rock;
varying vec3 lamp;
void vertex() {
	site=VERTEX;
	rock=NORMAL;
	vec3 u=site-vec3(18.14,3.8,-7.04);
	vec3 v=site-vec3(19.2,1.3,-13.5);
	vec3 w=site-vec3(13.13,1.05,-5.22);
	lamp=vec3(.039,.24,.247)*max(.23,dot(-normalize(u+vec3(.0003)),rock))/(1.+.27*dot(u,u));
	lamp+=vec3(.051,.102,.28)/(1.+.79*dot(v,v));
	lamp+=vec3(.19,.084,.013)/(1.+1.72*dot(w,w));
}
void fragment() {
	vec3 p=site;
	vec3 c=COLOR.rgb;
	float rough=.54;
	float metal=0.;
	float e=UV.y;
	float shine=1.0-max(0.,dot(NORMAL,VIEW));
	vec3 scatter=lamp;
	float kind=UV.x;
	if(kind<1.5){
		vec3 weights=rock*rock;
		weights*=weights;
		weights/=max(.001,weights.x+weights.y+weights.z);
		vec4 g=texture(grain,p.zy*vec2(.227,.29))*weights.x
			 +texture(grain,p.xz*vec2(.27,.295))*weights.y
			 +texture(grain,p.xy*vec2(.216,.32))*weights.z;
		float grainy=g.r-.48;
		float lines=g.g*clamp(.65+2.42*grainy,.12,.98);
		float ripple=g.b-.5;
		if (fine) {
			vec4 flecks=texture(grain,(p.xz+vec2(.35,.91)*p.y)*vec2(1.47,1.13));
			grainy+=.37*(flecks.r-.48)+.17*(flecks.a-.5);
			ripple+=.26*(flecks.b-.5);
		}
		float cut=p.y-.116*p.x-.096*p.z+.32*sin(p.x*.91+p.z*.73)+.14*grainy+.036*ripple;
		float aa=clamp(fwidth(cut),.001,.4);
		float layer=abs(fract(cut*1.16+.141*sin(cut*2.7+.17*p.z))-.5);
		float mark=(1.-smoothstep(.004,.023+aa,layer))*(1.-smoothstep(.046,.22,aa));
		float snow=kind<.5 ? clamp(COLOR.a+.31*grainy,0.,1.) : 0.;
		float veins=lines*(1.-snow*.8);
		float wash=.074*sin(cut*9.+grainy*4.)+.049*sin(cut*31.+p.z*1.7);
		float detail=clamp(grainy*.87+ripple*.31+wash+.11*mark,-.46,.60);
		c*=1.+detail*(1.-.81*snow);
		c*=1.-veins*.53;
		c+=vec3(.18,.44,.49)*veins+.04*mark;
		if (kind>.5) {
			c*=.89+.31*g.a;
			scatter+=vec3(.015,.095,.135)*(g.a*.33+lines*1.33);
		}
		rough=mix(.373+.22*grainy,.82,snow);
		scatter+=vec3(.026,.093,.149)*shine*shine*(1.-snow);
	} else if (kind<2.5) {
		rough=.385;
		metal=.44;
		scatter+=c*.042;
	} else if (kind<3.5) {
		vec3 d=p-vec3(18.14,3.8,-7.04);
		float pulse=sin(TIME*1.39+d.y*2.35);
		float wave=sin(atan(d.z,d.x)*4.-TIME*1.54+d.y*1.3);
		e*=mix(.88+.10*pulse+.19*wave,1.08+.08*wave,balanced);
		float inside=1.-smoothstep(.72,2.,length(d.xz));
		c=mix(c,mix(c*vec3(.85,1.06,1.05),vec3(.45,.99,.87),inside*.69),balanced);
		rough=.24;
	} else {
		rough=.18;
		vec3 d=p-vec3(18.14,3.8,-7.04);
		float glint=pow(max(0.,shine),2.);
		float stroke=pow(.5+.5*sin(p.y*8.+p.z*2.3+p.x*4.+.39*sin(TIME*.55)),6.);
		scatter+=vec3(.09,.24,.26)*(glint+.36*stroke);
		c*=.83+.18*stroke;
	}
	vec3 radiance=scatter+c*e;
	if (!OUTPUT_IS_SRGB) {c=pow(max(c,vec3(0.)),vec3(2.2));radiance=pow(max(radiance,vec3(0.)),vec3(2.2));}
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.12,.95);
	SPECULAR=.37;
	EMISSION=radiance;
}
"""
const GLAZE := """
shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 site;
void vertex(){site=VERTEX;}
void fragment(){
	vec4 g=texture(grain,(site.zy+vec2(.74,-.08)*site.x)*vec2(.45,.31));
	float rim=1.-max(0.,dot(VIEW,NORMAL));
	float line=g.g*.45;
	float fresnel=rim*rim;
	ROUGHNESS=.21;
	SPECULAR=.45;
	ALBEDO=COLOR.rgb;
	EMISSION=vec3(.05,.24,.34)*(.58+fresnel+line);
	ALPHA=clamp(.085+.41*fresnel+.13*g.r+line,.07,.86);
}
"""
const VENTS := """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never;
varying float mist;
void vertex(){
	float t=fract(TIME*.31+UV.x);
	VERTEX+=vec3(.063*sin(t*4.4+UV.x*17.),.36,.1*cos(UV.x*31.))*t;
	mist=sin(t*3.14159265);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ALPHA=.09*mist*UV.y*abs(dot(VIEW,NORMAL));
}
"""
