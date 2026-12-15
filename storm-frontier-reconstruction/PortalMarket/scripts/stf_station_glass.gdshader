shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
    float rim=1.-abs(dot(NORMAL,VIEW));
    vec2 inset=min(UV,vec2(1.)-UV);
    float seal=1.-smoothstep(.0,.024,min(inset.x,inset.y));
    ALBEDO=mix(vec3(.217,.531,.602),vec3(.732,.896,.964),rim+seal*.3);
    ALPHA=.062+.17*rim*rim+.107*seal;
}
