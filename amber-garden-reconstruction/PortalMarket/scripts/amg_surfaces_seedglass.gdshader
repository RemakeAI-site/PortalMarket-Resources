// Amber Garden · fixed variant / regenerate via author/bind.py.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix, unshaded, shadows_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
uniform bool fine=true;
varying vec3 site;

// Microrelief, pigment and a fourth finish-specific mask, always data (not sRGB).
uniform sampler2D garden_grain : repeat_enable, filter_linear_mipmap;
uniform int garden_q = 2;
void vertex(){site=VERTEX;}
void fragment(){
    vec3 n=normalize(NORMAL);
    float f=1.-abs(dot(n,VIEW));
    float skim=f*f;
    vec3 eye=reflect(-VIEW,n);
    float slope=dot(eye,vec3(.39,.66,.23))+.02*site.y;
    float ribbon=smoothstep(.04,.21,slope)*(1.-smoothstep(.21,.32,slope));
    float tear=0.;
    if (fine) {
        vec4 u=texture(grain,UV.yx*vec2(.65,1.3));
        tear=(u.g-.5)*.11+wet*.23*smoothstep(.69,.85,u.b);
    }

    if(garden_q>0){
        vec4 pane=texture(garden_grain,vec2(.85*(site.x+.73*site.z),site.y*1.06));
        tear+=wet*clamp((pane.g-.5)*.49+.111*pane.a,-.043,.121);
        ribbon*=.892+.127*pane.b;
    }
    vec3 tint=mix(COLOR.rgb*.83,vec3(.90,1.,.94),clamp(.17+.71*ribbon+.57*skim+tear,0.,1.));
    ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
    ALPHA=clamp(.135+.21*skim+.152*ribbon+tear,.08,.54);
}
