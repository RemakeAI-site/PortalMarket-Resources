shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// Only bound on an active tap, within 5 metres and on the highest tier.
// No depth texture or mipmap generation. Keep horizontal refraction below
// two native pixels so stencil edges, hands and gauges stay intelligible.
uniform sampler2D backplate : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D windfield : repeat_enable, filter_linear_mipmap;
uniform float hot;
uniform float clock_s;
void fragment() {
    vec2 p=vec2(UV.x*.36,UV.y*.556+clock_s*.29);
    vec2 air=texture(windfield,p).rg-.5;
    vec2 cell=texture(windfield,p*2.46+vec2(.175,-clock_s*.203)).rg-.5;
    float radius=length(vec2((UV.x-.5)*1.12,UV.y-.54));
    float core=(1.-smoothstep(.11,.43,radius))*hot;
    vec2 lens=(air+.46*cell)*vec2(2.55,1.23);
    vec2 q=clamp(SCREEN_UV+core*lens/VIEWPORT_SIZE,vec2(.001),vec2(.999));
    ALBEDO=textureLod(backplate,q,.0).rgb+vec3(.061,.026,.002)*core;
    ALPHA=core*.87;
}
