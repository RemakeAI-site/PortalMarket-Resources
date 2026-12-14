shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// The two grottoes share one opaque surface program. UV2.x selects a
// finish: 0 = slate, 1 = velvet foliage, 2 = fungus/gill, 3 = wood.
uniform sampler2D flecks : repeat_enable, filter_linear_mipmap;
uniform sampler2D seams : repeat_enable, filter_linear_mipmap;
uniform float motion = 1.0;
varying vec3 place;
varying vec3 face;

void vertex() {
	place = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 n = normalize(face);
	float t = TIME*motion;
	vec3 e = vec3(0.0);
	float detail = 1.0;
	float gloss = 0.26;
	if (UV2.x < 0.5) {
		// Two oblique cuts through the same irregular grain. No UV seams
		// where undercut slate turns into the cave ceiling.
		vec2 p = vec2(place.x - place.z*.68, place.y + place.x*.06 + place.z*.42);
		float grain = (texture(flecks,p*vec2(.31,.53)).r - .875)*5.8;
		float fine = (texture(flecks,p.yx*vec2(1.43,.88)+place.xz*.18).r - .875)*4.3;
		float chips = texture(seams,p*.37+grain*.021).r;
		float mineral = 1.0-smoothstep(.864,.918,chips);
		float fracture = place.y*3.17 + place.x*.54 + place.z*.37 + grain*.21 + .27*sin(p.x*2.7+place.y*.58);
		float aa = 1.0-smoothstep(.04,.44,fwidth(fracture));
		float vein = (1.0-smoothstep(.008,.045,abs(fract(fracture)-.5)))*aa;
		float wet = (1.0-smoothstep(.02,1.08,place.y+grain*.19));
		wet = max(wet,.72*(1.0-smoothstep(.7,1.87,abs(place.x)+.05*place.y))*step(place.z,-.6));
		float moss = smoothstep(.16,.65,n.y*.76+grain*.74+fine*.22+UV2.y-.31-wet*.59);
		float lichen = smoothstep(.08,.38,grain-.12*chips+fine*.48)*smoothstep(.0,.68,UV2.y+.33*n.y);
		float iron = smoothstep(.01,.78,.26+grain*.47+.22*sin(place.y*2.73+place.z*2.1));
		c *= clamp(1.09 + grain*.42 + fine*.41 - mineral*.35 - vein*.19, .39,1.58);
		c += vec3(.145,.055,.014)*iron;
		c = mix(c, vec3(.32,.54,.24) * (.8+.29*grain+.19*fine), moss*.73);
		c += vec3(.16,.28,.22)*mineral*max(0.,grain+.14)*.8;
		c = mix(c,vec3(.62,.67,.40)*(.81+.24*fine),lichen*.42);
		c *= 1.0-wet*.25;
		// Reflected pool colour: strongest under the arch, on wet surfaces
		// and in the lee of the falls. No local light or reflection probe.
		float back = 1.0-smoothstep(.12,2.4,place.z);
		float bounce = back * (1.-smoothstep(1.32,3.8,abs(place.x))) * (.13+.36*wet+.36*max(-n.y,0.));
		float ripple = sin(place.z*7.9+place.x*3.5+place.y*5.6-t*1.6+grain);
		e = bounce * vec3(.035,.31,.38) * (.87 + .16*ripple)+ c*.075;
		gloss = mix(.24,.83,wet);
	} else if (UV2.x < 1.5) {
		float midrib = 1.-smoothstep(.0,.105,abs(UV.x));
		float rib = sin((UV.y-.36*abs(UV.x))*52.);
		detail = .89+.19*midrib+.12*abs(UV.x)+.032*rib*(1.-smoothstep(.025,.13,fwidth(UV.y)));
		e = c*(UV2.y+.065);
		gloss = .64;
	} else if (UV2.x < 2.5) {
		float pleat = sin(UV.x*38.);
		float bands = sin(UV.y*42.+pleat*.31);
		detail = .94+.068*pleat+.051*bands;
		e = c*UV2.y*(.94+.045*sin(t*1.26+place.x*3.+place.y));
		gloss = .52;
	} else {
		float bark = (texture(flecks, UV*vec2(.51,.43)).r-.87)*2.6;
		float flute = cos(UV.x*13. + 2.8*sin(UV.y*6.2) + bark);
		detail = 1.08+.68*bark+.14*flute*(1.-smoothstep(.05,.4,fwidth(UV.x)));
		e = c*.085;
		gloss = .45;
	}
	c *= detail;
	if (!OUTPUT_IS_SRGB) {
		c = pow(max(c,vec3(0.0)),vec3(2.2));
		e = pow(max(e,vec3(0.0)),vec3(2.2));
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = .92-.71*gloss;
	SPECULAR = .22+.32*gloss;
}
