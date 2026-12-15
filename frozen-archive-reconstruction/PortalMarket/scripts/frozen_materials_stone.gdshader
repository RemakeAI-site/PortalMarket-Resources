shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// One opaque batch for veins continuous across cut faces. UV.x is the
// exposed bedding / snow depth; UV.y the local granitoid proportion.
uniform sampler2D cast_tile : repeat_enable, filter_linear_mipmap;
uniform int tier=1;
varying vec3 site;
varying vec3 slope;
void vertex() {
    site=VERTEX;
    slope=NORMAL;
}
void fragment() {
    vec3 p=site;
    vec2 crosscut=vec2(p.x-.419*p.z,p.y+.431*p.z+.13*p.x);
    vec4 dyke=texture(cast_tile,crosscut*vec2(.866,1.117));
    vec4 sand=dyke;
    if(tier>0) {
        vec2 lee=vec2(.671*p.x+.727*p.z,.633*p.z-.712*p.x+p.y);
        sand=texture(cast_tile,lee*3.291);
    }
    float quartz=UV.y;
    float grain=sand.r-.501;
    float fracture=dyke.r-.478;
    float face=smoothstep(.37,.92,slope.y);
    float ridge=UV.x+.126*face+.49*fracture+.297*grain;
    float snow=smoothstep(.39,.773,ridge);
    float firn=smoothstep(.098,.53,ridge)*(1.-snow);
    float grit=smoothstep(.61,.98,sand.r+.21*fracture);
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float bed=(p.y+.081*p.z-.176*p.x)*32.+1.7*fracture+grain;
    float aa=1.-smoothstep(.28,2.3,fwidth(bed));
    float mica=smoothstep(.81,.98,cos(bed))*aa;
    float split=smoothstep(.69,.98,dyke.r+.34*grain);
    vec3 stone=COLOR.rgb*(.95+.38*fracture+.47*grain-.29*split);
    stone+=vec3(.115,.152,.146)*mica*(.94-.72*quartz);
    stone+=vec3(.224,.174,.119)*grit*quartz;
    vec3 crust=vec3(.148,.357,.493)+vec3(.086,.143,.157)*(dyke.a+rim*rim);
    crust+=vec3(.26,.392,.421)*split;
    vec3 powder=vec3(.717,.809,.885)*(.975+.118*fracture+.197*grain);
    powder+=vec3(.02,.033,.047)*sand.a;
    vec3 c=mix(mix(stone,crust,firn*.814),powder,snow);
    vec3 light=vec3(.021,.081,.107)*firn*(.49+rim*rim+.29*split);
    if(tier>0) {
        vec2 gouge=dyke.gb-.50;
        if(tier>1) gouge+=.6*(sand.bg-.5);
        vec3 relief=mat3(VIEW_MATRIX)*vec3(gouge.x,gouge.y,.431*gouge.y-.419*gouge.x);
        NORMAL=normalize(NORMAL+(relief-NORMAL*dot(NORMAL,relief))*(.73-.39*snow));
    }
    c=clamp(c,vec3(.005),vec3(.936));
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?light:pow(light,vec3(2.2));
    METALLIC=.032*quartz*(1.-snow);
    SPECULAR=.29+.17*firn-.085*snow;
    ROUGHNESS=clamp(mix(.71+.37*grain-.44*firn,.914+.082*fracture,snow),.20,.97);
}
