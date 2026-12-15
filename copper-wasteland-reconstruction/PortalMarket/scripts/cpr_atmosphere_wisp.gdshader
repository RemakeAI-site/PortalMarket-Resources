shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// Lower-tier appearance: short, wind-torn thermal filaments, no backbuffer.
uniform sampler2D windfield : repeat_enable, filter_linear_mipmap;
uniform float hot;
uniform float clock_s;
void fragment() {
    vec2 p=vec2(UV.x*.37,UV.y*.501+clock_s*.249);
    vec2 air=texture(windfield,p).rg;
    float r=length(vec2((UV.x-.5)*1.12,UV.y-.55));
    float wave=1.-smoothstep(.022,.316,abs(air.r+.23*air.g-.684));
    ALBEDO=vec3(1.,.686,.362);
    ALPHA=hot*(1.-smoothstep(.041,.417,r))*wave*.098;
}
