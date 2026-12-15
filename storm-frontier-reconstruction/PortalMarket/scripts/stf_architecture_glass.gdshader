shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
// One transparent batch per building. No screen/depth texture or extra pass.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform float wetness : hint_range(0.,1.)=.35;
void fragment(){
    float edge=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.);
    vec4 streak=texture(wear,UV*vec2(1.32,.59));
    float speck=smoothstep(.721,.97,streak.r+.47*(streak.a-.5)+.15*streak.b);
    float rain=speck*wetness;
    vec3 tint=mix(vec3(.39,.629,.75),vec3(.91,.97,.99),edge*.56+rain*.37);
    ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
    ALPHA=.135+.26*edge+.24*rain;
}

