shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// One small, depth-writing surface per visible habitat. No particle emitters,
// alpha sorting, blended snow or transparent overdraw in the ocean pass.
uniform vec4 current=vec4(.0,-.418,.26,.0);
uniform float daylight=1.;
varying float splash;
varying float light;
void vertex() {
    float phase=INSTANCE_CUSTOM.x;
    float rate=INSTANCE_CUSTOM.y;
    splash=INSTANCE_CUSTOM.z;
    float lifetime=fract(phase+rate*current.x);
    vec3 origin=MODEL_MATRIX[3].xyz;
    float travel=max(0.,current.y-origin.y-.074);
    float drift=sin(lifetime*6.2+phase*7.);
    origin.xz+=vec2(drift,cos(current.x*1.8+phase*18.))*(.042+.033*current.z);
    origin.y+=lifetime*travel;
    float appear=smoothstep(0.,.15,lifetime)*(1.-smoothstep(.75,1.,lifetime));
    float size=INSTANCE_CUSTOM.w*appear*smoothstep(.08,.31,travel);
    vec4 pos=VIEW_MATRIX*vec4(origin,1.);
    pos.xy+=VERTEX.xy*size;
    POSITION=PROJECTION_MATRIX*pos;
    light=appear*(.54+.46*daylight);
}
void fragment() {
    vec2 u=UV*2.-1.;
    float r=length(u);
    if(r>1. || (splash>.4 && r<.73 && length(u-vec2(-.33,-.39))>.18)) discard;
    vec3 c=mix(vec3(.30,.60,.57),vec3(.56,.85,.88),splash)*(.39+.61*light);
    if (splash>.4 && u.y<-.32) c+=vec3(.22,.20,.17);
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
