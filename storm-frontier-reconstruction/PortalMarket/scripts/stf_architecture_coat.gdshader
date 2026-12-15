shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Metre unwrap + vertex finish. The shelter heat is baked analytically,
// so the many warm service strips never allocate room lights.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D signage : repeat_disable,filter_linear_mipmap;
uniform float wetness : hint_range(0.,1.)=.35;
uniform float supply : hint_range(0.,1.)=0.;
uniform float selected=-1.;
uniform float in_transit=0.;
uniform bool fine=true;
varying vec3 site;
varying vec3 norm_world;

void vertex(){
    site=VERTEX;
    norm_world=NORMAL;
}
void fragment(){
    float f=floor(COLOR.a*255.+.5);
    float iron=float(f==1.);
    float copper=float(f==2.);
    float porcelain=float(f==3.);
    float matted=float(f==4.);
    float metal=iron+copper;
    float lamp=float(f==5.);
    float spark=float(f==6.);
    float stencil=float(f==8.);
    float gauge=float(f==7.);
    float channel=float(f==10.||f==11.);
    float energized=step(UV.x,supply)*gauge+channel*float(abs(f-10.-selected)<.25);
    float lit=lamp+spark+energized;
    float emissive=lamp*.90+spark*(.55+.33*supply)+energized*.97;
    vec3 work=site-vec3(-8.90,.07,-5.45);
    vec3 watch=site-vec3(-17.32,1.81,-16.90);
    vec2 d0=abs(work.xz)-vec2(2.98,2.185);
    vec2 d1=abs(watch.xz)-vec2(2.10,2.11);
    float edge=max(max(d0.x,d0.y),abs(work.x)+abs(work.z)-4.51);
    float bay=max(max(d1.x,d1.y),abs(watch.x)+abs(watch.z)-3.04);
    float hall=(1.-smoothstep(-.116,.104,edge))*(1.-smoothstep(2.50,3.10,work.y));
    float dome=(1.-smoothstep(-.073,.12,bay))*(1.-smoothstep(2.71,3.42,watch.y));
    float inside=hall+dome;
    vec4 a=texture(wear,UV*vec2(.54,.42));
    vec4 b=texture(wear,UV*1.76+vec2(.17,.554));
    float grain=(a.r-.5)*.51+(a.g-.5)*.34+(b.a-.5)*.39+(b.g-.5)*.09;
    float track=a.b-.5;
    float damp=(1.-inside)*wetness;
    float rain=clamp(damp*(.76+.24*norm_world.y+track+.22*(a.g-.5)),0.,1.);
    float patina=smoothstep(.57,.84,a.g+.37*(a.r-.5)+.22*track);
    float visible=1.-smoothstep(.006,.036,max(fwidth(UV.x),fwidth(UV.y)));
    float abrasion=.68*grain+.39*track*rain+(b.b-.5)*.18;
    vec3 paint=COLOR.rgb*(1.+abrasion);
    paint=mix(paint,vec3(.21,.47,.44),patina*copper*.71);
    paint=mix(paint,vec3(.53,.299,.186),iron*patina*.27);
    paint=mix(paint,paint*vec3(.66,.774,.872),rain*.93);
    paint=mix(paint,paint*vec3(1.,.823,.615),inside*.43);
    // Warm bounce under the segmented ceiling and darker contact where consoles meet floor plates.
    float heel=1.-smoothstep(.02,.186,min(abs(work.y),abs(watch.y)));
    float at_wall=(1.-smoothstep(.02,.40,abs(edge)))*hall+(1.-smoothstep(.02,.39,abs(bay)))*dome;
    float feet=(1.-smoothstep(.0,.38,work.z+1.15))*(1.-smoothstep(2.21,2.54,abs(work.x)))*hall;
    feet+=max(0.,smoothstep(1.92,2.31,work.x)*(1.-smoothstep(.872,1.24,abs(work.z-.39))))*hall;
    paint*=1.-.49*heel*clamp(at_wall+feet,0.,1.);
    paint*=1.-.175*inside*(1.-smoothstep(.035,.31,abs(norm_world.y)));
    float bounce=(1.-smoothstep(.09,1.45,abs(work.z+1.65)))*hall*.47+.58*dome;
    vec3 warm=inside*(.121+.11*bounce)*vec3(1.,.66,.362);
    vec3 glow=(.036+warm)*paint;
    float phase=site.y*.33+site.z*.24+site.x*.226-TIME*.61;
    float wave=1.-smoothstep(.0,.19,abs(fract(phase)-.50));
    emissive+=.22*wave*in_transit*spark;
    paint*=1.-.82*(gauge+channel-energized);
    paint=mix(paint, COLOR.rgb*.74,lit);
    glow+=emissive*COLOR.rgb;
    if(fine){
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec3 s=cross(dy,NORMAL),t=cross(NORMAL,dx);
        float det=dot(dx,s);
        vec3 grad=sign(det)*(s*dFdx(abrasion)+t*dFdy(abrasion));
        NORMAL=normalize(NORMAL-visible*(1.-max(max(lit,stencil),gauge+channel))*.0029*grad/max(.0000001,abs(det)));
    }
    vec3 ink=texture(signage,UV).rgb;
    paint=mix(paint,ink*.61,stencil);
    glow=mix(glow,ink*.68,stencil);
    ALBEDO=OUTPUT_IS_SRGB?paint:pow(max(vec3(.002),paint),vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?glow:pow(max(vec3(.001),glow),vec3(2.0));
    METALLIC=metal*(.55-.18*patina);
    ROUGHNESS=clamp(.65-.27*metal+.19*matted-.13*porcelain-.24*rain+.17*patina*metal+.11*grain,.19,.91);
    SPECULAR=.21+.19*metal+.23*rain+.11*porcelain;
}

