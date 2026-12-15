shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// World points are fixed in space and wrapped about the eye, not glued to
// the camera. XYZ seed a 3D sample; W picks a distinct terminal velocity.
uniform vec4 wind; // rain age, x travel, z travel, intensity
uniform vec4 local_air; // nominal tide, gust, indoor attenuation, quiet
uniform vec3 tint : source_color;
varying float amount;
float roof(vec3 p,vec2 centre,vec2 half_size,float height){
    vec2 edge=abs(p.xz-centre)-half_size;
    return 1.-smoothstep(-.09,.16,max(max(edge.x,edge.y),p.y-height));
}
void vertex(){
    vec3 seed=INSTANCE_CUSTOM.xyz;
    vec3 eye=CAMERA_POSITION_WORLD;
    float k=INSTANCE_CUSTOM.w;
    float fall=5.8+2.5*k;
    vec3 period=vec3(17.,10.,17.);
    vec3 shift=vec3(wind.y,-wind.x*fall,wind.z);
    vec3 delta=(fract(seed+(shift-eye)/period)-.5)*period;
    vec3 centre=eye+delta;
    float dist=length(delta);
    float fade=smoothstep(.76,2.4,dist)*(1.-smoothstep(5.2,8.26,dist));
    fade*=1.-smoothstep(3.7,4.87,abs(delta.y));
    fade*=smoothstep(local_air.x+.03,local_air.x+.52,centre.y);
    // Open gallery above the lighthouse is deliberately still outdoors.
    float block=roof(centre,vec2(-7.73,-6.68),vec2(3.31,2.33),5.97);
    block=max(block,roof(centre,vec2(7.58,-5.985),vec2(3.23,2.61),5.55));
    block=max(block,roof(centre,vec2(0.,-27.10),vec2(3.69,2.15),5.2));
    block=max(block,roof(centre,vec2(17.50,-4.50),vec2(1.93,2.61),3.6));
    block=max(block,roof(centre,vec2(-15.17,-17.45),vec2(2.51,2.95),4.45));
    block=max(block,roof(centre,vec2(-10.5,4.02),vec2(1.83,1.02),3.7));
    block=max(block,1.-smoothstep(1.97,2.34,max(length(centre.xz-vec2(-17.75,-.85)),centre.y-8.5)));
    amount=wind.w*fade*(1.-block)*(1.-local_air.z)*(.32+.28*k)*(.99-local_air.w*.49);
    vec3 long_side=vec3(.188+.272*local_air.y,-1.,.049+.11*local_air.y);
    vec3 side=cross(long_side,delta);
    side*=inversesqrt(max(.01,dot(side,side)));
    float width=.0087+.002*dist;
    float drop=.084+.101*k+.041*local_air.y;
    vec3 pos=centre+VERTEX.x*side*width-VERTEX.y*drop*long_side;
    VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
    POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
    vec2 p=UV*2.-1.;
    float v=clamp(1.-dot(p,p),.0,1.);
    ALBEDO=tint;
    ALPHA=amount*v;
}
