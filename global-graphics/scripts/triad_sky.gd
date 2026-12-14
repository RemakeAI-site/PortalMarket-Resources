extends RefCounted

# Per-expedition fog, upper sky, horizon, cloud light and cloud shadow.
# The shared sun direction remains available as "orb" to the lighting layer.
const GRADES := {
	1: ["78aa97", .0115, .13, "176592", "f9ebbd", "fff0cc", "6e96a4", Vector3(-.69,.485,-1), .038, .82, .455],
	2: ["83709e", .0137, .12, "18183f", "be85ad", "c3adf7", "4f3d71", Vector3(.69,.505,-1), .064, .64, .49],
	3: ["856792", .0117, .08, "21153f", "ffac75", "ffc493", "644477", Vector3(-.42,.438,-1), .047, .82, .46],
	5: ["86a4ca", .0102, .07, "071631", "627da9", "8caad6", "3e5882", Vector3(.63,.56,1), .042, .42, .53],
	6: ["bf8069", .0114, .13, "41294d", "ffa756", "ffb36b", "914452", Vector3(.385,.39,-1), .064, .74, .44],
	7: ["7497ad", .0147, .15, "14284a", "e3adb1", "f4cabb", "3d5578", Vector3(.39,.46,-1), .054, .83, .465],
	8: ["63779a", .0145, .13],
	9: ["80916d", .0148, .13, "195065", "ffc269", "ffe29a", "577569", Vector3(-.64,.52,-1), .043, .83, .43],
	10: ["435763", .0026, .0],
	11: ["524c7b", .0076, .0]
}
const WEATHER := {5: "ArchiveSnowfall",8: "StormRain",9: "GoldenPollen"}
static var skies := {}
static var weather := {}
static var atmosphere: Shader
static var field: ImageTexture

# One repeatable, native-generated monochrome fBm field for all ten skies.
# 21,845 bytes with mips; no external resource, RNG perturbation or per-frame CPU.
static func _field() -> Texture2D:
	if field == null:
		var noise := FastNoiseLite.new()
		noise.seed = 68419
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 7.65 / 128.
		noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		noise.fractal_octaves = 4
		noise.fractal_gain = .52
		var data := noise.get_seamless_image(128,128,false,false,.35)
		data.generate_mipmaps()
		field = ImageTexture.create_from_image(data)
	return field

# No time-dependent sky uniforms: the radiance map can remain cached.
# Stellar grids are periodic in longitude and fade away at the poles.
const COMMON := """
shader_type sky;
uniform sampler2D field_map : repeat_enable, filter_linear_mipmap;
float field_at(vec2 p) { return texture(field_map,p).r; }
float detail_at(vec2 p) { return textureLod(field_map,p,0.).r; }
float rand2(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
vec2 sky_uv(vec3 d){
	return vec2(atan(d.x,-d.z+.000001)*.15915494,asin(clamp(d.y,-1.,1.))*.31830989)+.5;
}
float stars(vec2 uv,vec2 cells,float cutoff){
	vec2 p=uv*cells;
	vec2 i=floor(p);
	i.x=mod(i.x,cells.x);
	float r=rand2(i+2.7);
	vec2 at=.22+.56*vec2(rand2(i+22.1),rand2(i-18.2));
	vec2 f=fract(p)-at;
	return (1.-smoothstep(.0008,.022,dot(f,f)))*smoothstep(cutoff,.998,r);
}
"""

