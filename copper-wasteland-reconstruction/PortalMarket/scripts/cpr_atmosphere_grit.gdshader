shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// Saltating grains occupy world space, not a camera shell. Each moves along
// the ESE axis of the wind. The exposure at the eaves is tested per grain.
uniform vec4 flow; // displacement, dust, squall, clock
uniform vec4 west;
uniform vec4 east;
uniform vec4 north;
uniform vec3 roof_top;
uniform float wind;
uniform vec3 tint;
varying float veil;
varying float seed;

float roof(vec3 p, vec4 a, float top) {
    vec2 gap=abs(p.xz-a.xy)-a.zw;
    return smoothstep(.018,.54,max(max(gap.x,gap.y),p.y-top));
}

void vertex() {
    vec4 rnd=INSTANCE_CUSTOM;
    seed=rnd.w;
    float travel=fract(rnd.x+flow.x*(.82+.34*rnd.w)*.02);
    float x=50.*travel-25.;
    float z=fract(rnd.y+x*(.216/.976)/51.)*51.-34.;
    float bounce=sin(flow.x*(1.45+rnd.y)+rnd.w*61.);
    float y=.112+(.32+.13*rnd.w)*bounce*bounce+rnd.z*rnd.z*(2.48+flow.z*2.56);
    vec3 site=vec3(x,y,z);
    float dry=roof(site,west,roof_top.x)*roof(site,east,roof_top.y)*roof(site,north,roof_top.z);
    float to_eye=distance(CAMERA_POSITION_WORLD,site);
    float range=smoothstep(.59,2.17,to_eye)*(1.-smoothstep(10.,17.,to_eye));
    float windward=smoothstep(-24.,-18.,site.x)*(1.-smoothstep(19.,24.,site.x));
    windward*=smoothstep(-33.,-26.,site.z)*(1.-smoothstep(11.,15.,site.z));
    veil=dry*range*windward*(.176+.54*flow.y)*(.49+.47*rnd.w);
    vec3 unit_wind=vec3(.976,.043*bounce,.216);
    vec2 axis=vec2(dot(INV_VIEW_MATRIX[0].xyz,unit_wind),dot(INV_VIEW_MATRIX[1].xyz,unit_wind));
    float projected=length(axis);
    axis=projected<.001 ? vec2(1.,0.) : axis/projected;
    float width=.009+.015*rnd.w+.002*min(8.,to_eye);
    vec2 offset=axis*VERTEX.x*(width+.015*wind*projected)+vec2(-axis.y,axis.x)*VERTEX.y*width*.48;
    VERTEX=site+(INV_VIEW_MATRIX[0].xyz*offset.x+INV_VIEW_MATRIX[1].xyz*offset.y)*smoothstep(.0001,.016,veil);
}

void fragment() {
    vec2 q=UV*2.-1.;
    ALPHA=veil*(1.-smoothstep(.015,.984,dot(q,q)));
    ALBEDO=tint*mix(vec3(.657,.562,.427),vec3(1.14,1.13,1.06),seed);
}
