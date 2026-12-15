shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://scripts/sun_materials_relief.gdshaderinc"
// ID7 W08. Surface extension for town, preserving W1 coordinate and signal channels.
// RGBA is a linear material atlas: aged plaster, grain, stone courses,
// overlapping painted shingles. UV2 carries the surface id and local AO.
uniform sampler2D cast : filter_linear_mipmap, repeat_enable;
uniform int grade=1;
varying vec3 site;
varying vec3 pigment;
varying vec3 bounced;
varying float family;
varying float exposure;
varying float under;
varying float exposure_up;
float fade3(vec3 q){return 1.0/(1.0+dot(q,q));}
void vertex(){
    exposure_up=NORMAL.y;
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    family=UV2.x;
    pigment=COLOR.rgb;
    exposure=UV2.y;
    under=1.-smoothstep(-.9,-.03,NORMAL.y);
    vec3 p=site;
    vec3 dry=vec3(abs(p.x),p.y,p.z);
    float room=fade3((dry-vec3(7.67,1.83,-6.10))*vec3(.35,.49,.45));
    float teahouse=fade3((dry-vec3(3.29,2.32,-.82))*vec3(1.35,1.48,1.68));
    float lanterns=fade3((dry-vec3(1.61,1.77,-24.7))*vec3(1.4,.78,1.27));
    bounced=vec3(.35,.145,.041)*(room*.66+.83*teahouse+lanterns*.77);
}
void fragment(){
    float t=family;
    vec2 sheet=UV;
    vec4 pat=texture(cast,sheet*.523);
    vec3 ink=pigment;
    float granules=pat.r;
    float rim=1.0-clamp(dot(VIEW,NORMAL),0.,1.);
    float metal=.012;
    float rough=.74;
    vec3 glow=vec3(0.);
    vec3 p=site;
    vec2 field=vec2(p.x+p.z*.49,p.y+p.z*.24);
    float bruise=pat.r;
    if (grade>0){
        bruise=texture(cast,field*vec2(.21,.143)).r;
        granules=.57*pat.r+.43*texture(cast,field*vec2(1.39,.876)).r;
    }
    float chased=0.;
    vec2 surface_uv=(t>2.5 && t<3.5)?sheet.yx:sheet;
    vec4 pores=texture(carving,surface_uv*vec2(.476,1.156)+.168);
    float incision=pores.b-.507;
    float close=1.-smoothstep(.0041,.032,max(fwidth(sheet.x),fwidth(sheet.y)));
    float wear=clamp(granules+.43*(bruise-.5),0.,1.);
    if(t<.5){
        ink*=.764+.413*wear+.341*incision;
        chased=.00225*(.72*incision+.32*(wear-.5));
        ink+=vec3(.128,.103,.067)*smoothstep(.63,.91,granules);
    }else if(t<1.5 || (t>10.5 && t<11.5)){
        vec4 stone=texture(cast,sheet*(t>10.5 ? .39:.41));
        ink*=clamp(.395+.76*stone.b+.26*wear,.37,1.24);
        // Recessed salt-chipped mortar at low tide, pale calcite in
        // the sun. Only the structural masonry uses the course relief.
        float lime=smoothstep(.638,.871,wear+.41*incision);
        float joint=1.-smoothstep(.29,.56,stone.b);
        ink*=1.+.35*incision-.135*joint;
        ink+=vec3(.085,.081,.056)*lime;
        chased=.00326*(.83*incision-.77*joint+.49*(stone.b-.5));
        rough=.813+.166*incision;
    }else if(t<3.5 || (t>8.5 && t<9.5)){
        vec2 uv=t<3.5 && t>2.5?sheet.yx:sheet;
        float timber=texture(cast,uv*vec2(.432,1.904)).g;
        float shake=1.-smoothstep(.124,.307,pores.r);
        float timber_tint=.681*(pores.r-.541)+.133*(pores.g-.5)-.141*shake;
        ink*=.514+.568*timber+.299*bruise+.158*granules+timber_tint;
        chased=.00295*timber_tint;
        if(t>8.5){
            vec2 plank=uv*vec2(.549,4.5);
            plank.x+=floor(plank.y)*.433;
            vec2 seam=abs(fract(plank)-.5);
            float joint=smoothstep(.469,.491,seam.y)+smoothstep(.493,.499,seam.x);
            float recess=min(joint,.85)*(1.-smoothstep(.11,.55,fwidth(plank.y)));
            ink*=1.-recess*.53;
            chased-=.0036*recess;
        }
        float bleach=smoothstep(.611,.89,wear);
        ink=mix(ink,vec3(.84,.756,.612),.216*bleach);
        rough=.62+.18*wear;
    }else if(t<4.5 || t>13.5){
        float verdigris=smoothstep(.581,.853,wear+.41*incision);
        float polished=smoothstep(.687,.878,pores.g+.114*wear);
        chased=.0011*incision;
        metal=.52-.28*verdigris;
        ink=mix(ink,vec3(.137,.494,.452),verdigris*(t>13.5?.32:.62));
        ink*=.826+.29*granules;
        rough=.344+.33*verdigris-.125*polished;
        ink+=vec3(.154,.123,.078)*polished;
        glow+=ink*(.125+.117*rim*rim);
    }else if(t<5.5){
        ink*=.66;
        glow=pigment*vec3(.86,.63,.39)*(.89+.18*wear);
        rough=.24;
    }else if(t<6.5){
        float tile=texture(cast,sheet*vec2(.479,.624)).a;
        ink*=clamp(.363+.93*tile+.134*bruise,.43,1.33);
        ink+=vec3(.098,.068,.027)*smoothstep(.61,.789,wear);
        rough=.45+.11*wear;
        chased=.00267*(tile-.5+.41*incision);
    }else if(t<7.5){
        ink*=.74+.23*bruise;
        glow+=ink*.183+vec3(.197,.324,.354)*rim*rim;
        // Sea glass. The window stays opaque, with a rolled, milky rim.
        glow+=vec3(.063,.127,.119)*rim*(.65+.7*pores.b);
        rough=.18+.19*incision;
        metal=.206;
    }else{
        ink*=.79+.362*granules;
        if(t<8.5){
            float floss=cos(sheet.x*232.)*cos(sheet.y*256.)*close;
            ink*=1.+.097*floss+.144*incision;
            chased=.00068*floss;
        }else if(t>9.5 && t<10.5){
            ink*=1.+.209*incision;
            glow+=vec3(.021,.068,.029)*rim;
        }
        rough=.79;
    }
    // Tide shutters and mineral deposits, below the historical salt line.
    // The actual sea plane clips old street paving at -.26 m. Never animate
    // the stain up and down like a painted line on the moving surface.
    if(p.z< -13.75){
        float h=p.y+(wear-.5)*.25;
        float soak=1.-smoothstep(-.27,.307,h);
        float old=smoothstep(.145,.217,h)*(1.-smoothstep(.265,.359,h));
        float weed=soak*smoothstep(.42,.69,bruise);
        float tide=soak_at(p.y,pores.b);
        float salt=brine_at(p.y,wear,pores.g);
        ink*=mix(vec3(1.),vec3(.704,.817,.816),soak);
        ink*=vec3(1.)-tide*vec3(.316,.188,.101);
        ink=mix(ink,vec3(.764,.794,.673),salt*.416);
        ink=mix(ink,vec3(.21,.41,.301),weed*.57);
        ink=mix(ink,vec3(.79,.828,.715),old*.287);
        rough=mix(rough,.443,soak);
        rough=mix(rough,.262+.12*incision,tide);
        if(p.y<.01)glow+=vec3(.159,.249,.214)*dapples(p,wash_state.x);
        glow+=vec3(.009,.055,.049)*soak;
    }else{
        ink*=mix(.798,1.,smoothstep(.0,.52,p.y+.08*wear));
    }
    // Roof tile and exposed paving only. No artificial rain gloss indoors.
    if((t>5.5 && t<6.5) || (t>10.5 && t<11.5 && p.z< -13.7)){
        float rain=wash_state.y*smoothstep(.17,.88,exposure_up)*(.19+.78*wear);
        ink*=1.-.233*rain;
        rough=mix(rough,.233,rain);
    }
    if(carve_grade>0)NORMAL=etched_normal(VERTEX,NORMAL,chased*close);
    ink*=exposure;
    glow+=bounced*(ink+.144)+ink*(.052+.034*under);
    ALBEDO=clamp(ink,vec3(.0),vec3(.99));
    METALLIC=metal;
    ROUGHNESS=rough;
    EMISSION=glow;
}
