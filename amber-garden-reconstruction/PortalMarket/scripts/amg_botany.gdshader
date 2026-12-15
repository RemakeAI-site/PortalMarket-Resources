shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// Opaque dual-sided panels. Encoded ink in COLOR.a, not an opacity value.
// Grained bole, midrib veins, folded corolla, & wax share one mipmapped map.
uniform sampler2D pigment : filter_linear_mipmap,repeat_enable;
uniform float wind : hint_range(0.0,1.0) = 0.43;
uniform float rain : hint_range(0.0,1.0) = 0.21;
uniform bool fine = true;
uniform float dusk : hint_range(0.0,1.0) = 0.0;
varying float pulse;
varying float facing;

void vertex() {
    float type=floor(COLOR.a*15.0+0.5);
    vec3 core=MODEL_MATRIX[3].xyz;
    float phase=dot(core,vec3(0.743,0.219,1.11));
    float clock=TIME;
    pulse=0.5+0.5*sin(phase+clock*0.68);
    float t=clamp(UV.y,0.,1.);
    float flex=t*t;
    vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float wave=sin(phase+1.23*clock+wp.z*.64)+.52*cos(2.07*clock+.77*wp.y+wp.x);
    if(type==2. || type==3. || type==7. || type==8. || type==10. || type==11.) {
        float support=(type==11.)?.015:.009;
        VERTEX.y+=wave*wind*support*flex;
        VERTEX.xz+=vec2(.73,.41)*support*flex*wind*wave;
        // The moon corollas unfurl along their actual sculpted midribs.
        // This is a local visual response: no changes to the store clock.
        if (type==10.) {
            float open=clamp(.19+.26*pulse+.52*dusk,0.,1.);
            VERTEX.xz*=1.0-.44*flex*(1.0-open);
            VERTEX.y+=.129*flex*(1.0-open);
        }
    }
    facing=clamp((MODEL_NORMAL_MATRIX*NORMAL).y*.5+.5,0.,1.);
}

void fragment() {
    float type=floor(COLOR.a*15.0+0.5);
    vec4 ink=texture(pigment,UV);
    vec3 base=COLOR.rgb;
    float polish=.32;
    float shine=.032;
    float tint=1.;
    float t=clamp(UV.y,.0,1.);
    float v=abs(UV.x*2.-1.);
    float rim=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
    float edge=rim*rim;
    float wet=rain*(.38+.58*facing);
    if (type==0.) {
        // The main bole has hand-unwrapped winding UVs; split ribs carry
        // their own density, so the fibres curve with the forks.
        float grain=ink.r;
        if(fine){
            vec4 fleck=texture(pigment,UV*vec2(4.4,6.08)+vec2(.23,.41));
            grain=grain*.77+.23*fleck.r;
            float b=texture(pigment,UV+vec2(.006,0.)).r-ink.r;
            // Small relief from both UV directions without a tangent map.
            vec3 along=dFdx(VERTEX)*dFdy(UV.y)-dFdy(VERTEX)*dFdx(UV.y);
            NORMAL=normalize(NORMAL+along*(b*.39/max(length(along),.000001)));
        }
        base*=.53+.89*grain;
        base=mix(base,vec3(.29,.375,.145),smoothstep(.59,.87,ink.a)*facing*facing*.72);
        polish=.14+grain*.19;
        shine=.037;
    } else if(type==1. || type==6.) {
        base*=.76+.38*ink.r+.083*ink.a;
        polish=.37+.12*wet;
    } else if(type==2. || type==7. || type==11.) {
        // Leaf veins follow the local rib, not triplanar projections.
        base*=.699+.587*ink.g;
        base+=vec3(.115,.109,.032)*smoothstep(.574,.9,ink.g);
        base*=.928+.123*t;
        if(type==7.) {
            base+=vec3(.12,.25,.19)*edge;
            base+=vec3(.08,.15,.13)*smoothstep(.65,.97,ink.a);
        }
        shine=(type==7.?.149:.08)+.083*edge+.059*t;
        polish=(type==7.?.66:.265)+.189*ink.a;
    } else if(type==3. || type==8. || type==10.) {
        base*=.618+.583*ink.b;
        // A warm live rib and a narrow blush running inwards from the lip.
        // Leave headroom for the amber sun on light-facing corollas.
        float fold=1.-smoothstep(.0,.049,v);
        float hairs=smoothstep(.56,.82,ink.b)*(1.-smoothstep(.76,.97,t));
        base*=mix(vec3(1.),vec3(1.,.51,.49),fold*.74+hairs*.28);
        base=pow(max(base,vec3(.001)), vec3(1.205));
        tint=.787;
        base=mix(base,vec3(.98,.75,.49),.141*smoothstep(.83,1.,v));
        // Transmitted colour at thin petal rims. No screen grab or overdraw.
        shine=.113+.055*t+.056*edge;
        if(type==8.)shine+=.093*pulse;
        if(type==10.)shine+=.125*dusk;
        polish=.24+.174*ink.a;
    } else if(type==4.) {
        base*=.89+.19*ink.a;
        tint=.823;
        shine=.46+.167*pulse+.14*edge;
        polish=.726;
    } else {
        base*=.79+.41*ink.b;
        shine=.074+.075*edge;
        polish=.495+.149*ink.a;
    }
    ROUGHNESS=clamp(1.-polish-.16*wet,.175,.94);
    SPECULAR=.128+.22*polish+.092*wet;
    vec3 rgb=clamp(base*(1.-.086*wet),vec3(.009),vec3(.996));
    vec3 glow=rgb*shine;
    ALBEDO=OUTPUT_IS_SRGB?rgb*tint:pow(rgb*tint,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?glow:pow(glow,vec3(2.2));
}

