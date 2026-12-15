shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// One opaque PBR pass for all species and limestone. No screen-space reads.
// COLOR.a stores phase; UV.x the species of matter; UV.y flex in metres.
uniform sampler2D pores : filter_linear_mipmap, repeat_enable;
uniform vec4 current = vec4(0.,-.418,.27,0.);
uniform int grade=2;
uniform float daylight=1.;
varying vec3 point;
varying vec3 local;
varying float shade;
varying float phase;
void vertex(){
    float family=floor(UV.x+.5);
    float t=current.x;
    local=VERTEX;
    phase=COLOR.a*6.2831853;
    shade=0.;
    if (family==10. || family==11.) {
        float aft=smoothstep(-.08,.58,-VERTEX.x);
        phase=INSTANCE_CUSTOM.r*6.2831853;
        float kick=t*INSTANCE_CUSTOM.g+phase;
        // Per fish phase, progressive longitudinal wave, bending fins.
        float sway=sin(kick+VERTEX.x*4.7);
        VERTEX.z+=sway*(.012+aft*.116+UV.y*.61);
        VERTEX.y+=UV.y*sin(kick*.49-abs(VERTEX.z)*5.);
        NORMAL=normalize(NORMAL+vec3(-.29*sway*aft*NORMAL.z,0.,0.));
    } else if(family==14.){
        float beat=t*2.173+INSTANCE_CUSTOM.r*6.2831853;
        if (VERTEX.y<-.025){
            VERTEX.xz+=vec2(cos(beat+phase),sin(beat+phase))*UV.y*.58;
        } else {
            VERTEX.xz*=1.+.104*sin(beat-VERTEX.y*3.5);
            VERTEX.y+=.016*cos(beat);
        }
    } else if(UV.y>.0){
        // Rooted blades. Wave deformation tapers to zero at every foothold;
        // the same wet colony flattens against the current at high wind.
        float wet=1.-smoothstep(.0,.19,VERTEX.y-current.y);
        float ripple=sin(VERTEX.x*.88+VERTEX.z*.91+t*1.36+phase);
        float gust=.29+wet*(.65+.57*current.z+.44*current.w);
        float wave=.72*ripple+.26*cos(2.1*t+phase+VERTEX.y*2.);
        VERTEX+=vec3(wave,-.31*abs(wave),.55*sin(t+phase))*UV.y*gust;
    }
    point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    shade=max(0.,current.y-point.y);
}
void fragment(){
    float family=floor(UV.x+.5);
    vec3 dye=COLOR.rgb;
    // Sandwash shares metre-scale coordinates with the wet support. Detail
    // frequency differs on a 12 cm fish versus a metre-tall accretion.
    vec2 projection=vec2(local.x+.31*local.y,local.z+.82*local.y);
    vec4 pore=texture(pores,projection*1.6);
    vec4 net=texture(pores,point.xz*.323+point.y*vec2(.05,.14)+current.x*vec2(.037,.026));
    float rough=.81;
    float metal=.0;
    float gloss=.29;
    float glitter=0.;
    float inc=clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.);
    float rim=inc*inc;
    float wet=1.-smoothstep(.0,.23,point.y-current.y);
    float deep=smoothstep(.12,2.21,shade);
    float grain=pore.r-.5;
    float bump=.10;
    vec3 fire=vec3(0.);
    if(family==1.){
        dye*=.94+grain*.46;
        dye=mix(dye,dye*vec3(.54,.78,.66),smoothstep(.57,.91,pore.r+net.g*.15));
        rough=.86;
        bump=.22;
    } else if(family==2. || family==4. || family==5.){
        dye*=.96+grain*.26+.10*pore.a;
        if (family==4.) dye*=.96+.07*sin(point.y*116.+grain*3.);
        if (family==5.) dye=mix(dye,vec3(.99,.76,.28),pore.a*.89);
        rough=.69;
        glitter=.08*rim;
        bump=.14;
    } else if(family==3.){
        rough=.57;
        gloss=.33;
        vec2 vein=local.xz*vec2(.83,.56)+local.y*vec2(.16,.44);
        dye*=1.+.077*sin(vein.x*52.+vein.y*13.)+.16*grain;
        fire=dye*(.064+.14*rim);
    } else if(family==6. || family==7. || family==8.){
        // Concentric accretion on outer lip; a cold-to-peach interference
        // response on the inner valve and the individual pearl.
        float growth=length(local.xz*vec2(1.3,.78));
        float flute=sin(158.*growth+2.*sin(growth*18.)+grain*2.);
        vec3 orient=vec3(.5)+.5*cos(inc*8.+vec3(.3,4.6,2.2)+phase+growth*9.);
        if(family==6.) {
            dye*=1.+.074*flute+.17*grain;
            rough=.46;
            gloss=.47;
            bump=.08;
        } else {
            rough=family==8.?.164:.277;
            metal=family==8.?.22:.14;
            gloss=.53;
            dye*=.77+.17*orient+.027*flute;
            fire=.23*dye+orient*(.058+.18*rim);
            bump=.016;
            if(family==8.){
                float hot=max(.0,dot(NORMAL,normalize(vec3(-.34,.56,.72))));
                fire+=vec3(1.,.96,.82)*pow(hot,64.)*.81;
            }
        }
    } else if(family==9. || family==11. || family==14.){
        rough=.26;
        gloss=.43;
        float pulse=sin(2.18*current.x+phase);
        float gain=family==14.?.39:.76;
        fire=dye*(gain+.086*pulse+.29*rim);
        dye*=.62;
        bump=.021;
    } else if(family==10.){
        rough=.338;
        metal=.137;
        gloss=.49;
        float scales=sin(local.x*93.+sin(94.*local.y)*1.7);
        dye*=.994+.042*scales+.06*grain;
        fire=dye*(.126+.18*rim);
        bump=.038;
    } else if(family==12. || family==13.){
        rough=.64;
        dye*=1.+.36*grain;
        if(family==13.){metal=.56;rough=.47;}
    }
    if(grade>0) {
        vec2 grit=(pore.gb-.5)*bump;
        NORMAL=normalize(NORMAL+vec3(grit,0.));
    }
    // Cool gaps, warm highlights. Single texture lookup for the moving net.
    float caustic=net.a*smoothstep(.0,.17,shade)*(1.-.55*deep);
    dye*=mix(vec3(1.),vec3(.68,.91,.97),deep);
    dye*=.99+.17*caustic*daylight*(1.-current.w*.73);
    fire+=dye*(.066+glitter+.16*caustic*daylight*(1.-current.w*.68));
    fire+=vec3(.021,.074,.10)*deep;
    ALBEDO=OUTPUT_IS_SRGB ? dye : pow(max(dye,vec3(0.)),vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB ? fire : pow(max(fire,vec3(0.)),vec3(2.2));
    ROUGHNESS=max(.138,rough-.092*wet);
    SPECULAR=gloss;
    METALLIC=metal;
}
