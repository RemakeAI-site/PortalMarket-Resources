shader_type spatial;
render_mode cull_disabled;

// Only opaque, static legacy units. The long axis of each board/tread
// is determined per instance, not per pixel. This keeps rotated sleepers
// and upright oak stiles in grain without changing a shared BoxMesh.
uniform sampler2D wash : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform sampler2D seams : repeat_enable, filter_linear_mipmap;
uniform vec4 ink : source_color;
uniform bool stamped;
uniform int kind;
uniform int district;
uniform int grade;
varying vec2 face;
varying vec2 extent;
varying vec3 pos;
varying float seed;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	vec3 n = abs(NORMAL);
	if (stamped) {
		face = n.y>max(n.x,n.z) ? pos.xz : vec2(n.x>n.z ? pos.z : pos.x,pos.y);
		extent = vec2(0.);
		seed = .5;
	} else {
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		vec3 v = VERTEX * size;
		face = n.y>.5 ? v.xz : (n.x>.5 ? v.zy : v.xy);
		extent = n.y>.5 ? size.xz : (n.x>.5 ? size.zy : size.xy);
		if (extent.x < extent.y) { face = face.yx; extent = extent.yx; }
		seed = fract(dot(MODEL_MATRIX[3].xyz,vec3(.3731,.2757,.8126)));
	}
}

