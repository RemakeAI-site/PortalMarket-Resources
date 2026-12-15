// All four moving parts of the wash line share one indexed draw. True
// slider-crank linkage: pin and upper end of conrod stay seated as it turns.
shader_type spatial;
render_mode cull_back,specular_schlick_ggx;
uniform float tooth_phase = 0.;
uniform float fill:hint_range(0.,1.) = 0.;
uniform float dock:hint_range(0.,1.) = 0.;
varying vec3 enamel;
varying float glow;
mat2 turn(float a){
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	float id=UV.x;
	enamel=COLOR.rgb;
	glow=.0;
	if(id>.5 && id<2.5){
		// Matched 14:8 pitch diameters and reversed rotation.
		vec2 pivot=vec2(id>1.5?.352:0.,0.);
		mat2 rot=turn(tooth_phase*(id>1.5?-1.75:1.));
		VERTEX.xy=rot*(VERTEX.xy-pivot)+pivot;
		NORMAL.xy=rot*NORMAL.xy;
	}else if(id>=2.5 && id<4.5){
		vec2 pin=vec2(cos(tooth_phase),sin(tooth_phase))*.103;
		float rise=sqrt(.34*.34-pin.x*pin.x);
		if(id<3.5){
			mat2 arm=mat2(vec2(rise,-pin.x),vec2(pin.x,rise))*(1./.34);
			VERTEX.xy=pin+arm*VERTEX.xy;
			NORMAL.xy=arm*NORMAL.xy;
		}else{
			VERTEX.y+=pin.y+rise-.34;
		}
	}else if(id>=4.5 && id<5.5){
		// One continuous sight glass under the tank's existing tick marks.
		VERTEX.y=.032+(VERTEX.y-.032)*(.031+.938*fill);
		glow=.73;
	}else if(id>=5.5){
		VERTEX.y+=dock*.548;
		if(id>6.5){
			enamel=mix(enamel,vec3(.46,.86,.76),dock);
			glow=.74;
		}
	}
}
void fragment(){
	vec3 tint=enamel;
	// Keep physical objects view-stable: no screen-space noise or feedback.
	float edge=1.-abs(dot(NORMAL,VIEW));
	float steel=.48*(1.-glow);
	if(!OUTPUT_IS_SRGB)tint=pow(tint,vec3(2.2));
	ALBEDO=tint*(1.-glow*.72);
	ROUGHNESS=.43;
	METALLIC=steel;
	EMISSION=tint*(.18+glow)+vec3(.087,.092,.085)*edge*edge*steel;
	SPECULAR=.28;
}
