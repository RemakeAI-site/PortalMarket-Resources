shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://scripts/sun_materials_relief.gdshaderinc"
// ID7 W08. Surface extension for lighthouse_finish, preserving W1 coordinate and signal channels.
/// A single opaque material across the masonry, painted steel and teak.
/// UV/UV2 carry authored pigment + finish family. Sampling in local metres
/// keeps the close surface scale the same on tapered courses and curved work.
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform int tier = 1;
uniform float power = 0.0;
varying vec3 pigment;
varying vec2 uv_m;
varying vec3 local;
varying float kind;
varying vec3 ambient;
float pool(vec3 v) {return 1.0/(1.0+dot(v,v));}
void vertex(){
    local=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-vec3(-17.75,0.0,-0.85);
    vec3 n=abs(NORMAL);
    vec2 planar=(n.y>max(n.x,n.z))?VERTEX.xz:(n.x>n.z?VERTEX.zy:VERTEX.xy);
    uv_m=planar;
    kind=UV2.y;
    pigment=vec3(UV,UV2.x);
    float lamp=pool((local-vec3(0.0,12.32,0.0))*vec3(1.5,1.26,1.5));
    float hall=pool((local-vec3(0.0,1.57,1.04))*vec3(1.2,1.36,1.12));
    vec3 pair=vec3(abs(local.x),local.yz);
    float door=pool((pair-vec3(1.95,1.99,1.91))*vec3(2.9,1.8,2.62));
    ambient=vec3(1.0,.54,.172)*(door*.274+hall*.213+lamp*(.456+.346*power));
}
void fragment(){
    vec4 pat=texture(relief,uv_m*.716);
    vec3 ink=pigment;
    vec3 score=texture(carving,uv_m*vec2(.476,1.214)).rgb;
    float chased=0.;
    float pore=score.b-.507;
    float close=1.-smoothstep(.008,.041,max(fwidth(uv_m.x),fwidth(uv_m.y)));
    float soft=pat.r;
    float fibre=pat.g;
    float metallic=.018;
    float rough=.75;
    float bump=.068;
    vec3 glow=vec3(0.);
    float edge=1.0-clamp(dot(NORMAL,VIEW),0.,1.);
    float rim=edge*edge;
    if(kind<1.){
        // Verdigris in the lee, burnished rail tops and warm edge wear.
        float oxide=smoothstep(.584,.827,soft+.31*(fibre-.51)+.57*pore);
        float dust=smoothstep(.62,.88,score.g+.26*(fibre-.5));
        float rub=clamp(.34+dust-.65*oxide,0.,1.);
        float brass=smoothstep(.16,.37,ink.r-ink.b);
        vec3 stain=mix(vec3(.45,.246,.131),vec3(.137,.418,.349),brass);
        float scratch=smoothstep(.804,.934,fibre);
        ink=mix(ink,stain,oxide*.99*kind);
        // A polished rail head is warmer than the return. Carbon steel
        // carries rust in low points rather than copper's green verdigris.
        ink+=vec3(.138,.106,.055)*rub*brass;
        ink*=.765+.361*soft+.15*fibre;
        ink+=scratch*vec3(.13,.112,.08)*kind;
        metallic=kind*(1.-.46*oxide);
        rough=.58-.373*kind+.16*(soft-.5)+.176*oxide-.145*scratch;
        glow=vec3(.18,.219,.24)*(.23+.85*rim)*metallic;
        metallic+=.098*brass*rub;
        rough-=.066*rub;
        glow+=vec3(.148,.099,.044)*brass*(.17+.83*rim)*rub;
        chased=.00079*(pore+.22*dust-.44*oxide);
        bump=.088;
    }else if(kind<1.3){
        float grain=fibre;
        if(tier>0)grain=.58*fibre+.42*texture(relief,uv_m*vec2(.481,1.54)+.1).g;
        float open=smoothstep(.22,.765,grain);
        ink*=.632+.584*grain+.161*soft;
        ink+=vec3(.167,.115,.052)*smoothstep(.761,.886,grain);
        if(kind<1.1){
            float hemp=cos(uv_m.x*209.+uv_m.y*157.)*close;
            ink*=1.+.177*hemp;
            chased=.0005*hemp;
        }else{
            float check=.86*(score.r-.541)+.147*(score.g-.5);
            ink*=1.+check;
            chased=.00322*check;
        }
        rough=.73-.219*open;
        bump=.157;
    }else if(kind<2.){
        // Sand-filled joints and an irregular mineral tide mark at the foot.
        float stain=soft;
        if(tier>0){
            vec2 low=texture(relief,uv_m*vec2(.31,.207)+.371).rg;
            stain=.61*soft+.39*low.r;
            ink*=.875+.248*low.g;
        }
        float pit=smoothstep(.161,.34,soft);
        float foot=1.-smoothstep(.162,1.23,local.y+.6*(stain-.5));
        float seaward=smoothstep(1.78,2.21,length(local.xz));
        float chalk=smoothstep(.617,.842,stain);
        ink*=.695+.519*stain+.072*pit;
        ink=mix(ink,vec3(.78,.776,.63),chalk*.364);
        ink=mix(ink,vec3(.144,.281,.239),seaward*foot*(.684-.53*soft));
        // Preserve joint lines on the distant simplified skin without
        // drawing the four returns of every individual dressed block.
        if(kind>1.62){
            vec2 cuts=vec2(atan(local.x,local.z)*4.456338,local.y*2.5);
            vec2 width=clamp(fwidth(cuts),vec2(.027),vec2(.22));
            vec2 seam=abs(fract(cuts+.5)-.5);
            vec2 dash=1.-smoothstep(vec2(.007),width,seam);
            ink*=1.-.262*max(dash.x,dash.y);
        }
        float tide=soak_at(local.y,score.b)*seaward;
        float foam=brine_at(local.y,stain,score.g)*seaward;
        ink*=1.+.39*pore;
        ink=mix(ink,vec3(.789,.813,.708),foam*.39);
        ink*=1.-.178*tide;
        chased=.00321*(.82*pore+.38*(stain-.5)-.29*(1.-pit));
        rough=.851+.215*(soft-.5)-foot*.128-.195*tide;
        bump=.184;
    }else if(kind<3.){
        float hot=.78;
        if(kind>2.44){
            ink=mix(vec3(.976,.46,.122),ink,power);
            hot=.882+.36*power;
        }else if(kind>2.18){
            ink=mix(ink,vec3(1.0,.625,.174),.176+.27*rim);
            hot=(kind>2.3?.988:.705)+.33*power;
        }
        glow=ink*hot;
        ink*=.272;
        rough=.196;
        bump=.0;
    }else{
        if(kind>3.05){
            rough=.181;
            metallic=.151;
            glow=ink*(.204+.278*rim);
            ink*=.738;
        }else{
            ink*=.812+.348*soft;
            rough=.78;
        }
        bump=.03;
    }
    if(local.y>10.4 && length(local.xz)>1.79 && kind<2.){
        float rain=wash_state.y*(.29+.46*soft);
        ink*=1.-.214*rain;
        rough=mix(rough,.251,rain);
    }
    if(tier>0){
        // The old gradient was in fixed camera space. Use the actual UV
        // slope so the keeper's moving brass does not acquire sliding bumps.
        NORMAL=etched_normal(VERTEX,NORMAL,close*(chased+.0074*bump*(soft-.5)));
    }
    glow+=ambient*(.118+.34*ink+metallic*.387)+ink*(.067+.032*metallic);
    ALBEDO=clamp(ink,vec3(.0),vec3(.99));
    METALLIC=metallic;
    ROUGHNESS=clamp(rough,.145,.992);
    EMISSION=glow;
}