void fragment() {
	vec2 rim = .5*extent-abs(face);
	float px = max(fwidth(face.x),fwidth(face.y));
	float close = 1.-smoothstep(.017,.082,px);
	float edge = stamped ? 0. : close*(1.-smoothstep(.003,.018+px,min(rim.x,rim.y)));
	vec2 uv = face + vec2(seed,seed*.711);
	vec3 dye = ink.rgb;
	if (stamped) dye *= OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	vec3 rgb = dye;
	float metal = .0;
	float gloss = .77;
	float height = .0;
	if (kind == 5) {
		// The perimeter is one continuous folded mesh. Use the same
		// world-space sediment line on crest and facing, even at a corner.
		vec2 layer = vec2(pos.x*.128 + pos.z*.073, pos.y*.41 + pos.z*.023 - pos.x*.038);
		float broad = texture(stone, layer*.61).r-.879;
		float fissure = 1.-smoothstep(.886,.941,texture(seams,layer+vec2(broad*.43,broad*.61)).r);
		float fleck = grade>0 ? texture(wash,face*.79).r-.879 : 0.;
		float vein = smoothstep(.015,.083,broad+fleck*.24);
		float base = smoothstep(-.43,1.58,pos.y+broad*4.);
		float cut = fissure*(1.-smoothstep(.08,.27,px));
		rgb *= clamp(.82+1.88*broad+1.64*fleck-.26*cut+.11*base,.47,1.19);
		if (district==1) rgb *= mix(vec3(.86,1.05,.82),vec3(1.),base);
		if (district==2 || district==11) rgb += vec3(.136,.129,.19)*cut*vein;
		if (district==7) rgb += vec3(.037,.135,.119)*(1.-base)*(.39+vein);
		gloss = (district==7 || district==8) ? .45+.32*base : .83-.09*vein;
		height = .055*fleck-.009*cut;
	} else if (kind == 1) {
		// Long fibres, varied sapwood, pin knots and a dark waterline.
		// The source wood map is vertical: the along-grain axis is V.
		vec2 knot = (face-vec2((seed-.5)*extent.x*.71,(fract(seed*8.13)-.5)*extent.y*.73))*vec2(.47,1.);
		float eye = length(knot);
		float bend = (1.-smoothstep(.0,.122,eye))*knot.y*.79;
		float wood = texture(wash,vec2((uv.y+bend)*1.78,uv.x*.645)).r-.889;
		float worn = grade>0 ? texture(stone,uv*vec2(.299,1.19)).r-.879 : 0.;
		float knot_ring = (1.-smoothstep(.001,.007+px,abs(eye-.028)))*close;
		float heart = (1.-smoothstep(.003,.018+px,eye))*close;
		float wet = district==7 ? 1.-smoothstep(.012,.205,pos.y+2.35*worn) : 0.;
		float scuff = edge*smoothstep(-.032,.044,worn+.34*wood);
		rgb *= clamp(.94+.064*seed+1.91*wood+1.33*worn-.34*knot_ring-.53*heart-.26*wet,.41,1.31);
		rgb += vec3(.127,.095,.071)*scuff;
		gloss = .78-.38*wet-.126*scuff+.071*seed;
		height = .017*wood-.005*edge-.002*knot_ring;
	} else if (kind == 0) {
		float grain = texture(stone,uv*.84).r-.879;
		float vein = grade>0 ? 1.-smoothstep(.87,.94,texture(seams,uv*vec2(.32,.68)).r) : 0.;
		float polish = smoothstep(-.015,.063,grain+.033*seed);
		rgb *= clamp(.91+grain*2.71-.23*vein,.54,1.27);
		rgb += vec3(.087,.083,.073)*edge*polish;
		gloss = .87-.18*polish;
		height = .032*grain-.006*(edge+vein);
	} else {
		float brush = texture(wash,uv*vec2(.62,1.78)).r-.914;
		float scuff = grade>0 ? texture(stone,uv*.407).r-.879 : 0.;
		float buff = smoothstep(-.01,.066,brush+scuff*.57);
		float gilt = smoothstep(.03,.24,dye.r-dye.b);
		float polish = edge*.41+.14*buff;
		rgb *= .963+.989*brush+.57*scuff;
		gloss = .51-.079*gilt-.19*polish+.28*scuff;
		metal = .19+.19*gilt+.31*polish;
		height = .008*brush-.002*edge;
		if (district==5) {
			float snow = smoothstep(.033,.128,scuff+brush*.46);
			rgb = mix(rgb,vec3(.65,.786,.846),snow*.39);
			gloss += snow*.21;
		}
		if (kind==3 || kind==4) {
			// Worn safety ribs in the bridge/deck panels. Terminate
			// the ridges before the fasteners and fade below pixel scale.
			float lip = min(rim.x,rim.y);
			float seam = (1.-smoothstep(.003,.008+px,abs(lip-.034)))*close;
			float recess = length(rim-vec2(.096,.071));
			float socket = (1.-smoothstep(.021,.029+px,recess))*close;
			float cap = (1.-smoothstep(.011,.016+px,recess))*close;
			float tread = 0.;
			if (kind==3 && grade>0) {
				float chevron = face.x + .68*abs(face.y);
				tread = (1.-smoothstep(.10,.18+7.*px,abs(fract(chevron*7.7)-.5)))*smoothstep(.046,.089,lip)*close;
				gloss += .105*tread - (district==8 ? .12 : .0);
			}
			rgb *= 1.-.39*seam-.57*socket;
			rgb += vec3(.075,.079,.077)*tread + vec3(.39,.343,.24)*cap;
			height += .004*(tread-seam-socket);
		}
		rgb += vec3(.101,.096,.071)*polish;
	}
	if (grade>1) {
		// Differential embossing works even on batches without UVs or
		// tangents. Use view-space derivatives and cap grazing highlights.
		vec3 i = dFdx(VERTEX), j = dFdy(VERTEX);
		vec3 a = cross(j,NORMAL), b = cross(NORMAL,i);
		float det = dot(i,a);
		vec3 d = a*dFdx(height) + b*dFdy(height);
		NORMAL = normalize(NORMAL - d * (sign(det)*close/max(abs(det)+4.*length(d),.0000001)));
	}
	ALBEDO = max(rgb,vec3(.001));
	METALLIC = metal;
	ROUGHNESS = clamp(gloss,.31,.94);
	SPECULAR = .32;
}
