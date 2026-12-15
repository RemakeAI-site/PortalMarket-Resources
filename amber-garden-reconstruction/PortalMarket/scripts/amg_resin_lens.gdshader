shader_type spatial;
render_mode blend_mix,cull_back,specular_schlick_ggx;
// Thin outer shell only: fossil windows and the moving collector cup.
// No need for depth copies, opaque pass sampling, or screen-space refraction.
uniform sampler2D lacquer : repeat_enable,filter_linear_mipmap;
uniform vec4 action=vec4(0.);
uniform vec2 weather=vec2(.33,.21);
uniform bool fine=true;
varying vec3 wp;
void vertex(){
    if(UV2.x<10.) {
        VERTEX.y=.615+(VERTEX.y-.615)*action.x;
        VERTEX.xz*=.70+.30*action.x;
    }
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 n=normalize(NORMAL);
    float fres=1.-max(0.,dot(n,VIEW));
    vec3 refl=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
    vec2 p=wp.xy*1.418+wp.z*vec2(.73,.44)+.042*n.xy;
    vec4 ink=texture(lacquer,p);
    float sheen=(1.-smoothstep(.006,.098,abs(refl.y+.4*refl.x-.327+.065*ink.r)))*.54;
    float bubble=fine?ink.a:0.;
    float rim=fres*fres+.17*bubble+.65*sheen;
    ALBEDO=COLOR.rgb*(.62+.13*ink.r);
    EMISSION=vec3(1.,.935,.689)*(.11+.58*rim);
    ROUGHNESS=.211+.091*ink.r-.061*weather.y;
    SPECULAR=.56;
    ALPHA=clamp(COLOR.a+.53*rim,.07,.87)*(UV2.x<10.?action.x:1.);
}
