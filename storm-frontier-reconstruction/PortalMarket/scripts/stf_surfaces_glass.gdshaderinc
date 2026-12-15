// Two distinct technical glazings, one shared hand-authored rain profile.
// Only their existing transparent pass; no screen/depth copy or refraction.
uniform sampler2D bead : repeat_enable,filter_linear_mipmap;
uniform int storm_grade=2;
uniform float wetness : hint_range(0.,1.)=.35;

vec4 storm_visor(vec2 scale_m,vec3 n,vec3 dir,float gasket,float scratch,vec3 frost) {
    float facing=clamp(abs(dot(n,dir)),0.,1.);
    float edge=(1.-facing)*(1.-facing);
    vec4 trail=texture(bead,scale_m*vec2(.664,.593));
    vec4 beadlet=trail;
    if(storm_grade>1)beadlet=texture(bead,scale_m*1.417+vec2(.373,.156));
    float streak=smoothstep(.291,.859,trail.b+.068*scratch);
    float drop=(beadlet.a+.37*trail.a)*wetness;
    float fill=clamp(drop,0.,1.);
    float highlight=clamp(.5-1.11*dFdy(fill)+.54*dFdx(fill),0.,1.);
    float film=streak*wetness;
    float tone=.116*film+.412*edge+.095*gasket+.043*scratch;
    vec3 col=mix(frost,vec3(.837,.915,.966),tone);
    col=mix(col,mix(vec3(.147,.276,.346),vec3(.947,.98,.997),highlight),fill*.936);
    float opacity=.089+.186*edge+.072*gasket+.036*scratch+.113*film+.308*fill;
    return vec4(col,clamp(opacity,.071,.549));
}
