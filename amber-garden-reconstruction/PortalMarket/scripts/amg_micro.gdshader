shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
// Single opaque pass. Palette in sRGB; alpha is an ink code, never opacity.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float wind : hint_range(0.,1.) = .31;
uniform float damp : hint_range(0.,1.) = .045;
uniform bool fine = true;
uniform bool irrigation = false;
varying vec3 site;
varying float wet;
varying flat int ink;
void vertex() {
    ink=int(floor(15.*COLOR.a+.5));
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    bool covered=(site.x< -10.21 && site.x> -21.1 && site.z<3.80 && site.z> -5.48)
        || (site.x>10.9 && site.x<17.7 && site.z< -1.08 && site.z> -6.94+max(site.x-12.625,0.)*.5015);
    float open_air=covered?.0:1.;
    wet=damp*open_air;
    if (ink==3 || ink==4 || ink==6) {
        float clock=TIME;
        float phase=site.x*.836+site.z*1.72+site.y*.91;
        float wave=sin(clock*1.16+phase)+.42*cos(clock*2.15+1.62*phase);
        float flex=UV.y*UV.y*(ink==3?.019:.008);
        VERTEX.xz+=vec2(.73,.59)*wave*flex*(.07+.91*wind)*(.2+.8*open_air);
    }
}
void fragment() {
    vec3 n=dot(NORMAL,VIEW)<.0?-NORMAL:NORMAL;
    vec3 base=COLOR.rgb;
    float rim=1.-clamp(dot(n,VIEW),0.,1.);
    float polish=.16, shine=.049, metal=0.;
    vec2 sample_at=site.xz*1.89+vec2(.39,.73)*site.y;
    vec3 grain_rgb=texture(grain,sample_at).rgb;
    float grit=grain_rgb.r*.64+grain_rgb.b*.36;
    // The compressed work surface and the deep blue-green ravine peat.
    if (ink<=2) {
        base*=.69+.51*grit-.087*grain_rgb.g;
        if (ink==1) {
            polish=.38+.21*grit;
            base=mix(base,vec3(.18,.295,.212),.21);
        } else if (ink==2) {
            base+=vec3(.089,.093,.017)*smoothstep(.42,.86,grit);
            shine=.092;
        } else polish=.24;
    } else if (ink<=6) {
        // The arc and fold live in the geometry. Veins follow the rib,
        // varying from a dry detached petal to an upright waxy new leaf.
        float run=abs(UV.x*2.-1.);
        float rib=1.-smoothstep(.022,.100,run);
        float tip=smoothstep(.72,1.,UV.y);
        float etch=0.;
        if (fine && ink!=3) {
            float s=UV.y*(ink==6?4.7:6.23)-run*(.78+.22*UV.y);
            float bar=abs(fract(s)-.5);
            etch=smoothstep(.4,.487,bar)*(1.-run)*smoothstep(.1,.41,UV.y);
        }
        base*=.803+.232*grit+.146*rib+.159*etch+.029*tip;
        polish=ink==5?.16:.314;
        shine=(ink==5?.031:.123)+.073*rim;
        if (ink==6) base*=vec3(1.,.86+.119*run,.88+.096*run);
    } else if (ink==7) {
        base*=.69+.381*grain_rgb.b+.16*grit;
        polish=.24;
    } else if (ink==8 || ink==13) {
        // Naturally small honey beads and ribbed shells, never a highlight disk.
        float spiral=.5+.5*cos(UV.y*42.+UV.x*6.28);
        base*=.86+.107*grit+.106*spiral;
        polish=.61;
        shine=.124+.127*rim*rim;
        if (ink==13) shine=.088;
    } else if (ink==9) {
        float gill=.5+.5*cos(UV.x*31.416+.837*UV.y);
        base*=.817+.16*gill+.111*grit;
        polish=.39;
        shine=.211;
    } else if (ink==11 || ink==12) {
        base*=.829+.233*grit;
        metal=ink==11?.34:.035;
        polish=.51;
        shine=.196;
    } else if (ink==15) {
        float running=irrigation?sin(11.*UV.y-4.*TIME)*.5+.5:0.;
        base=mix(base,vec3(.51,.89,.73),running*.42);
        polish=.53;
        shine=.144+.213*running;
    } else {
        base*=.811+.27*grit;
        polish=.34;
    }
    vec3 dye=pow(clamp(base*(1.-.142*wet),vec3(.015),vec3(.98)),vec3(1.34));
    vec3 glow=dye*shine;
    ALBEDO=OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?glow:pow(glow,vec3(2.2));
    NORMAL=n;
    ROUGHNESS=clamp(1.-polish-.162*wet,.211,.951);
    SPECULAR=.148+.248*polish+.072*wet;
    METALLIC=metal;
}
