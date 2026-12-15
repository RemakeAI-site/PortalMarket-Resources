// Amber Garden · fixed variant / regenerate via author/bind.py.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float wetness = .2;
uniform bool fine = true;
varying vec3 world_p;

// Microrelief, pigment and a fourth finish-specific mask, always data (not sRGB).
uniform sampler2D garden_grain : repeat_enable, filter_linear_mipmap;
uniform int garden_q = 2;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 b=min(UV,vec2(1.)-UV);
    vec2 scale=world_p.xz*.388+world_p.y*vec2(.69,.243);
    vec2 grain=texture(patina,scale).rg;
    float rim=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
    float cut=1.-smoothstep(.008,.045,min(b.x,b.y));
    float scrape=1.-smoothstep(.021,.068,abs(UV.x+.48*UV.y-.85));
    float line=scrape+.59*(1.-smoothstep(.006,.018,abs(UV.x+.48*UV.y-.759)));
    float dew=wetness*smoothstep(.736,.982,grain.x);
    vec3 light=mix(COLOR.rgb,vec3(.96,.979,.896),.22*grain.y+.51*line+.18*cut);
    float amount=.096+.248*rim*rim+.089*line+.08*cut+.078*dew+.041*grain.y;

    if(garden_q>0){
        vec4 bead=texture(garden_grain,vec2(.85*(world_p.x-.73*world_p.z),world_p.y*1.06));
        amount+=wetness*clamp((bead.g-.5)*.481+.094*bead.a,-.034,.095);
        light+=vec3(-.052,.032,.024)*(bead.b-.41);
    }
    if(!OUTPUT_IS_SRGB)light=pow(max(light,vec3(0.)),vec3(2.2));
    ALBEDO=light;
    ALPHA=amount*(fine?1.:.77);
}
