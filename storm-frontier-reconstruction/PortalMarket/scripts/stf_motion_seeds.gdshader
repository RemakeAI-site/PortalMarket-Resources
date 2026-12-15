shader_type spatial;
render_mode cull_disabled,unshaded;
// One dry gust has a sparse leading edge and a folded tail. The seeds are
// born over the western rim, never stuck to the camera or the walk surface.
uniform float drift=0.0;
uniform float wind=0.5;
uniform float exposure=1.0;
void vertex() {
    float ph=INSTANCE_CUSTOM.x;
    float path=fract(drift*INSTANCE_CUSTOM.y+ph);
    float t=path*6.2831853;
    float bow=sin(t*1.65+ph*9.51);
    float z=INSTANCE_CUSTOM.z;
    float lift=smoothstep(.04,.18,path)*(1.-smoothstep(.72,.93,path));
    vec3 travel=vec3(.93969,0.,.34202)*(path-.5)*8.68;
    travel.y=1.26+INSTANCE_CUSTOM.w+.36*wind+bow*.195;
    travel.z+=z+.306*sin(t*2.7+ph*4.);
    float angle=t*3.+4.33*ph;
    mat2 roll=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
    VERTEX.yz=roll*VERTEX.yz;
    VERTEX*=lift*exposure*(.43+.58*ph);
    VERTEX+=travel;
}
void fragment() {
    ALBEDO=COLOR.rgb*(.70+.14*wind);
}
