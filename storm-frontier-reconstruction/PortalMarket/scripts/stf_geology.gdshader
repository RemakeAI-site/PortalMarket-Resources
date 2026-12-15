shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Grain: RG signed stone gradient, B pigment & cracks, A iron/spray deposits.
// COLOR.a selects an opaque material. No transparency or screen sampling.
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float wetness : hint_range(0.0,1.0) = 0.57;
uniform bool distant = false;
uniform bool fine = true;
varying vec3 wp;
varying vec3 wn;

void vertex() {
    wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 n=normalize(wn);
    float slot=COLOR.a;
    float mineral=step(.13,slot)*(1.-step(.435,slot));
    float warm=step(.43,slot)*(1.-step(.59,slot));
    float leaf=step(.61,slot);
    float ore=clamp(mineral+warm+leaf,0.,1.);
    float light=mineral*smoothstep(.22,.31,slot);
    vec3 albedo=COLOR.rgb;
    float wet=wetness*(.7+.3*max(n.y,0.));
    float sheen=wet;
    if (!distant) {
        vec3 p=wp*.415;
        // The grain follows the same tilted contact on the soffit, shoulders
        // and fractured crest. No cylindrical seams or stretched planar caps.
        p.y+=dot(p.xz,vec2(.127,-.043));
        vec3 w=abs(n);
        w*=w; w*=w;
        w/=max(.001,w.x+w.y+w.z);
        vec4 px=texture(grain,p.zy);
        vec4 py=texture(grain,p.xz);
        vec4 pz=texture(grain,p.xy);
        vec4 bed=px*w.x+py*w.y+pz*w.z;
        vec3 grad=vec3(0.,px.g-.5,px.r-.5)*w.x+
                  vec3(py.r-.5,0.,py.g-.5)*w.y+
                  vec3(pz.r-.5,pz.g-.5,0.)*w.z;
        vec2 face=vec2(dot(p,vec3(.513,.211,.786)),dot(p,vec3(.72,.814,-.324)));
        vec4 fine_grit=bed;
        if (fine) {
            fine_grit=texture(grain,face*5.7+bed.a*.061);
            grad+=(fine_grit.rgr-.5)*.24;
            vec3 normal_delta=(grad-dot(grad,n)*n)*(.4-.28*ore);
            NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*normal_delta);
        }
        float grit=bed.b-.5;
        float strata=1.-smoothstep(.012,.065,abs(fract(p.y*2.7+.27*bed.b+.08*bed.a)-.5));
        float dry=clamp(bed.a*1.12-.12,.0,.87);
        float sky=clamp(.17+.85*n.y,.0,1.);
        float flake=smoothstep(.56,.87,fine_grit.b)*dry;
        float salt=smoothstep(.64,.94,bed.b+fine_grit.a*.27);
        float sparkle=smoothstep(.52,.9,bed.a)*(.28+.72*fine_grit.a);
        vec3 basalt=albedo*(.91+.61*grit+.32*(fine_grit.b-.47));
        basalt+=vec3(.10,.061,.027)*dry+vec3(.13,.118,.074)*flake;
        basalt+=vec3(.062,.07,.094)*sparkle+vec3(.055,.058,.061)*salt;
        basalt*=1.-strata*.19*(1.-sky)*(1.-smoothstep(.021,.11,fwidth(p.y)));
        sheen=clamp(wet*(1.12+.53*grit)-.21*dry,0.,1.);
        albedo=mix(basalt,albedo*(1.+.2*grit),ore);
    } else {
        // A vertex-shaded silhouette at horizon scale. Cloud cover belongs
        // to the world actor, not an extra fog billboard around every island.
        float cut=smoothstep(-13.,6.,wp.y);
        vec2 face=vec2(dot(wp,vec3(.174,.032,.093)),wp.y*.21);
        float veins=texture(grain,face).b-.5;
        albedo*=1.+veins*.51;
        albedo*=(.73+.27*cut)*(.93+.15*max(n.y,0.));
    }
    albedo*=1.-.19*sheen*(1.-ore);
    albedo*=1.-.19*mineral;
    // Cold pale core, translucent-looking facets, but opaque depth everywhere.
    float rim=pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),2.);
    albedo+=vec3(.16,.18,.22)*rim*mineral;
    float phase=.52+.48*sin(.89*TIME+dot(wp,vec3(.61,-1.23,.39)));
    // Slow and tightly localised on glass strike channels. Distinct from
    // weather flashes: this is a low contrast pulse, never a global light.
    float strike=step(.351,slot)*mineral;
    float run=pow(max(phase,0.),4.);
    vec3 radiance=COLOR.rgb*(.055*mineral+light*(.30+.17*phase+strike*(.10*run-.085)));
    ROUGHNESS=clamp(.87-.46*sheen-.25*mineral-.12*warm+.08*leaf,.19,.95);
    SPECULAR=.20+.151*sheen+.113*mineral;
    METALLIC=.51*warm+.078*mineral;
    albedo=clamp(albedo,vec3(.018),vec3(.99));
    ALBEDO=OUTPUT_IS_SRGB?albedo:pow(albedo,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?radiance:pow(radiance,vec3(2.2));
}
