shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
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
float fade3(vec3 q){return 1.0/(1.0+dot(q,q));}
void vertex(){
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
    float wear=clamp(granules+.43*(bruise-.5),0.,1.);
    if(t<.5){
        ink*=.774+.413*wear;
        ink+=vec3(.128,.103,.067)*smoothstep(.63,.91,granules);
    }else if(t<1.5 || (t>10.5 && t<11.5)){
        vec4 stone=texture(cast,sheet*(t>10.5 ? .39:.41));
        ink*=clamp(.395+.76*stone.b+.26*wear,.37,1.24);
        rough=.80;
    }else if(t<3.5 || (t>8.5 && t<9.5)){
        vec2 uv=t<3.5 && t>2.5?sheet.yx:sheet;
        float timber=texture(cast,uv*vec2(.432,1.904)).g;
        ink*=.485+.66*timber+.299*bruise+.14*granules;
        if(t>8.5){
            vec2 plank=uv*vec2(.549,4.5);
            plank.x+=floor(plank.y)*.433;
            vec2 seam=abs(fract(plank)-.5);
            float joint=smoothstep(.469,.491,seam.y)+smoothstep(.493,.499,seam.x);
            ink*=1.-min(joint,.85)*.48*(1.-smoothstep(.11,.55,fwidth(plank.y)));
        }
        float bleach=smoothstep(.611,.89,wear);
        ink=mix(ink,vec3(.84,.756,.612),.216*bleach);
        rough=.62+.18*wear;
    }else if(t<4.5 || t>13.5){
        float verdigris=smoothstep(.586,.884,wear);
        metal=.52-.28*verdigris;
        ink=mix(ink,vec3(.137,.494,.452),verdigris*(t>13.5?.32:.62));
        ink*=.826+.29*granules;
        rough=.34+.31*verdigris;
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
    }else if(t<7.5){
        ink*=.74+.23*bruise;
        glow+=ink*.183+vec3(.197,.324,.354)*rim*rim;
        rough=.18;
        metal=.206;
    }else{
        ink*=.79+.362*granules;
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
        ink*=mix(vec3(1.),vec3(.57,.741,.775),soak);
        ink=mix(ink,vec3(.21,.41,.301),weed*.57);
        ink=mix(ink,vec3(.79,.828,.715),old*.287);
        rough=mix(rough,.394,soak);
        glow+=vec3(.009,.055,.049)*soak;
    }else{
        ink*=mix(.798,1.,smoothstep(.0,.52,p.y+.08*wear));
    }
    ink*=exposure;
    glow+=bounced*(ink+.144)+ink*(.052+.034*under);
    ALBEDO=ink;
    METALLIC=metal;
    ROUGHNESS=rough;
    EMISSION=glow;
}
