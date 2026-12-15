shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D windfield : repeat_enable, filter_linear_mipmap;
uniform vec4 flow;
uniform float wind;
varying float density;
varying vec2 st;

void vertex() {
    float n=INSTANCE_CUSTOM.r;
    float t=fract(flow.w*.292+n);
    // Each plume retains its release time: gaps travel up the chimney.
    float birth=flow.w-t/.292;
    float valve=sin(birth*.792+1.52)*.5+.5;
    float r=.37+t*(1.52+INSTANCE_CUSTOM.b);
    vec3 bend=vec3(.976,.0,.216)*t*t*wind*1.17;
    vec3 site=vec3(-13.67,7.61,-2.785)+bend+vec3(.093*t,3.97*t,.193*sin(4.2*t+20.*n));
    density=sin(t*3.14159265)*smoothstep(.2,.86,valve)*.257;
    st=UV*.261+vec2(n+.11*t,.324+INSTANCE_CUSTOM.b);
    VERTEX=site+(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*r;
}
void fragment() {
    vec2 cell=texture(windfield,st).rg;
    float l=length(UV-.5)+.257*(cell.r-.5);
    ALBEDO=mix(vec3(.476,.548,.564),vec3(.955,.866,.728),cell.r);
    ALPHA=density*(1.-smoothstep(.037,.416,l))*(1.-smoothstep(.373,.491,length(UV-.5)));
}
