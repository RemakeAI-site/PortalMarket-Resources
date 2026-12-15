shader_type sky;
// Окно фёна · The stationary standing wave, boiling shoulder, advancing
// lower mist and the deep blue convective shelf all move independently.
// No runtime ray march; summits contains front opacity, premultiplied scatter
// and depth integrated through a circular, hand-shaped density volume.
uniform sampler2D summits : repeat_enable, filter_linear_mipmap;
uniform sampler2D shear : repeat_enable, filter_linear_mipmap;
uniform sampler2D isobars : repeat_disable, filter_nearest;
uniform int tier = 2;

float disk(float s) { return 1.0 / (1.0 + s*s); }
float hood(vec3 ray,vec3 theatre,float k) {
    vec3 axis=ray-theatre;
    return 1.0/(1.0+k*dot(axis,axis));
}
vec3 skyview(vec3 d) {
    vec4 air=texelFetch(isobars,ivec2(0,0),0);
    vec4 line=texelFetch(isobars,ivec2(1,0),0);
    vec4 lead=texelFetch(isobars,ivec2(2,0),0);
    vec4 charge=texelFetch(isobars,ivec2(3,0),0);
    vec4 wave=texelFetch(isobars,ivec2(4,0),0);
    float h=d.y, front=air.r, rain=air.g, warmth=air.b, wind=air.a;
    vec2 shift=vec2(wave.x,wave.y);
    // A lower sea of clouds, not a flat ground hemisphere. At the far
    // horizon the same colour as the terrain's aerial perspective.
    if(h<.0) {
        vec2 drift=d.xz/(.12-h);
        vec3 night=texture(shear,drift*vec2(.127,.224)-shift*.31).rgb;
        float strata=.26+.53*night.r+.21*night.b;
        if(tier>0)strata+=.24*(texture(shear,drift*.482-shift*.74).g-.5);
        vec3 depth=mix(vec3(.168,.226,.399),vec3(.692,.787,.924),strata);
        depth=mix(depth,vec3(.112,.172,.315),front*.44+smoothstep(.21,.93,-h)*.43);
        return mix(line.rgb,depth,smoothstep(.0,.145,-h));
    }
    const vec3 sun=vec3(-.4064,.455,-.7923);
    vec2 sky=d.xz/(h+.216);
    vec2 surface=vec2(dot(sky,vec2(.94,.342)),dot(sky,vec2(-.342,.94)));
    vec3 ash=texture(shear,surface*vec2(.146,.201)-shift).rgb;
    float solar=length(d-sun), molten=disk(solar*2.7), rim=disk(solar*8.6);
    float shelf=charge.w*hood(d,charge.xyz,6.1);
    float thick=min(1.,front+.72*shelf);
    float ember=warmth*(1.-.81*thick);
    vec3 honey=vec3(1.,.643,.323);
    vec3 blue=mix(vec3(.325,.557,.794),vec3(.172,.264,.436),thick);
    vec3 crown=mix(vec3(.112,.249,.444),vec3(.084,.131,.262),thick);
    vec3 c=mix(line.rgb,blue,smoothstep(.016,.432,h));
    c=mix(c,crown,smoothstep(.322,.98,h));
    // High ice filaments crossing the exposed blue in the wind window.
    float brush=smoothstep(.353,.817,ash.r*.63+ash.g*.37);
    c=mix(c,vec3(.696,.785,.887),brush*(.246-.16*thick));
    c+=vec3(.465,.234,.026)*molten*(.41+.56*ember);
    c+=vec3(.296,.137,-.028)*rim*ember;
    c+=honey*(.36*disk(solar*29.)+.151*disk((solar-.042)*27.))*ember;
    c=mix(c,vec3(1.09,1.04,.925),(.97-.958*thick)*(1.-smoothstep(.040,.043,solar)));
    vec2 st=surface*vec2(.28,.44)-shift*2.034+vec2(.31,.77)+.069*(ash.rg-.5);
    vec3 rolls=texture(shear,st).rgb;
    float spray=.66*rolls.r+.34*rolls.g;
    if(tier>0) spray+=.116*(texture(shear,st*3.06+shift*.284).g-.5);
    float fore=smoothstep(.349,.837,h);
    // High turbulent overcast, lit from beneath, above nearer storm towers.
    float swell=smoothstep(.521-.413*thick,.823-.285*thick,spray);
    vec3 ceiling=mix(vec3(.162,.221,.365),vec3(.631,.725,.841),rolls.b);
    ceiling*=1.-.293*thick;
    ceiling+=honey*(.088+.38*ember)*molten;
    c=mix(c,ceiling,fore*(.21+.53*thick+.26*swell));
    float piled=0.;
    if(h<.969) {
        // Atlas only around the equator. Explicit lod keeps longitude wrap
        // invisible behind the portal. Domain deformation is smaller than
        // the size of one turret even at the strongest wind.
        float lon=atan(d.x,-d.z)*.15915494309+.5;
        vec2 uv=vec2(lon+wave.z,(h+.1)/1.1);
        uv+=vec2(.0031,.018)*(ash.rg-.5)+vec2(.0013,.009)*(rolls.gr-.5);
        vec3 jar=textureLod(summits,uv,tier==0?.72:.0).rgb;
        float light=jar.g/max(.015,jar.r);
        float optical=clamp(jar.b/max(.05,jar.r),0.,1.);
        float lip=0.;
        if(tier>0){
            vec2 toward=vec2(dot(vec2(-d.z,d.x),sun.xz)*.0021,.0085);
            float contact=textureLod(summits,uv+toward,1.8).r;
            lip=max(.0,jar.r-contact);
            light+=.17*lip;
        }
        float band=smoothstep(.015,.169,h)*(1.-smoothstep(.865,.965,h));
        piled=band*jar.r;
        float shine=smoothstep(.080,.98,light);
        vec3 cool=mix(vec3(.148,.187,.326),vec3(.103,.14,.258),thick);
        vec3 slate=mix(vec3(.448,.534,.692),vec3(.329,.409,.582),thick);
        vec3 warm=mix(vec3(.872,.887,.932),vec3(.669,.761,.896),thick);
        vec3 face=mix(cool,slate,smoothstep(.061,.586,light));
        face=mix(face,warm,smoothstep(.421,1.,light));
        // Painterly indigo self-shadow at the foot. The afternoon window
        // opens a crisp orange edge and a diffused glowing inner shoulder.
        face+=vec3(.458,.220,.010)*ember*molten*(.37+.66*shine+.56*lip);
        face+=vec3(.233,.117,.002)*rim*ember*(.31+.69*shine);
        face+=vec3(.063,.036,.091)*optical;
        face+=vec3(.025,.037,.036)*(rolls.g-.5);
        face=mix(face,line.rgb,(1.-smoothstep(.02,.286,h))*.436);
        c=mix(c,face,piled);
        // Precipitation bridge between the shelf and the far ridge; these
        // columns travel with the wind, never with camera pitch.
        vec2 curtain=vec2(lon*4.-.61*shift.x+.084*h,h*.305+shift.x*.26);
        float fall=textureLod(shear,curtain,.51).r;
        if(tier>0) fall+=.28*(textureLod(shear,curtain*vec2(4.,.77),.26).g-.5);
        float virga=smoothstep(.317,.86,fall)*(1.-smoothstep(.125,.42,h));
        c=mix(c,mix(line.rgb,vec3(.217,.304,.465),.54),virga*(.31+.39*thick+.20*rain));
        // Crest shadows project thin sun shafts through the gap.
        if(tier>0) {
            float fan=atan(d.x-sun.x+.0001,abs(sun.y-h)+.02);
            float rays=textureLod(shear,vec2(fan*.243+wave.z*1.12,.311+shift.x*.16),1.22).g;
            float beams=molten*(1.-smoothstep(.304,.473,h))*smoothstep(.41,.821,rays);
            c+=honey*(.161+.102*(1.-piled))*beams*ember;
        }
    }
    // A second moving plane overtakes the large standing towers; the
    // crop is directed toward a prepared receiver via the charge aperture.
    float wisps=smoothstep(.51-.161*thick,.738-.137*thick,spray);
    float base=smoothstep(.092,.418,h+.045*ash.r);
    vec3 cloud=mix(vec3(.09,.129,.246),vec3(.488,.594,.754),rolls.b);
    cloud=mix(cloud,vec3(.278,.298,.492),shelf*.48);
    cloud+=vec3(.441,.251,.089)*ember*molten;
    float mask=clamp(base*(.214+.36*thick+.182*wind)*wisps+.39*shelf,.0,.898);
    c=mix(c,cloud,mask);
    float ring=disk((length(d-charge.xyz)-.184)*10.);
    c+=vec3(.048,.179,.241)*charge.w*ring*(.28+.72*ash.g);
    c+=vec3(.282,.442,.627)*lead.a*hood(d,lead.xyz,14.)*(.44+.56*rolls.b);
    return mix(line.rgb,c,smoothstep(.0,.042,h));
}

void sky(){
    if(AT_CUBEMAP_PASS) {
        // Capture once for metal and wet stone. No dynamic cubemap pass.
        COLOR=mix(vec3(.182,.228,.296),vec3(.731,.826,.949),smoothstep(-.03,.86,EYEDIR.y));
    } else {
        COLOR=max(skyview(EYEDIR),vec3(.0));
    }
}
