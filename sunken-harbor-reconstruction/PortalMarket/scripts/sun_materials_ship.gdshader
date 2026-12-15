shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://scripts/sun_materials_relief.gdshaderinc"
// Role 08. Dedicated continuation of sun_fleet.gd, original ID7 geometry and signal ABI.
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform sampler2D heraldry : filter_linear_mipmap, repeat_disable;
uniform float breeze = .47;
uniform float level = -.418;
uniform bool fine = true;
varying vec3 point;
varying vec3 site;
varying float ceiling;
void vertex() {
    point=VERTEX;
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    ceiling=(MODEL_NORMAL_MATRIX*NORMAL).y;
    if(UV2.y>.0001) {
        // Hems and sheets share a field but only move between fixed stays.
        float theta=point.x*1.62+point.z*1.03+TIME*(1.34+breeze);
        float wave=sin(theta+1.64*point.y)+.28*sin(-2.41*theta+4.38*point.y);
        float amplitude=UV2.y*(.42+breeze)*wave;
        VERTEX+=vec3(-.43,.21,.81)*amplitude;
    }
}

void fragment() {
    float type=floor(UV2.x+.5);
    vec3 col=COLOR.rgb;
    vec3 shade=texture(wear,point.xz*.35+point.y*vec2(.28,.72)).rgb;
    float patina=smoothstep(.48,.84,shade.g);
    float rim=1.-abs(dot(NORMAL,VIEW)); rim*=rim;
    float metal=.015, rough=.66, glow=.215;
    float relief=0.;
    vec3 glint=vec3(0.);
    float above=site.y;
    // Hold walls are protected from rain; boards on the open foredeck are not.
    bool sheltered=site.z< -2.22 && site.z> -7.10 && site.y<3.24 && abs(site.x-17.5)<1.92;
    float shower=sheltered?0.:wash_state.y;
    float damp=soak_at(above,shade.g);
    float runoff=0.;
    float scratch=0.;
    float cut=1.-smoothstep(.45,1.9,fwidth(point.y)*74.);
    if(type==0. || type==7.) {
        // Each clinker plank runs longitudinally. Y spans one course; its
        // milled thickness varies. Shift rows in local, not wave/world space.
        vec2 g=UV;
        if(type==7.)g.y*=.243;
        vec3 grain=texture(wear,g*vec2(.55,1.54)).rgb;
        vec2 cut_uv=g*vec2(.394,1.331);
        if(type==7.){
            cut_uv.x+=.58*point.y+.23*point.x;
            cut_uv.y+=.123*point.y+.086*point.x;
        }
        vec3 check=texture(carving,cut_uv).rgb;
        float curl=.838*(check.r-.541)+.35*(grain.r-.51)+.145*(check.g-.5);
        float fracture=1.-smoothstep(.14,.332,check.r);
        runoff=.52*check.g+.48*shade.g;
        col*=1.+curl-.132*fracture;
        float salt=smoothstep(.617,.898,runoff+.171*(check.b-.5));
        col=mix(col,vec3(.795,.736,.612),.287*salt);
        relief=.0035*(curl-.14*fracture);
        rough=.67+.222*(grain.g-.51)-.133*curl;
        if(type==7.) {
            float edge=min(UV.y,1.-UV.y);
            float px=clamp(fwidth(UV.y),.003,.18);
            float bevel=smoothstep(.0,.069,edge+.2*px);
            float dark=1.-bevel;
            col*=mix(.34,1.,bevel);
            col+=vec3(.091,.067,.045)*(1.-smoothstep(.0,.023,abs(edge-.063)+.31*px));
            relief-=dark*.003;
            float u=fract(UV.x*.41);
            if(point.y>1.03 && point.y<1.068 && abs(ceiling)>.61) {
                vec2 nail=vec2(min(u,1.-u)*2.44-.067,(abs(UV.y-.5)-.262)*.214);
                float d=length(nail);
                float antialias=clamp(fwidth(d)*.48,.001,.017);
                float fade=1.-smoothstep(.028,.088,length(fwidth(UV)));
                col*=1.-(1.-smoothstep(.0,.012,min(u,1.-u)*2.44))*.73*fade;
                col=mix(col,vec3(.18,.1,.066),fade*(1.-smoothstep(.014-antialias,.014+antialias,d)));
                col=mix(col,vec3(.79,.51,.30),fade*(1.-smoothstep(.009-antialias,.009+antialias,d)));
            }
        }
    } else if(type==1. || type==3.) {
        vec3 signs=texture(carving,UV*vec2(.58,1.61)).rgb;
        float copper=smoothstep(.08,.231,col.r-col.b);
        vec3 oxide=mix(vec3(.481,.189,.086),vec3(.133,.394,.335),copper);
        float tarnish=smoothstep(.52,.79,.56*shade.g+.44*signs.b);
        scratch=smoothstep(.76,.951,signs.g+.14*shade.b)*cut;
        metal=type==1.?.553-.22*tarnish:.112;
        rough=.225+.229*shade.b+.19*tarnish-.079*scratch;
        if(type==1.)col=mix(col,oxide,.67*tarnish);
        col*=.78+.43*shade.b;
        glow=.284;
        glint=vec3(.139,.184,.207)*rim+vec3(.134,.096,.073)*scratch;
        relief=.00093*(signs.b-.5+.44*scratch);
        if(type==3. && col.b>col.r+.07){
            glint+=vec3(.035,.09,.104)*(rim+.33);
            rough=.183+.066*signs.b;
        }
    } else if(type==2. || type==12.) {
        rough=.39+.39*shade.b;
        col*=.83+.33*shade.r;
    } else if(type==4. || type==11.) {
        glow=type==4.?.94:1.12;
        rough=.23;
        glint=col*(.14+.20*rim);
    } else if(type==6.) {
        rough=.8;
        float phase=dot(point,vec3(129.,127.,98.));
        float braid=sin(phase);
        float twist=sin(dot(point,vec3(251.,-147.,193.))+braid);
        float ply=1.-smoothstep(1.,3.72,fwidth(phase));
        float hemp=ply*(.181*braid+.086*twist);
        col*=.851+.24*shade.r+hemp;
        relief=.0023*hemp;
    } else if(type==8. || type==5. || type==9.) {
        if(type!=5.)col=texture(heraldry,UV).rgb;
        if(type!=9.) {
            vec2 cloth=type==8.?UV*vec2(1.35,2.02):UV;
            vec2 thread=cloth*vec2(111.,82.);
            vec3 weave=texture(carving,cloth*vec2(1.98,4.22)).rgb;
            float mip=1.-smoothstep(.161,.51,max(fwidth(thread.x),fwidth(thread.y)));
            float tow=cos(6.283*thread.x)*cos(6.283*thread.y)*mip;
            float join=abs(fract(13.*cloth.x+.5)-.5);
            float dart=(1.-smoothstep(.004,.056,join))*(1.-smoothstep(.004,.023,fwidth(cloth.x)));
            float dust=smoothstep(.584,.916,.51*shade.g+.49*weave.g);
            col*=.787+.284*shade.g+.144*weave.b+.088*tow-.16*dart;
            col=mix(col,vec3(.902,.807,.683),.315*dust);
            relief=.00071*tow-.0019*dart;
            rough=.841-.13*shower;
            glow=.30;
        } else {
            // Captain's chart, cargo marks and lettering stay legible.
            rough=.55;
            col*=.93+.134*shade.b;
            glow=.45;
        }
    } else {
        // Reef growth on wreck ribs: pale coral lip, red polyp pores,
        // wet kelp grazing light; no disconnected strand gloss.
        float pore=texture(carving,(point.xz+point.y*vec2(.35,.83))*2.4).b;
        float coral=smoothstep(.065,.34,col.r-col.g);
        col*=.667+.47*shade.r+.188*pore;
        glint=mix(vec3(.018,.099,.069),vec3(.189,.089,.041),coral)*rim;
        rough=.451+.214*coral+.19*(pore-.5);
        relief=.00159*(pore-.5);
    }
    if(type<4. || type==6. || type==7.) {
        float rain=shower*(.23+.77*smoothstep(.12,.86,ceiling));
        float film=max(damp,rain*(.5+.915*shade.g));
        rough*=1.-.456*film;
        col*=vec3(1.)-film*vec3(.31,.206,.137);
        if(type==0. || type==7.){
            float historical=brine_at(above,shade.g,runoff);
            float marine=1.-smoothstep(-.176,.092,above+.135*(runoff-.5));
            col=mix(col,vec3(.101,.278,.211),marine*patina*.71);
            col=mix(col,vec3(.766,.773,.682),historical*.427);
        }
        if(above<.06)glint+=vec3(.146,.242,.226)*dapples(site,level);
    }
    if(fine && carve_grade>0)NORMAL=etched_normal(VERTEX,NORMAL,relief*cut);
    vec3 indirect=col*glow+glint;
    col=clamp(col*(1.-min(glow*.86,.91)),vec3(.0),vec3(.996));
    if(!OUTPUT_IS_SRGB) {
        col=pow(max(col,vec3(.0)),vec3(2.2));
        indirect=pow(max(indirect,vec3(.0)),vec3(2.2));
    }
    ALBEDO=col;
    EMISSION=indirect;
    METALLIC=metal;
    SPECULAR=.32;
    ROUGHNESS=clamp(rough,.125,.98);
}
