shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
// Existing glazing surfaces only. UV is in metres; UV2 identifies the actual
// four edges. No depth copy, refraction, sort proxies or secondary glass.
uniform sampler2D finish : filter_linear_mipmap, repeat_enable;
uniform int tier = 2;
void fragment() {
    if (!FRONT_FACING) {NORMAL=-NORMAL;}
    vec4 grain=texture(finish,UV*vec2(.89,.34));
    vec2 border=min(UV2,1.-UV2);
    float distance_to_putty=min(border.x,border.y);
    float salt=1.-smoothstep(.004,.049,distance_to_putty+.055*(grain.r-.48));
    float sill=1.-smoothstep(-.03,.25,UV2.y+.084*(grain.r-.48));
    float streaks=.0;
    if (tier>0) {
        vec4 drips=texture(finish,UV*vec2(1.72,.28)+vec2(.11,.37));
        streaks=smoothstep(.59,.82,drips.g+.18*(grain.r-.48))*(.13+.87*sill);
    }
    float grit=clamp(.84*salt+.29*sill+.39*streaks,0.,1.);
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    rim*=rim;
    float sheen=rim*rim;
    vec3 clear=vec3(.205,.416,.425);
    vec3 rust=vec3(.664,.464,.297);
    vec3 c=mix(clear,rust,grit);
    vec3 reflected=vec3(.22,.35,.43)*(.16+sheen*.53)*(1.-grit);
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?reflected:pow(reflected,vec3(2.2));
    ALPHA=min(.69,.101+.375*sheen+.285*grit);
    ROUGHNESS=.164+.53*grit;
    SPECULAR=.37;
}