# Low layer follows a finite perspective projection. The offset sample
# models the illuminated lip of the same bank, not a second random cloud.
const UPPER := """
uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 lower : source_color;
uniform vec4 cloud_light : source_color;
uniform vec4 cloud_shadow : source_color;
uniform vec4 orb_color : source_color;
uniform vec3 orb;
uniform float orb_radius;
uniform float cloud_gain;
uniform float cloud_threshold;
uniform float stars_gain;
uniform float aurora_gain;
uniform float lunar;
uniform float seed;
uniform bool detail = true;
uniform vec4 cloud_profile;
uniform int biome = 1;
void sky(){
	vec3 d=EYEDIR;
	float alt=d.y;
	vec3 color=mix(horizon.rgb,zenith.rgb,smoothstep(-.072,.70,alt));
	color=mix(color,lower.rgb,smoothstep(.02,.51,-alt));
	float alignment=clamp(dot(d,orb),-1.,1.);
	float half_light=max(0.,alignment);
	float shoulder=half_light*half_light;
	shoulder*=shoulder;
	shoulder*=shoulder;
	float dist2=2.*(1.-alignment);
	float radius2=orb_radius*orb_radius;
	float disk=1.-smoothstep(radius2*.93,radius2*1.07,dist2);
	float halo=exp(-max(0.,dist2-radius2)*mix(49.,113.,lunar));
	color+=orb_color.rgb*(shoulder*mix(.18,.065,lunar)+halo*mix(.31,.14,lunar));
	if(stars_gain>.01){
		vec2 u=sky_uv(d);
		float star=stars(u,vec2(151.,78.),.70)*.41;
		if(detail){star+=stars(u+vec2(.127,.004),vec2(78.,44.),.80)*.59;}
		color+=vec3(.71,.81,1.)*star*stars_gain*smoothstep(.12,.44,alt)*(1.-smoothstep(.85,.98,alt));
	}
	vec3 east=normalize(cross(vec3(0.,1.,0.),orb));
	vec3 up=cross(orb,east);
	vec2 local=vec2(dot(d,east),dot(d,up));
	if(lunar>.5 && disk>.001){
		vec2 uv=local/orb_radius;
		float texture_moon=.72+.25*detail_at(uv*.35+seed);
		disk*=texture_moon*(.85+.15*dot(uv,vec2(-.61,.3)));
	}
	color=mix(color,orb_color.rgb*mix(1.40,1.08,lunar),disk);

	vec2 p=d.xz/(max(.0,alt)+.50);
	vec2 bank=p*cloud_profile.xy*.095+vec2(seed*.31,-seed*.47);
	float wind=field_at(p*.136+seed);
	bank+=vec2(.045,-.06)*(wind-.5);
	float broad=field_at(bank);
	float plume=field_at(bank*1.92+vec2(.31,-.27));
	float clouds=broad*.73+plume*.27;
	if(detail){clouds=mix(clouds,field_at(bank*5.7-.41),.13);}
	float edge=clamp(.45+2.7*(broad-field_at(bank+orb.xz*.011)),0.,1.);
	float patches=smoothstep(cloud_threshold,cloud_threshold+.17,clouds);
	float elevations=smoothstep(-.065,.105,alt)*(1.-smoothstep(cloud_profile.z,cloud_profile.w,alt));
	float coverage=patches*elevations*cloud_gain*(1.-.52*halo);
	float fringe=4.*patches*(1.-patches);
	vec3 cloud=mix(cloud_shadow.rgb,cloud_light.rgb,clamp(.16+edge*.43+shoulder*.28+fringe*.17,0.,1.));
	color=mix(color,cloud,coverage);
	color+=orb_color.rgb*fringe*elevations*(.044+.20*shoulder)*cloud_gain;
	float low=exp(-abs(alt-.10-.075*wind)*9.);
	color=mix(color,horizon.rgb,low*(.12+plume*.20));

	if(biome==1 || biome==9){
		// Irregular, convergent light shafts through breaks in the canopy.
		float x=local.x/(.25+max(0.,-local.y));
		float fan=field_at(vec2(.63*x,.75+alt*.085));
		float rays=smoothstep(.34,.72,fan)*(1.-smoothstep(-.09,.025,local.y));
		color+=orb_color.rgb*shoulder*(1.-coverage)*rays*(biome==9?.27:.16)*smoothstep(.01,.19,alt);
		if(biome==9){
			float honey=smoothstep(.30,.73,wind)*low;
			color+=vec3(.23,.118,.025)*honey+vec3(.105,.058,.014)*shoulder*(1.-coverage);
		}
	}
	if(biome==2 || biome==6){
		// Two silhouettes: tessellated amethyst needles or sunlit flat mesas.
		float a=atan(d.x,-d.z+.000001)*.15915494+.5;
		float peak=1.-abs(fract(a*27.)*2.-1.);
		float ridge=.115+.13*wind+.125*peak*plume+.048*broad;
		float near_ridge=.088+.105*plume+.07*peak;
		if(biome==6){
			ridge=.091+.135*smoothstep(.4,.51,wind)+.036*broad;
			near_ridge=.086+.08*smoothstep(.42,.54,plume)+.022*wind;
		}
		float far_s=(1.-smoothstep(ridge-.005,ridge+.007,alt))*smoothstep(-.12,.08,alt);
		float near_s=(1.-smoothstep(near_ridge-.004,near_ridge+.005,alt))*smoothstep(-.12,.04,alt);
		color=mix(color,cloud_shadow.rgb,far_s*.46+near_s*.28);
		if(biome==2 && alignment>.75){
			vec2 prism=abs(local);
			float facet=max(prism.y,dot(prism,vec2(.866025,.5)));
			float ring=exp(-abs(facet-.160)*66.);
			color+=vec3(.18,.12,.43)*ring*(1.-coverage)+vec3(.085,.04,.16)*shoulder;
		}
		if(biome==6){color+=vec3(.18,.076,.022)*low*(.25+.75*plume);}
	}
	if(biome==3 && alignment>.74){
		// Clockwork: engraved double eclipse, partly hidden by cirrus.
		float arc=exp(-abs(dist2-.082)*180.)+.49*exp(-abs(dist2-.106)*230.);
		float dial=sin(atan(local.y,local.x+.00001)*60.);
		float ticks=smoothstep(.82,.99,dial)*smoothstep(.084,.088,dist2)*(1.-smoothstep(.095,.10,dist2));
		color+=vec3(.40,.27,.11)*(arc+ticks*.42)*(1.-coverage)*(.45+.55*wind);
	}
	if(biome==7){
		float haze=exp(-abs(alt-.16-.06*plume)*19.);
		color=mix(color,vec3(.47,.59,.70),haze*(.22+.33*wind));
		color+=vec3(.18,.22,.33)*exp(-abs(dist2-.043)*94.)*(1.-coverage)*.56;
	}
	if(aurora_gain>.01){
		// Thin green ion curtain and broad violet return fold, above mist.
		float az=atan(d.x,-d.z+.000001);
		float spine=.326+.090*cos(az*2.+.9)+.064*sin(az*3.-.5)+.046*(plume-.5);
		float threads=field_at(vec2(d.x*3.6+d.z*1.2,d.z*1.8+alt*.19));
		float hemlight=exp(-abs(alt-spine)*47.);
		float curtain=exp(-abs(alt-spine-.065)*11.);
		float fork=exp(-abs(alt-spine-.205-.061*sin(az*4.))*18.);
		float silhouette=(.7+.3*cos(az+.72))*(.8+.2*cos(az*6.));
		vec3 ribbons=vec3(.075,.62,.40)*hemlight*.52+vec3(.085,.63,.54)*curtain*threads+vec3(.35,.15,.61)*fork*.51;
		color+=ribbons*silhouette*aurora_gain*(1.-coverage*.52);
	}
	COLOR=max(vec3(.002),color);
}
"""

