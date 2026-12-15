shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Meter-space brushing and temperature aura. The light pools belong to their
// fittings and do not spend shadow/light slots from the surrounding glacier.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform int tier = 1;
uniform float open_amount = 0.;
uniform float depleted = 0.;
varying vec3 site;
varying vec2 sheet;
varying vec3 pigment;
varying float alloy;
varying float inner;
varying float upper;
varying vec3 bounced;

float falloff(vec3 a) { return 1.0 / (1.0+dot(a,a)); }
void vertex() {
    pigment=vec3(UV,UV2.x);
    alloy=UV2.y;
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=abs(NORMAL);
    sheet=n.y>max(n.x,n.z) ? VERTEX.xz : (n.z>n.x ? VERTEX.xy : VERTEX.zy);
    vec3 b=vec3(abs(site.x),site.y,site.z);
    upper=smoothstep(.42,.95,NORMAL.y);
    inner=(1.-smoothstep(5.41,5.84,b.x))*(1.-smoothstep(-16.15,-15.60,b.z))*
        (1.-smoothstep(5.25,6.70,b.y))*smoothstep(-28.14,-27.64,b.z);
    float gallery=falloff((b-vec3(3.20,3.8,-23.50))*vec3(1.,.6,.47));
    float specimen=falloff((b-vec3(2.65,1.35,-20.56))*vec3(1.43,1.20,1.61));
    float warm=falloff((b-vec3(1.42,2.38,-15.42))*vec3(1.40,.63,1.42));
    float loom=falloff((b-vec3(.0,2.45,-22.79))*vec3(.70,.40,.73));
    float vault=falloff((b-vec3(1.88,1.64,-26.85))*vec3(.87,.75,1.02));
    bounced=vec3(.56,.26,.073)*(gallery+warm+vault)+
        vec3(.06,.43,.48)*specimen+vec3(.14,.28,.67)*loom;
}
void fragment() {
    vec4 chip=texture(patina,sheet*.67);
    float cast=chip.r;
    float rake=chip.g;
    if(tier>0) {
        vec2 broad=texture(patina,sheet*.194+vec2(.1,.57)).rg;
        cast=mix(cast,broad.r,.40);
        rake=.52*rake+.48*texture(patina,sheet*vec2(.24,2.88)).g;
    }
    vec3 ink=pigment;
    float edge=1.0-clamp(dot(NORMAL,VIEW),0.,1.);
    float rim=edge*edge;
    float steel=clamp(alloy,.015,.71);
    float rough=.70-steel*.53;
    vec3 glow=ink*(.055+.065*inner);
    if(alloy<.97){
        float bruise=smoothstep(.64,.92,cast+.30*(rake-.5));
        float shade=.68+.41*cast+.245*rake;
        ink=ink*shade;
        ink=mix(ink,vec3(.17,.43,.42),.34*steel*bruise);
        rough+=.36*(cast-.5)+.28*bruise;
        if(tier>0){
            float brush=sin(512.*sheet.y+3.1*cast+.25*sheet.x)*(1.-smoothstep(.76,3.00,fwidth(sheet.y)*512.));
            ink*=1.+.054*brush*(rake+.5)*smoothstep(.20,.75,steel);
        }
        // A broad bluish Fresnel edge, plus a little warm reflection.
        glow+=steel*(vec3(.09,.16,.22)*(.29+rim)+.13*ink);
        float dust=smoothstep(.59,.80,cast+rake*.23);
        float chill=(1.0-inner)*upper*dust;
        ink=mix(ink,vec3(.68,.81,.92),.54*chill);
        steel*=1.0-.65*chill;
    }else if(alloy<2.){
        float snow=smoothstep(1.69,1.95,alloy);
        steel=.05;
        float strata=sin(sheet.y*17.+3.8*cast+sheet.x*1.4);
        ink*=.865+.19*cast+.095*strata*(1.-snow)+.08*(rake-.5);
        ink+=vec3(.08,.14,.16)*rim;
        glow+=ink*(.07+.10*rim);
        rough=.32+.45*snow+.23*(cast-.5);
    }else{
        float k=alloy-2.;
        if(alloy>3.41){
            float stream=.5+.5*cos(site.y*2.7+TIME*1.3+site.x*.5);
            ink=mix(ink,vec3(.84,.72,.99),stream*.45);
            k=.65+.23*stream;
        }else if(alloy>3.13){
            ink=mix(vec3(1.,.60,.26),ink,open_amount);
            ink=mix(ink,vec3(.43,.69,.74),depleted);
            k=.83-.44*depleted;
        }else if(alloy>2.99){
            ink=mix(ink,vec3(.97,.87,.61),open_amount);
            k=.84-.53*depleted;
        }
        steel=.04;
        glow=ink*(k+rim*.075);
        ink*=.38;
        rough=.31;
    }
    // Local contact at the stairs, containment pods and shaft edge.
    vec3 q=vec3(abs(site.x),site.y,site.z);
    if(q.y<.14 && q.z < -15.44) {
        float chute=length((q.xz-vec2(2.65,-21.13))*vec2(.98,1.));
        float shelf=smoothstep(2.78,3.56,q.x)*smoothstep(-27.96,-26.01,q.z)*(1.-smoothstep(-18.27,-17.48,q.z));
        float toes=(1.-smoothstep(.49,1.23,chute))+.67*shelf;
        ink*=1.-.53*clamp(toes,0.,1.);
        glow+=.055*vec3(.17,.70,1.)*falloff((q-vec3(.0,.0,-22.68))*.68);
    }
    glow+=bounced*(.19+.83*ink);
    if(alloy<.97 && inner>.21){
        float copper=falloff((q-vec3(3.20,1.14,-20.56))*vec3(1.17,.77,1.03));
        float vault=falloff((q-vec3(1.43,1.73,-27.14))*vec3(.62,.67,1.08));
        float halo=falloff((q-vec3(.21,1.05,-22.72))*vec3(.74,.67,.91));
        float rimlight=(.04+.37*rim+.42*steel);
        glow+=inner*rimlight*(vec3(.09,.27,.39)*copper+vec3(.39,.21,.062)*vault+vec3(.144,.17,.51)*halo);
    }
    glow+=inner*vec3(.117,.046,.024)*(.15+ink);
    if(tier>1 && alloy<2.){
        vec3 pert=vec3(chip.ba-.5,0.);
        NORMAL=normalize(NORMAL+.065*(pert-NORMAL*dot(pert,NORMAL)));
    }
    if(!OUTPUT_IS_SRGB) {
        ink=pow(max(ink,vec3(.0)),vec3(2.2));
        glow=pow(max(glow,vec3(.0)),vec3(2.2));
    }
    ALBEDO=ink;
    METALLIC=steel;
    ROUGHNESS=clamp(rough,.15,.93);
    SPECULAR=.43;
    EMISSION=glow;
}
