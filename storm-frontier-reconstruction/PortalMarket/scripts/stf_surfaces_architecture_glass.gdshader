shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
#include "res://scripts/stf_surfaces_glass.gdshaderinc"
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
void fragment(){
    vec4 pat=texture(wear,UV*vec2(1.32,.59));
    float scratch=smoothstep(.686,.934,pat.r+.28*(pat.a-.5)+.07*pat.b);
    vec4 canopy=storm_visor(UV,NORMAL,VIEW,0.,scratch,vec3(.314,.597,.704));
    ALBEDO=OUTPUT_IS_SRGB?canopy.rgb:pow(canopy.rgb,vec3(2.2));
    ALPHA=canopy.a+.021;
}
