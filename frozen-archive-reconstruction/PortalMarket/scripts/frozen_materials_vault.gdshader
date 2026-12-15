shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// The dock shell is built with both triangle orders. Retain its backfaces.
// Profile coordinates reconstructed only for FacetedPressureShell (in metres)
// unwrap the shields continuously over the shoulders and across the lintel.
uniform sampler2D cast_tile : repeat_enable, filter_linear_mipmap;
uniform int tier = 1;
varying vec3 site;
varying vec2 arc;
varying float front;
void vertex() {
    site=VERTEX;
    float x=abs(site.x);
    float h=site.y;
    float outside=max(max(x-1.566,h-2.85),x*.6+h*.8-2.704);
    arc.x=step(.0,outside);
    arc.y=sign(site.x)*(x<1.?.756:(h>1.75?1.614:4.031-h));
    front=abs(NORMAL.z);
}
void fragment() {
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    vec2 p=vec2(front>.5?arc.x*.39:site.z,arc.y);
    vec4 chip=texture(cast_tile,p*1.11);
    vec4 fine=chip;
    if(tier>0) fine=texture(cast_tile,p*vec2(2.07,3.713));
    float abrasion=chip.r-.48;
    float nick=smoothstep(.71,.97,chip.r+.18*(fine.r-.5));
    float subtle=1.-clamp(dot(n,VIEW),0.,1.);
    float ring=abs(arc.x-.5);
    float span=abs(fract(arc.y*1.965+.5)-.5);
    float aa=clamp(fwidth(arc.y),.001,.05);
    float seam=1.-smoothstep(.007,.026+aa,span);
    float bevel=1.-smoothstep(.0,.046+aa,abs(span-.039));
    vec3 c=vec3(.195,.257,.311)*(.95+.36*abrasion+.207*(fine.r-.49));
    float alloy=.47;
    float rough=.431+abrasion*.24;
    c*=1.-.56*seam;
    c*=1.+.27*bevel;
    c=mix(c,vec3(.63,.694,.736),nick*.35);
    if(front>.5) {
        float flash=1.-smoothstep(.008,.028+aa,abs(ring-.428));
        float reveal=1.-smoothstep(.007,.022+aa,abs(ring-.383));
        float d=length(vec2((ring-.292)*.39,(span-.103)*.51));
        float bolt=1.-smoothstep(.010,.017+aa,d);
        float seat=1.-smoothstep(.016,.023+aa,d);
        c+=vec3(.146,.162,.18)*flash;
        c*=1.-.53*reveal-.63*seat;
        c=mix(c,vec3(.697,.506,.308),bolt);
        alloy+=bolt*.14;
    } else {
        c*=.93+.22*chip.a;
        float strip=1.-smoothstep(.004,.023+aa,abs(abs(site.z+.092)-.231));
        c+=vec3(.074,.131,.153)*strip;
    }
    float lip=(front>.5?arc.x:step(.5,arc.x))*smoothstep(2.25,2.95,site.y);
    float foot=1.-smoothstep(.207,.625,site.y);
    float fog=smoothstep(.54,.902,max(lip,foot)+.39*abrasion+.167*chip.a);
    float rimy=fog*(.33+.414*chip.a+.128*fine.r);
    c=mix(c,vec3(.732,.831,.925),rimy);
    float edge=subtle*subtle;
    vec3 reflection=vec3(.034,.12,.17)*(.32+edge)*(1.-.77*rimy);
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?reflection:pow(reflection,vec3(2.2));
    NORMAL=n;
    ROUGHNESS=mix(rough,.817,rimy);
    METALLIC=alloy*(1.-rimy);
    SPECULAR=.41;
}
