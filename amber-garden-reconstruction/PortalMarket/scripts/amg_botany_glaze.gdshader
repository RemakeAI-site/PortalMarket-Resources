shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, blend_mix, depth_draw_never;
// A few local translucent membranes on the Moon Lily and Crystal Fern only.
// The broad structural leaves under them are opaque; no screen texture.
uniform sampler2D pigment : filter_linear_mipmap,repeat_enable;
uniform float wind : hint_range(0.0,1.0)=.43;
void vertex(){
    float phase=dot(MODEL_MATRIX[3].xyz,vec3(.56,.21,1.07));
    VERTEX.y+=.012*UV.y*UV.y*wind*sin(phase+TIME*1.17);
}
void fragment(){
    vec4 ink=texture(pigment,UV);
    float edge=pow(1.-abs(dot(NORMAL,VIEW)),2.);
    float vein=smoothstep(.62,.85,ink.g);
    vec3 t=clamp(COLOR.rgb+vec3(.24,.17,.12)*vein+vec3(.04,.19,.22)*edge,vec3(.01),vec3(.99));
    ALBEDO=OUTPUT_IS_SRGB?t:pow(t,vec3(2.2));
    ALPHA=clamp(.22+.39*edge+.26*vein,.2,.81);
    ROUGHNESS=.23;
    SPECULAR=.32;
    EMISSION=ALBEDO*.128;
}

