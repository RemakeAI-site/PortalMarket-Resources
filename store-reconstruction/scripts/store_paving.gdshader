shader_type spatial;

// All lengths in metres. Only existing meshes receive this material, with
// one uniform choice per draw. No extra light, transparent plane or screen read.
uniform int zone;
uniform float east;
uniform bool relief;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D timber : repeat_enable, filter_linear_mipmap;
varying vec2 world;
varying vec2 local;
varying vec2 extent;
varying float top;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	extent = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	local = VERTEX.xz*extent;
	top = NORMAL.y;
}

float seeded(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
float stripe(float d,float half_width,float aa) {
	return 1.-smoothstep(half_width-aa,half_width+aa,abs(d));
}
float lozenge(vec2 p) {
	return abs(p.x)+abs(p.y);
}

void fragment() {
	vec2 p = world;
	vec2 footprint = fwidth(p);
	float px = max(footprint.x,footprint.y);
	float aa = clamp(.58*px,.00075,.045);
	float close = 1.-smoothstep(.013,.072,px);
	vec3 rgb = vec3(.25,.34,.34);
	vec3 bronze = vec3(.84,.594,.302);
	vec3 jade = vec3(.093,.259,.234);
	vec2 slope = vec2(0.);
	vec2 bump_uv = p;
	float bump_gain = .0;
	float metal = .0;
	float rough = .7;
	float spec = .31;

	if (zone == 0) {
		// 600 mm honed limestone. A second, skewed cut of mineral grain
		// avoids repeating the same chips down the full length of the shop.
		vec2 wall = vec2(min(p.x+3.,east-p.x),3.-abs(p.y));
		float edge = min(wall.x,wall.y);
		vec2 cell = p/.60;
		vec2 pos = fract(cell)-.5;
		vec2 lip = (.5-abs(pos))*.60;
		float dist = min(lip.x,lip.y);
		float cut = seeded(floor(cell));
		float seal = stripe(dist,.0037,aa)*close;
		vec2 slant = vec2(.8*p.x-.6*p.y,.6*p.x+.8*p.y);
		float cloud = texture(aggregate,slant*vec2(.31,1.04)).r-.725;
		bump_uv = p/4.80;
		float fleck = texture(grain,bump_uv).r-.735;
		float oxide = texture(wear,bump_uv).r-.596;
		float vein = smoothstep(.024,.068,-cloud-fleck*.095);
		vec3 ivory = mix(vec3(.767,.701,.588),vec3(.897,.842,.721),cut);
		rgb = ivory*(1.+cloud*1.12+.365*fleck)-vec3(.051,.053,.04)*vein;
		float polish = stripe(dist-.008,.0038,aa)*close;
		vec2 facing = step(lip,lip.yx)*sign(pos);
		rgb *= 1.-.39*seal + polish*(.043+.09*dot(facing,vec2(-.5,.7)));
		rough = .45+.62*oxide+.13*vein+.27*seal;
		bump_gain = .16;
		slope = facing * .19 * polish;

		// Green stone cabochons between clipped corners, with a satin brass
		// ferrule and a small star. Their silhouettes use pixel-width filtering.
		float radius = lozenge(lip);
		float stone = stripe(radius,.089,aa)*close;
		float dark = stripe(radius-.089,.005,aa)*close;
		float oct = min(max(lip.x,lip.y), radius*.7071);
		float brass = max(stripe(radius-.071,.0039,aa),stripe(oct,.019,aa))*stone;
		float star = stripe(min(lip.x,lip.y)+max(lip.x,lip.y)*.19,.008,aa)*stone;
		rgb = mix(rgb,jade*(1.12+cloud*2.7+.35*fleck),stone);
		rgb = mix(rgb,bronze*(1.+.8*oxide),max(brass,.85*star));
		rgb *= 1.-.59*dark;
		metal = .44*brass;

		// The perimeter is one continuous mitred oak picture frame, including
		// the former bare run under the windows. Full-length grain, staggered ends.
		vec2 timber_uv = wall.x < wall.y ? vec2(p.y,edge) : vec2(p.x,edge);
		vec2 course = timber_uv/vec2(1.38,.158);
		course.x += floor(course.y)*.43;
		vec2 wd = (.5-abs(fract(course)-.5))*vec2(1.38,.158);
		float joint = stripe(min(wd.x,wd.y),.0029,aa)*close;
		float split = stripe(wall.x-wall.y,.005,aa)*close;
		float oak = 1.-smoothstep(.765-aa,.765+aa,edge);
		float tree = texture(timber,timber_uv*vec2(.49,.98)).r-.784;
		vec3 plank = vec3(.624,.391,.237) * (.93+.17*seeded(floor(course))+2.6*tree);
		plank *= 1.-.44*joint-.29*split;
		rgb = mix(rgb,plank,oak);
		rough = mix(rough,.54+.23*joint,oak);
		bump_gain *= 1.-oak;
		slope *= 1.-oak;
		float fillet = stripe(edge-.758,.009,aa)*close;
		rgb = mix(rgb,bronze,fillet);
		metal = metal*(1.-oak)+.34*fillet;
		// Static contact under the wall plinths, not under movable shelves.
		rgb *= .67+.33*smoothstep(.04,.44,edge);

		// Project just the warm spill of the shop key through the real glazing.
		// Use the measured bay pitch, not repeated marks across the doorway.
		float depth = 2.914-p.y;
		float hit = p.x-.49*depth;
		float height = .58*depth;
		float start = hit < 0. ? -2.927 : 1.03;
		float width = hit < 0. ? 1.897 : east-1.121;
		float pitch = width/max(1.,round(width/1.18));
		float post = (.5-abs(fract((hit-start)/pitch)-.5))*pitch;
		float frame = min(min(hit-start,start+width-hit),min(height-.787,2.369-height));
		float pool = smoothstep(-.06,.165,frame)*smoothstep(.004,.183,post);
		pool *= (relief ? .059 : .134)*(1.-.24*height);
		rgb *= 1.+vec3(1.,.817,.497)*pool;
	} else if (zone == 1) {
		// Both concrete pours meet on a single, world-locked saw-cut grid.
		vec2 uv = p*vec2(.368,.736);
		float plaster = texture(aggregate,uv).r-.725;
		float etched = texture(wear,uv).r-.513;
		vec2 pitch = vec2(1.13,.91);
		vec2 cell = (p-vec2(1.27,-5.735))/pitch;
		vec2 pos = fract(cell)-.5;
		vec2 lip = (.5-abs(pos))*pitch;
		float key = min(lip.x,lip.y);
		float joint = stripe(key,.005,aa)*close;
		float bevel = stripe(key-.011,.004,aa)*close;
		float gloss = seeded(floor(cell));
		bump_uv = p*1.45;
		bump_gain = .26;
		float grit = texture(grain,bump_uv).r-.879;
		float patina = smoothstep(-.062,.056,plaster+.65*grit-.48*etched);
		float end = east < 9. ? 2.95 : 5.79;
		float edge = min(min(p.x-1.30,end-p.x),p.y+5.73);
		rgb = mix(vec3(.477,.503,.477),vec3(.65,.655,.598),gloss);
		rgb *= (.97+1.57*plaster+.55*grit-.47*joint+.12*bevel);
		// Ochre stop blocks along the picking line: only inside the depot.
		float line = stripe(p.y+4.945,.025,aa);
		float stop = stripe((fract(p.x)-.5),.034,aa)*stripe(p.y+4.825,.135,aa);
		float lacquer = max(line,stop)*(.43+.49*patina)*smoothstep(.10,.24,edge);
		rgb = mix(rgb,vec3(.898,.575,.194),lacquer);
		rgb *= .65+.35*smoothstep(.02,.36,edge);
		rgb *= .81+.19*smoothstep(-5.27,-4.88,p.y);
		rough = .72+.97*etched+.15*joint-.24*lacquer;
		slope = sign(pos)*step(lip,lip.yx)*bevel*.23;
		if (p.y > 0.) {
			rgb = texture(aggregate,p*.85).rgb * vec3(.88,.89,.87);
			rough = texture(wear,p*.85).r;
			bump_gain = 0.;
			slope = vec2(0.);
		}
	} else if (zone == 2) {
		// Dark joints seen between the service panels.
		rgb = vec3(.073,.113,.124);
	} else if (zone == 3) {
		// Each real deck plate has its own chamfered lip, sunk sockets and
		// anti-slip ribbing. Do not skin the separate luminous navigation rails.
		vec2 rim = .5*extent-abs(local);
		float d = min(rim.x,rim.y);
		d = min(d, (rim.x+rim.y-.086)*.7071);
		float seat = smoothstep(.004-aa,.013+aa,d);
		float facet = stripe(d-.018,.008,aa)*close;
		float chase = stripe(d-.044,.003,aa)*close;
		float batch = seeded(floor(p-local+vec2(.13,.5)));
		bump_uv = p*vec2(.64,1.52);
		float brush = texture(grain,bump_uv).r-.914;
		float mottling = texture(aggregate,p*vec2(.295,.74)).r-.725;
		float outer = step(1.6,abs(p.y-local.y+5.73));
		rgb = mix(vec3(.208,.316,.329),vec3(.318,.426,.441),batch*.64+.34*outer);
		rgb *= .93+brush*1.71+1.65*mottling;
		float rib = stripe((fract((local.y+abs(local.x)*.44)/.067)-.5)*.067,.006,aa)*close;
		rib *= smoothstep(.108,.14,d)*smoothstep(.11,.145,rim.x);
		float socket = length(rim-vec2(.094,.088));
		float counter = stripe(socket,.034,aa)*close;
		float bolt = stripe(socket,.019,aa)*close;
		float slot = stripe(rim.x+rim.y-.182,.0045,aa);
		float grip = stripe(rim.y-.077,.009,aa)*stripe(local.x,.101,aa)*close;
		float notch = stripe(rim.x-.054,.019,aa)*stripe(abs(local.y)-.19,.058,aa);
		rgb *= .37+.63*seat-.35*chase-.17*rib-.64*counter;
		rgb += vec3(.167,.185,.182)*facet;
		rgb = mix(rgb,bronze*(1.-slot*.75*bolt),max(notch,bolt));
		rgb = mix(rgb,vec3(.102,.147,.152),grip);
		slope = sign(local)*step(rim,rim.yx)*facet*.32;
		rough = .53+.42*brush+.12*rib-.19*facet;
		metal = .19+.24*facet+.16*bolt;
		bump_gain = .35;
	} else {
		// A woven entrance runner. Three nested medallions echo the hanging
		// swatches; all detail is attached to the original rounded GLB.
		vec2 v = p-vec2(0.,2.579);
		vec2 hem = vec2(.935,.4125)-abs(v);
		float border = min(hem.x,hem.y);
		bump_uv = v*vec2(3.84,4.43);
		float weave = texture(grain,bump_uv).r-.87;
		float marl = texture(aggregate,v*vec2(1.9,3.8)).r-.725;
		vec3 terracotta = vec3(.608,.239,.142);
		vec3 thread = vec3(.913,.738,.44);
		vec2 loom = vec2((fract(v.x/.54+.5)-.5)*.54,v.y);
		float motif = lozenge(loom*vec2(1.,.92));
		float star = min(max(abs(loom.x),abs(loom.y)),motif*.736);
		float repeat = lozenge(vec2(fract(v.x*8.+.5)-.5,fract(v.y*8.+.5)-.5))*.125;
		rgb = mix(jade*1.15,jade*.82,stripe(repeat-.038,.007,aa));
		rgb = mix(rgb,terracotta,stripe(motif,.216,aa));
		rgb = mix(rgb,thread,max(stripe(motif-.23,.007,aa),stripe(motif-.181,.005,aa)));
		rgb = mix(rgb,jade,stripe(star,.096,aa));
		rgb = mix(rgb,thread,max(stripe(star-.093,.011,aa),stripe(motif,.047,aa)));
		rgb = mix(rgb,terracotta,stripe(border-.064,.032,aa));
		float stitching = stripe(border-.062,.017,aa)*stripe(repeat-.032,.008,aa);
		rgb = mix(rgb,thread,max(stitching,max(stripe(border-.11,.006,aa),stripe(border-.027,.004,aa))));
		rgb *= (.61+.39*smoothstep(0.,.021,border))*(1.+1.45*weave+1.74*marl);
		rough = .945;
		spec = .12;
		bump_gain = .27;
	}

	// Recessed thresholds sit on the two original slabs, well behind the
	// closed shop door. Satin fasteners at each end of the tread.
	if (zone == 1 || zone == 2) {
		vec2 step_pos = p - vec2(zone == 1 ? 2.085 : 0., -3.085);
		vec2 rim = vec2(zone == 1 ? .602 : .65,.13)-abs(step_pos);
		float d = min(rim.x,rim.y);
		float sill = smoothstep(-aa,aa,d);
		float sockets = stripe(length(rim-vec2(.058,.046)),.013,aa);
		float slot = stripe(rim.y-.02,.009,aa);
		float grating = stripe((fract(step_pos.y/.034+.5)-.5)*.034,.006,aa)*smoothstep(.034,.053,rim.y)*close;
		vec3 step_tint = mix(vec3(.277,.293,.277),bronze,max(sockets,slot));
		rgb = mix(rgb,step_tint*(1.-grating*.46),sill);
		rough = mix(rough,.435,sill);
		metal = .28*sill;
	}
	if (relief) {
		slope += (texture(relief_tex,bump_uv).rg*2.-1.)*close*bump_gain;
	}
	if (top > .9) {
		NORMAL = normalize((VIEW_MATRIX*vec4(slope.x,1.,slope.y,0.)).xyz);
	} else {
		rgb *= .54;
	}
	ALBEDO = OUTPUT_IS_SRGB ? max(rgb,vec3(.001)) : pow(max(rgb,vec3(.001)),vec3(2.2));
	METALLIC = clamp(metal,.0,.76);
	ROUGHNESS = clamp(rough,.28,.97);
	SPECULAR = spec;
}
