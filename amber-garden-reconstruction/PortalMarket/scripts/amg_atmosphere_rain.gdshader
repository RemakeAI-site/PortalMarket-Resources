shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Deterministic short summer drops; independent indoor cut-outs at every
// world position. Glass walls remain a window onto the rain, not a curtain.
uniform vec4 descent; // visual time, integrated travel, wind, amount
varying float opacity;
varying vec3 tint;
float glass(vec3 p){
    float wing=max(max(abs(p.x+15.65)-5.60,abs(p.z+.84)-4.77),p.y-6.72);
    float triangle=max(max(abs(p.x-14.30)-3.51,p.z+.932),max(-7.12+max(.0,p.x-12.625)*.5015-p.z,p.y-4.85));
    float crypt=max(max(abs(p.x+3.89)-1.71,abs(p.z+19.58)-2.15),p.y+.21);
    float span=max(max(abs(p.x-1.6)-1.38,abs(p.z+19.4)-3.86),p.y-.96);
    return smoothstep(-.044,.088,min(min(wing,triangle),min(crypt,span)));
}
void vertex() {
    vec4 seed=INSTANCE_CUSTOM;
    vec3 box=vec3(14.,8.8,14.);
    vec3 eye=CAMERA_POSITION_WORLD;
    float speed=6.21+1.94*seed.w;
    vec3 path=vec3(descent.y*2.35,-descent.x*speed,descent.y*.811);
    vec3 rel=(fract(seed.xyz+(path-eye)/box)-.5)*box;
    vec3 p=eye+rel;
    float d=length(rel);
    float held=smoothstep(.81,1.86,d)*(1.-smoothstep(4.86,6.99,d))*(1.-smoothstep(3.,4.39,abs(rel.y)));
    opacity=descent.w*glass(p)*held*(.24+.29*seed.w);
    vec3 fall=vec3(descent.z*2.35,-speed,descent.z*.811);
    vec3 width=cross(fall,rel);
    width*=inversesqrt(max(.007,dot(width,width)));
    vec3 pos=p+width*VERTEX.x*(.00466+.0034*d)-VERTEX.y*fall*(.012+.014*seed.w);
    tint=mix(vec3(.69,.88,.91),vec3(1.,.934,.749),seed.x*.66);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment() {
    vec2 v=UV*2.-1.;
    ALBEDO=tint;
    ALPHA=opacity*max(.0,1.-dot(v,v))*(.77+.28*v.y);
}
