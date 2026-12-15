// Amber Garden · fixed variant / regenerate via author/bind.py.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform bool inclusion = false;
varying vec3 local_p;

// Microrelief, pigment and a fourth finish-specific mask, always data (not sRGB).
uniform sampler2D garden_grain : repeat_enable, filter_linear_mipmap;
uniform int garden_q = 2;

// Tangent-free, mip-filtered normal detail on existing artist UVs. The
// scalar gate fades relief on highly foreshortened or remote fragments.
vec3 garden_raise(vec3 n,vec3 p,vec2 coord,vec2 rg,float amp){
    vec3 px=dFdx(p), py=dFdy(p);
    vec2 ux=dFdx(coord), uy=dFdy(coord);
    vec3 a=cross(py,n), b=cross(n,px);
    vec3 h=a*ux.x+b*uy.x, v=a*ux.y+b*uy.y;
    float inv=inversesqrt(max(1.e-14,max(dot(h,h),dot(v,v))));
    vec2 slope=rg*2.-vec2(1.);
    return normalize(n+(slope.x*h+slope.y*v)*inv*amp*(1.-smoothstep(.018,.056,max(length(ux),length(uy)))));
}
void vertex(){local_p=VERTEX;}
void fragment(){
    vec2 arc=vec2(local_p.x*.6173,(local_p.y-.17)*.34965);
    float ring=length(arc);
    vec2 peel=vec2((ring-1.)*2.85+.414*local_p.z,
                   local_p.y*.619+.38*local_p.z-.41*abs(local_p.x));
    vec4 mark=texture(garden_grain,peel);
    float rim=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
    vec3 base=COLOR.rgb;
    vec3 shine;
    float rough;
    if(inclusion){
        vec2 seat=peel*2.37;
        vec4 hollow=texture(garden_grain,seat+vec2(.21)*mark.a+(NORMAL.xy+VIEW.xy)*.045);
        float core=smoothstep(.22,.719,hollow.a*.58+mark.b*.42+.21*rim);
        float pearl=smoothstep(.649,.894,hollow.b);
        base=mix(base,vec3(.692,.297,.069),.37*(1.-core));
        base=mix(base,vec3(.978,.743,.335),.47*core+.32*pearl);
        shine=base*(.227+.164*core+.168*rim*rim);
        base*=.675;
        rough=.329+.108*mark.b-.063*rim;
        SPECULAR=.371;
    } else {
        float fibre=mark.a-.523;
        float foot=1.-smoothstep(.056,.981,local_p.y);
        float verdigris=smoothstep(.448,.743,.305*mark.b+.62*mark.a+.16*foot);
        base*=vec3(1.,1.088,1.103)*(1.+fibre*.841);
        base=mix(base,vec3(.177,.346,.247)*(1.+fibre*.38),.667*verdigris);
        shine=base*(.136+.082*rim);
        rough=.794+.094*mark.a;
        SPECULAR=.209;
        if(garden_q>1) NORMAL=garden_raise(NORMAL,VERTEX,peel,mark.rg,.247);
    }
    ROUGHNESS=rough;
    ALBEDO=OUTPUT_IS_SRGB?base:pow(base,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?shine:pow(shine,vec3(2.2));
}
