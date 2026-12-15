shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
/// Two outward-facing tapered shells, independent of screen/depth textures.
/// Grazing angles are feathered instead of layering crossed transparent quads.
uniform float power=0.;
uniform float reach=1.;
varying float path;
void vertex(){
    path=abs(VERTEX.z);
}
void fragment(){
    float profile=clamp(dot(NORMAL,VIEW),.0,1.);
    float signal=profile*(.58+.42*profile);
    float start=smoothstep(.755,1.174,path);
    float end=1.-smoothstep(.9,reach*(19.8+power*21.4),path);
    float near_eye=smoothstep(.15,1.8,length(VERTEX));
    ALBEDO=mix(vec3(1.,.823,.469),vec3(1.,.926,.746),profile*.77);
    ALPHA=signal*start*end*near_eye*(.226+.177*power);
}
