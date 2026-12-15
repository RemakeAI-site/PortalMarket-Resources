shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// White, hair-fine core inside an indigo plume. A single travelling front,
// no oscillating texture, depth readback, duplicate glow camera or strobe.
uniform vec4 pulse; // envelope, arrived length, age, strength
uniform bool echo = false;
varying float lateral;
varying float along;
varying float gain;
void vertex() {
    lateral=UV.x;
    along=UV.y;
    gain=UV2.y;
    vec3 point=VERTEX;
    if(echo){
        point.xz*=.2+2.56*smoothstep(.03,1.,pulse.z);
        point.y+=.46*pulse.z;
    }
    vec3 eye=(MODELVIEW_MATRIX*vec4(point,1.)).xyz;
    vec3 tangent=mat3(MODELVIEW_MATRIX)*NORMAL;
    vec2 side=vec2(-tangent.y,tangent.x);
    side*=inversesqrt(max(.002,dot(side,side)));
    eye.xy+=side*UV.x*UV2.x*(.017+.0104*abs(eye.z));
    POSITION=PROJECTION_MATRIX*vec4(eye,1.);
}
void fragment(){
    float u=abs(lateral);
    float core=1.-smoothstep(.012,.172,u);
    float aura=1.-smoothstep(.043,.988,u);
    float line=smoothstep(along-.092,along+.039,pulse.y);
    line*=smoothstep(.002,.059,along);
    if(echo) line=.47*smoothstep(.063,.322,pulse.z)*(1.-smoothstep(.42,.88,pulse.z));
    vec3 col=vec3(.39,.89,.994)*core+vec3(.257,.326,.766)*aura*aura;
    ALBEDO=col;
    ALPHA=gain*pulse.x*line*pulse.w;
}
