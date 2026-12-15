shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Thin windblown slashes. World-anchored samples wrap around the viewer.
// A second, per-drop roof test keeps rain outside when looking in through
// glass. The wake just below the bridge is open, as is the high ramp.
uniform vec4 fall; // time, displacement, horizontal speed, intensity
uniform vec2 mood; // arc, effective particle level
varying float veil;
float dry(vec3 p,vec2 origin,vec2 ext,float roof) {
    vec2 a=abs(p.xz-origin)-ext;
    return 1.-smoothstep(-.072,.083,max(max(a.x,a.y),p.y-roof));
}
void vertex() {
    vec3 cam=CAMERA_POSITION_WORLD;
    float seed=INSTANCE_CUSTOM.w;
    float v=8.42+3.1*seed;
    const vec2 az=vec2(.93969,.34202);
    vec3 ride=vec3(az.x*fall.y,-v*fall.x,az.y*fall.y);
    vec3 size=vec3(17.,10.,17.);
    vec3 d=(fract(INSTANCE_CUSTOM.xyz+(ride-cam)/size)-.5)*size;
    vec3 p=cam+d;
    float dist=length(d);
    float live=smoothstep(.86,2.4,dist)*(1.-smoothstep(5.68,8.48,dist));
    live*=1.-smoothstep(3.21,4.92,abs(d.y));
    float shelter=dry(p,vec2(9.43,-6.50),vec2(2.17,2.70),3.24);
    shelter=max(shelter,dry(p,vec2(.0,-20.07),vec2(5.61,4.97),5.24));
    shelter=max(shelter,dry(p,vec2(-8.90,-5.45),vec2(3.04,2.26),2.84));
    shelter=max(shelter,dry(p,vec2(-17.32,-16.90),vec2(2.17,2.27),4.63));
    shelter=max(shelter,dry(p,vec2(16.00,-21.30),vec2(3.45,5.08),5.1));
    shelter=max(shelter,dry(p,vec2(0.,11.37),vec2(1.96,1.34),3.78));
    float spark=(.72+.28*seed)*(.45+.12*mood.x);
    veil=live*fall.w*spark*(1.-shelter)*mood.y;
    vec3 dir=vec3(az.x*fall.z,-v,az.y*fall.z);
    vec3 side=cross(normalize(dir),d);
    side*=inversesqrt(max(.036,dot(side,side)));
    vec3 pos=p+side*VERTEX.x*(.0047+.00255*dist)-VERTEX.y*dir*(.016+.011*seed);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment(){
    vec2 xy=2.*UV-1.;
    float mark=max(.0,1.-dot(xy,xy));
    ALBEDO=vec3(.725,.847,.982);
    ALPHA=veil*mark;
}