# Facing the electrical station, an opening in the distant squall breaks
# into blue light. Rain curtains follow the underside of the overhang.
const STORM := """
void sky(){
	vec3 d=EYEDIR;
	float h=max(d.y,0.);
	vec2 p=d.xz*(.98/(.41+.97*h))+vec2(h*.73,h*.51);
	float shelf=field_at(p*.47);
	float mass=field_at(p+vec2(.17,shelf*.08));
	float fine=field_at(p*2.83-.72);
	float density=.46*shelf+.37*mass+.17*fine;
	float front=smoothstep(.36,.65,density+.11*h);
	float rim=smoothstep(-.8,.82, dot(d.xz,vec2(-.45,-.89)));
	float opening=exp(-abs(h-.15-.14*shelf)*6.)*rim;
	vec3 sky=mix(vec3(.39,.42,.55),vec3(.039,.069,.147),smoothstep(.0,.79,h));
	sky+=vec3(.18,.22,.33)*opening;
	vec3 top=mix(vec3(.096,.128,.247),vec3(.27,.29,.42),shelf*.62+fine*.38);
	float lip=4.*front*(1.-front);
	vec3 cloud=top+vec3(.22,.24,.34)*opening*lip;
	vec3 col=mix(sky,cloud,front*.94);
	float veil=exp(-abs(h-.115-.064*mass)*9.);
	float streaks=field_at(vec2(d.x*3.1+d.z*.89+h*.28,h*.28+d.z*.63));
	vec3 rain=mix(vec3(.185,.24,.36),vec3(.53,.58,.76),streaks*.61+rim*.27);
	col=mix(col,rain,veil*front*.94*smoothstep(-.05,.08,d.y));
	COLOR=mix(col,vec3(.19,.233,.31),smoothstep(.0,.38,-d.y));
}
"""

