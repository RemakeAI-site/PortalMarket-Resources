shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
uniform sampler2D windfield : repeat_enable, filter_linear_mipmap;
uniform vec4 flow;
uniform vec3 tint;
varying float opacity;
varying vec2 silt;
void vertex() {
    vec3 p=VERTEX;
    // The base follows the actual cut, while the top edge rises in a squall.
    p.y+=UV.y*UV2.y*flow.z*1.096;
    vec3 axis=vec3(.976,0.,.216);
    vec3 crosswind=vec3(-.216,0.,.976);
    vec3 eye=CAMERA_POSITION_WORLD-p;
    float range=max(.0001,length(eye));
    float edge=smoothstep(.025,.22,abs(dot(eye/range,crosswind)));
    opacity=edge*smoothstep(.48,2.12,range)*(1.-smoothstep(14.,27.,range));
    silt=vec2((dot(p,axis)-.78*flow.x)*.181+UV2.x,UV.y*.332+.237*UV2.x);
    VERTEX=p;
}
void fragment(){
    vec2 line=texture(windfield,silt).rg;
    vec2 lace=texture(windfield,silt*vec2(.637,1.91)+vec2(.309+flow.x*.027,.73)).rg;
    float eddy=.486*line.x+.309*line.y+.205*lace.g;
    float height=UV.y-.537*(eddy-.5);
    float veil=1.-smoothstep(.09,.75,height);
    float lip=smoothstep(.016,.16,UV.x)*(1.-smoothstep(.70,.998,UV.x));
    float rays=smoothstep(.185,.762,.64*eddy+.36*lace.r);
    float fade=1.-smoothstep(.69,.982,UV.y);
    ALBEDO=tint*mix(vec3(.763,.651,.581),vec3(1.17,1.145,1.095),lace.g);
    ALPHA=opacity*fade*lip*veil*rays*(.199+.355*flow.y+.122*flow.z);
}
