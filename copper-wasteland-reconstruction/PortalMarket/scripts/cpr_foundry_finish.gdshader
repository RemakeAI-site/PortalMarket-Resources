shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Opaque hand-cast meshes. The two UV sets carry pigment and surface family,
// not coordinates, so the shipyard's millimetre-scale finish stays independent
// of the shape/length of a beam, pressure vessel, ceramic plate or billet.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform int tier = 1;
uniform float flow_time = 0.;
uniform float power = 0.;
uniform float heat = 0.;
uniform float tapping = 0.;
uniform float quencher = 0.;
uniform float conveyor = 0.;
varying vec2 sheet;
varying vec3 pigment;
varying float alloy;
varying vec3 site;
varying float upward;
varying vec3 reflected;
float attenuation(vec3 p){return 1./(1.+dot(p,p));}
void vertex(){
    pigment=vec3(UV,UV2.x);
    alloy=UV2.y;
    // The loaded transfer belt is a single mesh; the seam is hidden under
    // two end covers. All vertices in one batch share the same integer tag.
    if(alloy>4.){
        float tag=floor(alloy-4.);
        float u=fract(tag*.125+conveyor);
        VERTEX.x+=11.8-9.65*u;
        VERTEX.y+=2.71+u*1.06;
        VERTEX.z-=21.81;
        alloy=.16;
    }
    vec3 n=abs(NORMAL);
    upward=smoothstep(.53,.89,NORMAL.y);
    sheet=n.y>max(n.x,n.z)?VERTEX.xz:(n.x>n.z?VERTEX.zy:VERTEX.xy);
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 p=site;
    float eye=attenuation((p-vec3(4.70,11.4,-21.48))*vec3(.36,.36,.86));
    float gate=attenuation((p-vec3(5.49,3.89,-13.18))*vec3(.44,.93,1.56));
    float ladle=attenuation((p-vec3(4.02,1.46,-19.92))*vec3(.96,.76,.88));
    float melt=attenuation((p-vec3(4.10,6.29,-20.61))*vec3(.67,.65,.63));
    float water=attenuation((p-vec3(6.85,1.39,-20.06))*vec3(.86,.91,.94));
    reflected=vec3(.91,.29,.037)*((eye*.64+ladle*.46+melt*.93)*(.16+.18*power+heat*.79+tapping*.4)+gate*.29)
           +vec3(.048,.37,.34)*water*(.33+quencher*.68);
}
void fragment(){
    vec4 pat=texture(patina,sheet*.83);
    vec3 ink=pigment;
    vec3 glow=vec3(0.);
    float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float rim=edge*edge;
    float steel=.04;
    float rough=.59;
    float oxide=pat.r;
    float strip=pat.g;
    vec3 point=site;
    if(alloy<1.) {
        if(tier>0) {
            vec2 wear=texture(patina,sheet*vec2(.48,.116)+vec2(.6,.1)).rg;
            oxide=oxide*.48+wear.r*.52;
            strip=strip*.75+.25*wear.g;
        }
        steel=clamp(alloy,.015,.76);
        float copper=smoothstep(.15,.52,ink.r-ink.b);
        float green=smoothstep(.04,.27,ink.g-ink.r);
        float bare=smoothstep(.56,.851,oxide+.21*(strip-.43));
        float dark=smoothstep(.21,.77,oxide);
        float foot=1.-smoothstep(.06,1.21,point.y+.23*(strip-.5));
        float sand=clamp(.26*foot+.16*upward,0.,1.)*bare;
        bool paving=alloy>.90;
        if(paving) {
            steel=.35;
            vec2 tile=point.xz;
            vec2 grid=abs(fract((tile-vec2(1.,-13.4))*vec2(1.,1.05))-.5);
            if (alloy>.916 && alloy<.927){
                vec2 q=abs(fract(tile*vec2(6.,12.))-.5);
                float scale=1.-smoothstep(.069,.23,fwidth(tile.y));
                float slot=(1.-smoothstep(.27,.32,q.y))*(1.-smoothstep(.331,.414,q.x));
                ink*=1.-scale*.69*slot;
            }else{
                vec2 dif=fwidth(tile);
                float detail=1.-smoothstep(.023,.091,max(dif.x,dif.y));
                float seam=smoothstep(.482,.497,max(grid.x,grid.y));
                float lip=smoothstep(.466,.48,max(grid.x,grid.y))*(1.-seam);
                float pin=1.-smoothstep(.017,.029,length(grid-.416));
                ink*=1.+detail*(lip*.236-.49*seam-.55*pin);
                ink*=.92+.16*texture(patina,floor(tile)*.298).r;
                if(alloy<.918 && tier>0){
                    vec2 diamond=fract(vec2(tile.x+tile.y,tile.x-tile.y)*vec2(5.,8.))-.5;
                    float tread=1.-smoothstep(.26,.38,length(diamond*vec2(.86,1.96)));
                    ink*=1.+detail*tread*.19;
                }
            }
            float wall=min(4.49-abs(point.x-5.50),3.87-abs(point.z+17.33));
            float inside=1.-smoothstep(4.51,5.03,point.y);
            ink*=1.-inside*.54*(1.-smoothstep(-.17,.76,wall));
            float machine=4.09-abs(point.x-4.55);
            ink*=1.-.39*inside*smoothstep(-.37,.85,machine)*(1.-smoothstep(.35,2.66,point.z+21.));
        }
        ink*=.594+.53*oxide+.274*strip;
        vec3 scar=mix(vec3(.524,.269,.17),vec3(.175,.464,.42),copper);
        scar=mix(scar,vec3(.721,.426,.218),green*.84);
        ink=mix(ink,scar,bare*steel*.72);
        ink=mix(ink,vec3(.673,.442,.249),sand*.63);
        float score=smoothstep(.768,.955,pat.g);
        ink+=vec3(.19,.162,.12)*score*steel;
        rough=.75-.54*steel+.28*(oxide-.5)+.22*bare-.18*score;
        steel*=1.-.53*bare;
        // A cold sky edge and a warm process reflection, without reflection
        // probes, depth copies, extra lights or transparent overdraw.
        glow=ink*(.063+.08*steel)+vec3(.139,.184,.202)*steel*(.17+.73*rim);
        glow+=reflected*(.19+.48*ink+.37*rim*steel);
        if(tier>0){
            vec3 grad=vec3(pat.ba-.5,0.);
            NORMAL=normalize(NORMAL+(.096+.05*bare)*(grad-NORMAL*dot(NORMAL,grad)));
        }
    } else if(alloy<2.21){
        float lit=.74;
        if(alloy>2.01){
            float glint=texture(patina,sheet*.43).g;
            ink=mix(ink,vec3(.99,.66,.3),clamp(.32+.37*glint+.26*heat,0.,1.));
            lit=.28+rim*.28;
            rough=.23;
            steel=.19;
        } else if(alloy>1.9){
            ink=mix(vec3(1.,.33,.088),ink,power);
            lit=.57+.28*power;
        }else if(alloy>1.72){ lit=.33+.48*power+.18*heat; }
        glow=ink*lit;
        ink*=.31;
    } else if(alloy<3.){
        float molten=smoothstep(2.41,2.5,alloy);
        float drive=power*.28+heat*.67+tapping*.43;
        vec2 p=sheet;
        float rate=.041+power*.37+tapping*1.14;
        if(alloy>2.57) {
            // Separate falling sheets, running slag, and the collection bath.
            if (alloy<2.72){ p=vec2(point.x+point.z,point.y*1.37+flow_time*rate); }
            else if (alloy<2.83) { p=point.xz-vec2(0.,flow_time*rate*.36); }
            else {p=vec2(point.x-flow_time*rate,point.z+point.y); }
            drive=.16*power+.21*heat+.84*tapping;
        }else {
            p=vec2(point.x,point.y-flow_time*rate*.97);
        }
        vec2 drag=texture(patina,p*.39+vec2(.0,flow_time*.045)).rg-.5;
        float bubbles=texture(patina,p*.47+drag*.36).r;
        float cell=.57*bubbles+.43*texture(patina,p*.87+drag*.21).r;
        if(alloy>2.57 && alloy<2.72){
            float streak=texture(patina,p*vec2(2.7,.163)+vec2(.025*drag.x,0.)).r;
            cell=.64*cell+.36*streak;
        }
        float inside=alloy>2.41 && alloy<2.56?1.:0.;
        float core=1.-smoothstep(.48,1.75,length(point.xy-vec2(4.7,11.4)));
        float strength=clamp(.14+drive*.298+molten*.081+.76*(cell-.5)+.094*drag.x
          +inside*(.157*core*power-.064*(1.-core))+.068*step(2.56,alloy),0.,1.);
        vec3 red=mix(vec3(.188,.039,.023),vec3(1.,.24,.013),smoothstep(.0,.42,strength));
        vec3 hot=mix(red,vec3(1.,.918,.351),smoothstep(.4,.966,strength));
        glow=hot*(.62+.18*drive);
        ink=hot*.31;
        rough=.24+.32*(1.-strength);
    } else if(alloy<3.20) {
        vec2 m=vec2(point.x+conveyor*9.65,point.z);
        float cleat=smoothstep(.383,.466,abs(fract(m.x*4.14)-.5));
        ink*=.71+.62*pat.g+.5*cleat;
        rough=.62;
        steel=.11;
    } else {
        float u=point.x*.72+point.y*1.65+point.z*.49-flow_time*1.9;
        float ripple=smoothstep(.33,.499,abs(fract(u)-.5));
        float flow=alloy<3.3?quencher:power;
        glow=ink*(.36+.45*flow+.28*flow*ripple);
        ink*=.31;
        steel=.04;
        rough=.27;
    }
    if(!OUTPUT_IS_SRGB) {
        ink=pow(max(ink,vec3(.0)),vec3(2.2));
        glow=pow(max(glow,vec3(.0)),vec3(2.2));
    }
    ALBEDO=ink;
    EMISSION=glow;
    METALLIC=steel;
    ROUGHNESS=clamp(rough,.16,.94);
    SPECULAR=.39;
}