# Preserve the original planetary radius, axial tilt, illumination and
# depth ordering: the planet occludes the far side of the rings.
const ORBIT := """
void sky(){
	vec3 d=EYEDIR;
	vec2 uv=sky_uv(d);
	vec2 p=vec2(d.x+.61*d.z,d.y-.37*d.z);
	float gas_cloud=field_at(p*.81)*.71+field_at(p*2.8)*.29;
	float dust=exp(-abs(d.y+.27*d.x-.19+.14*(gas_cloud-.5))*8.);
	vec3 c=mix(vec3(.018,.021,.051),vec3(.21,.105,.23),dust*gas_cloud);
	float ion=exp(-abs(dot(d,normalize(vec3(.81,.48,-.17)))-.23)*8.);
	c+=vec3(.045,.15,.166)*ion*gas_cloud;
	float star=stars(uv,vec2(320.,164.),.885);
	float warmth=rand2(floor(uv*vec2(320.,164.))+5.7);
	c+=mix(vec3(.65,.82,1.),vec3(1.,.79,.61),warmth)*star*.67*(1.-smoothstep(.80,.99,abs(d.y)));
	vec3 center=normalize(vec3(-.20,.36,-1.0))*5.0;
	float radius=1.04;
	float b=dot(d,center);
	float impact2=dot(center,center)-b*b;
	float sphere_t=99.;
	vec3 lit=normalize(vec3(-.63,.67,.40));
	if(b>0.){
		float edge=max(0.,impact2-radius*radius);
		c+=vec3(.055,.20,.27)*exp(-edge*5.)*.74;
	}
	if(b>0. && impact2 < radius*radius){
		sphere_t=b-sqrt(radius*radius-impact2);
		vec3 norm=normalize(d*sphere_t-center);
		float latitude=norm.y+norm.x*.26;
		vec2 layer=vec2(atan(norm.x,norm.z)*.36,latitude*.97);
		float turbulence=detail_at(layer)*.73+detail_at(layer*3.74)*.27;
		float swirl=latitude*27.+2.10*turbulence+.38*sin(norm.x*6.1+norm.z*10.);
		float bands=.48+.20*sin(swirl)+.079*sin(swirl*2.12)+.19*turbulence;
		vec3 gas=mix(vec3(.045,.28,.31),vec3(.68,.84,.64),bands);
		float day=smoothstep(-.15,.82,dot(norm,lit));
		float rim=1.-clamp(-dot(norm,d),0.,1.);
		rim*=rim;
		rim*=rim;
		c=gas*(.22+.86*day)+vec3(.19,.54,.66)*rim*(.34+.57*day);
	}
	vec3 axis=normalize(vec3(.38,.87,-.11));
	float denom=dot(d,axis);
	float ring_t=dot(center,axis)/(abs(denom)<.00001?.00001:denom);
	if(ring_t>0. && ring_t<sphere_t){
		vec3 pos3=ring_t*d-center;
		float r=length(pos3);
		float width=smoothstep(1.24,1.31,r)*(1.-smoothstep(2.07,2.24,r));
		float filter_lanes=smoothstep(.08,.38,abs(denom));
		float lanes=.62+(.16*sin(r*51.)+.076*sin(r*101.))*filter_lanes;
		float split=smoothstep(.022,.069,abs(r-1.55))*smoothstep(.008,.04,abs(r-1.93));
		float shadow=length(pos3-lit*dot(pos3,lit));
		float shade=(dot(pos3,lit)<0. && shadow<radius)?.21:1.;
		vec3 ice=mix(vec3(.46,.69,.66),vec3(.93,.68,.39),smoothstep(1.47,2.08,r));
		c=mix(c,ice*shade,width*lanes*split*.94);
	}
	COLOR=c;
}
"""

