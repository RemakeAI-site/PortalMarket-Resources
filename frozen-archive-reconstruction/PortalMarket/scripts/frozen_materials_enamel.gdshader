shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Station groups use the baked authoring UVs (metres) and six existing
// COLOR.a finishes. Isolated dock and wayfinding props use the same set,
// but carry their powder colour and fabrication family on the material.
uniform sampler2D cast_tile : repeat_enable, filter_linear_mipmap;
uniform int tier = 1;
uniform int family = 0;
uniform vec3 enamel = vec3(.2,.3,.4);
varying vec3 site;
varying vec2 sheet;
varying vec3 along;
varying vec3 across;
varying float upward;
varying vec2 face;
varying float head;

void vertex() {
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=abs(NORMAL);
    bool top=n.y>max(n.x,n.z);
    vec3 u=(!top && n.x>n.z)?vec3(0.,0.,1.):vec3(1.,0.,0.);
    vec3 v=top?vec3(0.,0.,1.):vec3(0.,1.,0.);
    along=normalize(mat3(MODELVIEW_MATRIX)*u);
    across=normalize(mat3(MODELVIEW_MATRIX)*v);
    upward=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
    sheet=UV;
    if(family!=0) {
        vec3 p=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
        sheet=vec2(dot(u,p),dot(v,p))+MODEL_MATRIX[3].xz;
    }
    face=VERTEX.xy;
    head=n.z;
}

