shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
#include "res://scripts/stf_surfaces_glass.gdshaderinc"
varying vec2 tile;
void vertex(){
    // Glass geometry uses normalized gasket UVs and metric world extents.
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=abs(MODEL_NORMAL_MATRIX*NORMAL);
    tile=(n.x>n.z)?p.zy:p.xy;
}
void fragment(){
    vec2 inset=min(UV,vec2(1.)-UV);
    float seal=1.-smoothstep(.0,.024,min(inset.x,inset.y));
    vec4 canopy=storm_visor(tile,NORMAL,VIEW,seal,.0,vec3(.203,.47,.649));
    ALBEDO=OUTPUT_IS_SRGB?canopy.rgb:pow(canopy.rgb,vec3(2.2));
    ALPHA=canopy.a;
}