# A split indigo nebula, fine and bright stellar populations, and a
# cratered moon. Static galactic dust avoids per-frame sky recapture.
const ASTRAL := """
void sky(){
	vec3 d=EYEDIR;
	vec2 uv=sky_uv(d);
	float u=uv.x*6.2831853;
	float v=(uv.y-.5)*3.14159265;
	vec3 col=mix(vec3(.10,.076,.168),vec3(.012,.017,.041),smoothstep(-.13,.97,v));
	vec2 p=vec2(d.x+.62*d.z,v+d.z*.34);
	float broad=field_at(p*.56);
	float cloud=broad*.63+field_at(p*2.34)*.37;
	float band=.20+.18*sin(u*2.+.57)+.065*(broad-.5);
	float silk=exp(-abs(v-band)*18.);
	float veil=exp(-abs(v-band-.058)*9.);
	float curtain=field_at(vec2(d.x*3.+d.z*1.2,v*.39+d.z*.63));
	float cleft=exp(-abs(d.y+d.x*.52-.53+.14*(cloud-.5))*10.);
	float decay=smoothstep(-.16,.16,d.y);
	col+=(vec3(.34,.074,.46)*veil*cloud*.64+vec3(.21,.48,.74)*silk*curtain*.51)*decay;
	col+=vec3(.23,.081,.29)*cleft*cloud;
	float fade=1.-smoothstep(.82,.99,abs(d.y));
	col+=vec3(.79,.88,1.)*stars(uv,vec2(386.,196.),.80)*.64*fade;
	col+=vec3(.99,.78,.51)*stars(uv+vec2(.17,.28),vec2(196.,98.),.88)*.99*fade;
	vec3 moon=normalize(vec3(-.41,.43,-1.));
	float cos_r=dot(d,moon);
	if(cos_r>.94){
		vec3 mx=normalize(cross(vec3(0.,1.,0.),moon));
		vec3 my=cross(moon,mx);
		vec2 local=vec2(dot(d,mx),dot(d,my))/.114;
		float r=length(local);
		col+=vec3(.29,.38,.66)*exp(-abs(r-1.)*6.)*.205;
		if(r<1.){
			vec3 norm=vec3(local,sqrt(max(0.,1.-r*r)));
			float day=max(0.,dot(norm,normalize(vec3(-.79,.58,.32))));
			float basalt=.72*detail_at(local*.43)+.28*detail_at(local*1.87);
			float craters=detail_at(local*.81+vec2(.42,.51));
			float impact=smoothstep(.77,.94,craters);
			float basins=smoothstep(.19,.82,basalt)*(.89+.17*craters);
			vec3 rock=mix(vec3(.265,.254,.36),vec3(.77,.70,.67),basins)-vec3(.10,.089,.088)*impact;
			float earthshine=.09+.26*smoothstep(.83,1.,r);
			col=mix(col,rock*day*1.08+vec3(.19,.28,.58)*earthshine,1.-smoothstep(.976,1.,r));
		}
	}
	COLOR=col;
}
"""

static func _make_sky(base: ShaderMaterial, id:int, quality:int) -> ShaderMaterial:
	var key:=id*2+int(quality>0)
	if skies.has(key): return skies[key]
	var grade:Array=GRADES[id]
	var mat:=ShaderMaterial.new()
	mat.resource_name="Atmosphere / %02d / %d"%[id,key%2]
	if grade.size()>3:
		if atmosphere==null:
			atmosphere=Shader.new()
			atmosphere.code=COMMON+UPPER
		mat.shader=atmosphere
		for attr in ["lower","orb_color","cloud_profile","stars_gain","aurora_gain","lunar","seed"]:
			mat.set_shader_parameter(attr,base.get_shader_parameter(attr))
		mat.set_shader_parameter("biome",id)
		mat.set_shader_parameter("detail",quality>0)
		var fields:=["zenith","horizon","cloud_light","cloud_shadow"]
		for i in 4: mat.set_shader_parameter(fields[i],Color(grade[i+3]))
		mat.set_shader_parameter("orb",(grade[7] as Vector3).normalized())
		mat.set_shader_parameter("orb_radius",grade[8])
		mat.set_shader_parameter("cloud_gain",grade[9])
		mat.set_shader_parameter("cloud_threshold",grade[10])
	else:
		var sh:=Shader.new()
		match id:
			8: sh.code=COMMON+STORM
			10: sh.code=COMMON+ORBIT
			11: sh.code=COMMON+ASTRAL
			_: return base
		mat.shader=sh
	mat.set_shader_parameter("field_map",_field())
	skies[key]=mat
	return mat