void fragment() {
    bool facility=family==0;
    float mode=facility?COLOR.a:0.;
    vec3 ink=facility?COLOR.rgb:enamel;
    bool larch=mode>.1 && mode<.3;
    bool zinc=(mode>.3 && mode<.5) || family==1 || family==2;
    bool copper=family==2 || (zinc && ink.r>ink.b+.15);
    bool rubber=facility && mode<.1 && ink.r<.095;
    bool powder=mode>.5 && mode<.7;
    bool frozen=mode>.7 && mode<.9;
    bool lamp=mode>.9;
    vec2 p=larch?sheet:mat2(vec2(.944,.33),vec2(-.33,.944))*sheet;
    vec4 chip=texture(cast_tile,p*(larch?vec2(2.21,.33):vec2(.904,.816)));
    vec4 fine=chip;
    if(tier>0) fine=texture(cast_tile,p*vec2(2.763,3.519)+vec2(.17,.53));
    float speck=fine.r-.49;
    float wear=chip.r-.49;
    float dry=clamp(.5+wear+.46*speck,0.,1.);
    float nick=smoothstep(.72,.98,chip.r+.22*speck);
    float hush=smoothstep(.02,.31,dry);
    float graze=1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.);
    float rim=graze*graze;
    float rise=smoothstep(.48,.92,upward);
    float rough=.48+.31*wear+.16*speck;
    float alloy=.108;
    float reflectance=.34;
    float bump=.39;
    vec3 bounce=vec3(.0);

    if(lamp) {
        // Preserve the amber/green indicator language without white clipping.
        bounce=ink*.775;
        ink*=.44;
        rough=.42;
        alloy=.012;
        bump=.0;
    } else if(powder) {
        // Old blown snow over the eaves; less gloss than white paint.
        ink*=.927+.18*wear+.097*speck;
        ink+=vec3(.018,.034,.042)*chip.a;
        bump=.63;
        rough=.895+.13*speck;
        alloy=.0;
        reflectance=.22;
        bounce=vec3(.018,.029,.041);
    } else if(frozen) {
        // Opaque port inserts under stress. Room and return portal must
        // never appear through these solid pieces on the web renderer.
        float veil=chip.a*smoothstep(.26,.65,dry);
        float sky=.26+.53*rim+.18*speck;
        ink=mix(ink*vec3(.64,.77,.91),vec3(.67,.87,.934),.47*veil+.32*sky);
        ink+=vec3(.035,.101,.114)*chip.a;
        rough=.21+.285*veil;
        alloy=.063;
        reflectance=.46;
        bounce=vec3(.049,.082,.101)*(.53+sky);
        bump=.18;
    } else if(larch) {
        float aa=1.-smoothstep(.006,.036,fwidth(p.x));
        float vein=p.x*131.+4.8*wear+sin(p.y*3.1+wear)*1.44;
        float fibres=sin(vein)+.36*sin(vein*1.52);
        ink*=.941+.415*wear+.091*speck+.071*fibres*aa;
        ink=mix(ink,vec3(.78,.51,.30),nick*.26);
        rough=.65+.23*wear;
        alloy=.024;
        bounce=ink*.087;
        bump=.535;
    } else if(family==5) {
        // Air-entrained concrete holding the signs in the snow.
        float pore=1.-smoothstep(.085,.24,dry);
        ink*=.87+.56*wear+.33*speck-.32*pore;
        ink=mix(ink,vec3(.65,.778,.82),rise*.41);
        rough=.845+.13*wear;
        alloy=.01;
        reflectance=.19;
        bump=.88;
    } else {
        ink*=.921+.275*wear+.101*speck;
        if(zinc) {
            alloy=copper?.56:.49;
            rough=(copper?.405:.36)+.21*wear+.165*speck;
            reflectance=.43;
            bump=.27;
            if(tier>0) {
                float aa=1.-smoothstep(.004,.016,fwidth(p.y));
                ink*=1.+.054*sin(p.y*369.+2.5*wear)*aa;
            }
            if(copper) {
                float green=1.-smoothstep(.055,.34,dry);
                ink=mix(ink,vec3(.132,.34,.33),green*.67);
                rough+=.21*green;
                alloy-=.29*green;
                bounce=vec3(.102,.058,.019)*(.61+rim);
            } else {
                bounce=vec3(.04,.071,.091)*(.55+rim);
            }
            ink=mix(ink,vec3(.67,.72,.74),nick*.255);
        } else if(rubber) {
            rough=.792+.23*speck;
            alloy=.016;
            reflectance=.235;
            bump=.16;
        } else {
            // Vitreous paint, its darker primer and points of exposed zinc.
            ink*=.936+.064*hush;
            ink=mix(ink,vec3(.393,.44,.459),nick*(family==3?.10:.42));
            alloy+=.24*nick;
            rough+=.095*nick;
            bounce=ink*.048;
        }

        // Coalescence is stronger on upper and windward surfaces and
        // almost absent on dry lining panels and the heated doorway.
        float foot=1.-smoothstep(.045,.395,site.y+.34*wear);
        float rime=clamp(rise*.64+.56*foot,0.,1.)*smoothstep(.3,.82,dry+.27*chip.a);
        if(facility) {
            vec2 wall=abs(site.xz-vec2(-15.,-1.4));
            float outside=max(smoothstep(5.43,5.84,wall.x),smoothstep(4.02,4.35,wall.y));
            rime*=outside*.72;
        }
        if(family==3 && head>.88) {
            // Channelled enamel route boards. Inset fasteners and the
            // cap only occupy the margins, away from both lines of type.
            vec2 d=(.5-abs(face))*vec2(1.66,.53);
            float edge=min(d.x,d.y);
            float rivet=length(d-vec2(.048,face.y>.0?.104:.043));
            float aa=clamp(fwidth(edge),.001,.008);
            float slot=1.-smoothstep(.002,.006+aa,abs(edge-.019));
            float point=1.-smoothstep(.008,.015+aa,rivet);
            ink*=1.-.39*slot;
            ink+=vec3(.12,.15,.166)*(1.-smoothstep(.0,.012,edge));
            ink=mix(ink,vec3(.76,.67,.49),point*.815);
            float lip=1.-smoothstep(.003,.025,(.5-face.y)*.53-.018*wear-.009*chip.a);
            rime=lip*.88;
            rough=.49+.18*speck;
        }
        ink=mix(ink,vec3(.70,.837,.902),rime*.72);
        alloy*=1.-rime*.875;
        rough=mix(rough,.824,.73*rime);
    }
    if(tier>0) {
        vec2 perturbation=chip.gb-.5;
        if(tier>1) perturbation+=(fine.gb-.5)*.51;
        vec3 wrinkle=along*perturbation.x+across*perturbation.y;
        NORMAL=normalize(NORMAL+bump*(wrinkle-dot(wrinkle,NORMAL)*NORMAL));
    }
    ink=clamp(ink,vec3(.003),vec3(.947));
    ALBEDO=OUTPUT_IS_SRGB?ink:pow(ink,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?bounce:pow(max(bounce,vec3(.0)),vec3(2.2));
    ROUGHNESS=clamp(rough,.17,.98);
    METALLIC=alloy;
    SPECULAR=reflectance;
}