# Work in UV coordinates, not the already world-transformed VERTEX.
# The same frustum-independent particle box wraps in world space.
static func _air(node:MultiMeshInstance3D, id:int) -> void:
	if not node or node.has_meta("triad_air"): return
	var base:=node.material_override as ShaderMaterial
	if not base or not base.shader:return
	if not weather.has(id):
		var code:=base.shader.code
		if id==5:
			code=code.replace("float drift=TIME*.25+sin(TIME*.89+seed.z*17.)*.32;","""float gust=.23*sin(TIME*.63+seed.z*6.28)+.12*sin(TIME*1.41+seed.y*3.4);
 float drift=TIME*.19+gust+sin(TIME*.78+seed.z*17.)*.29;""")
			code=code.replace("center.y=mod(flow.y, 6.8);","center.y=mod(seed.y*6.8-TIME*speed,6.8);")
			code=code.replace("float ph=atan(uv.y,uv.x)+twist;","float ph=atan(uv.y,uv.x+.00001)+twist;")
			code=code.replace("mix(.043,.079,seed.z)*(1.0+flake*.88)","mix(.039,.075,seed.z)*(1.0+flake*.72)")
		elif id==8:
			code=code.replace("vec3 flow=seed*span+vec3(TIME*.73,-TIME*(3.21+seed.x*1.59),.34*TIME);","""float fall=3.68+seed.x*1.69;
 float phase=TIME*.85+seed.z*1.7;
 vec3 flow=seed*span+vec3(TIME*.81+.29*sin(phase),-TIME*fall,.34*TIME+.12*cos(phase));""")
			code=code.replace("VERTEX=center+(right*(VERTEX.x*.017-VERTEX.y*.063)+up*VERTEX.y*.255)*(0.66+seed.y*.53);","""vec3 velocity=vec3(.81+.2465*cos(phase),-fall,.34-.102*sin(phase));
 vec2 axis=vec2(dot(velocity,right),dot(velocity,up));
 float projection=length(axis);
 vec2 down=projection>.001 ? axis/projection : vec2(0.,-1.);
 vec2 pixel=UV-.5;
 float len=.025+.046*projection;
 vec2 plane=down*pixel.y*len+vec2(-down.y,down.x)*pixel.x*.021;
 VERTEX=center+(right*plane.x+up*plane.y)*(.74+seed.y*.48);""")
			code=code.replace("ALPHA=brush*life*.30;", "ALPHA=brush*life*.32;")
		else:
			code=code.replace("VERTEX=center+(side*VERTEX.x+up*VERTEX.y)*w;","vec2 sprite=UV-.5; VERTEX=center+(side*sprite.x-up*sprite.y)*w;")
			code=code.replace("TIME*.167+sin(TIME*.79+k.z*15.3)*.43","TIME*.129+sin(TIME*.79+k.z*15.3)*.43+.28*sin(TIME*.39+k.y*3.4)")
			code=code.replace("float disk=1.-smoothstep(.11,.37,d);","float disk=1.-smoothstep(.04,.40,d);")
		var sh:=Shader.new()
		sh.code=code
		var m:=ShaderMaterial.new()
		m.shader=sh
		m.resource_name="Atmospheric particles / %02d"%id
		m.render_priority=base.render_priority
		weather[id]=m
	node.material_override=weather[id]
	node.set_meta("triad_air",true)

static func install(app: Node,id: int) -> void:
	if not GRADES.has(id) or not is_instance_valid(app.level):return
	var env:Environment=app.env
	if not env or not env.sky:return
	var base:=env.sky.sky_material as ShaderMaterial
	if not base or not base.shader:return
	var grade:Array=GRADES[id]
	env.fog_light_color=Color(grade[0])
	env.fog_density=grade[1]
	env.fog_sky_affect=grade[2]
	var q:=int(app.g.settings.quality) if grade.size()>3 else 0
	env.sky.sky_material=_make_sky(base,id,q)
	if WEATHER.has(id):
		_air(app.level.find_child(WEATHER[id],true,false) as MultiMeshInstance3D,id)

