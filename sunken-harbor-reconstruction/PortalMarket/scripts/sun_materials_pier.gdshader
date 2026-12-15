shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/sun_materials_relief.gdshaderinc"
// Salt Weighhouse. W04's metre-coordinate ribbon follows the long fibre,
// even on sloping bridges. Vertex alpha is a family, *not* coverage.
uniform sampler2D saltwood : repeat_enable,filter_linear_mipmap;
uniform sampler2D contact : repeat_disable,filter_linear_mipmap;
uniform float staff_travel=.022;
varying vec3 world;
varying float crown;
varying vec3 cap;
// The twenty-three W04 piles are arranged on five rows. A sawn end has
// one continuous ring pattern, never one UV direction per triangle fan.
// Only near-horizontal bare timber in the cap-height band gets evaluated.
vec2 mooring(vec2 xz){
    float x=abs(xz.x);
    bool east=xz.x>0.;
    float z=xz.y;
    float row=z<.9?.24:z<2.31?1.56:z<4.6?3.23:z<6.81?6.10:east?7.33:7.4;
    float col;
    if(row<2.)col=x<12.56?11.83:13.2;
    else if(row>7. && east)col=x<12.79?12.2:13.38;
    else if(x<9.5)col=8.89;
    else if(x<10.93)col=east?10.15:10.10;
    else if(x<12.73)col=east?(row<4.?11.83:11.95):(row<4.?11.68:12.10);
    else col=east?13.56:13.4;
    return vec2(x-col,z-row);
}
void vertex(){
    VERTEX.y+=staff_travel*step(.97,COLOR.a);
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    crown=(MODEL_NORMAL_MATRIX*NORMAL).y;
    cap=vec3(0.);
    if(crown>.99 && COLOR.a<.045 && world.y>.51 && world.y<1.17){
        vec2 rel=mooring(world.xz);
        if(dot(rel,rel)<.0295)cap=vec3(rel,1.);
    }
}
void fragment(){
    float kind=floor(COLOR.a*10.+.5);
    float wood=1.-step(1.5,kind);
    float paint=float(kind==1.);
    float stone=float(kind==2.);
    float iron=float(kind==3.);
    float brass=float(kind==4.);
    float metal=iron+brass;
    float cord=float(kind==5.);
    float canvas=float(kind==6.);
    float weed=float(kind==7.);
    float shell=float(kind==8.);
    float lamp=float(kind==9.);
    vec2 p=UV;
    if(cap.z>.99 || (paint>.5 && crown>.988))p=world.xz;
    vec4 g=texture(saltwood,p*vec2(.46,1.16));
    vec4 b=texture(carving,p*vec2(.388,1.356)+.16);
    vec4 d=texture(saltwood,vec2(.74*world.x+.66*world.z-.34*world.y,world.y-.36*world.z+.32*world.x)*.57);
    float weather=.44*g.g+.56*d.g;
    float stain=smoothstep(.532,.755,weather+.31*(b.b-.5));
    float weathered=smoothstep(.575,.849,.71*b.g+.29*g.b+.51*(d.g-.5));
    float grain=.767*(b.r-.541)+.327*(g.r-.5)+.187*(b.g-.5);
    float check=1.-smoothstep(.095,.343,b.r);
    float pulp=grain*(1.-.71*paint)-.148*check+.131*(g.a-.5);
    if(cap.z>.99) {
        vec2 heart=cap.xy+vec2(.014,-.009);
        float radius=length(heart*vec2(1.,.904))+.0041*(b.b-.5)+.008*(d.g-.5);
        float earlywood=cos(radius*398.+.93*cos(radius*142.));
        float detail=1.-smoothstep(.003,.008,fwidth(radius));
        pulp=.193*(b.b-.5)+.155*(d.g-.5)+detail*(.131*earlywood-.039);
    }
    float mineral=.51*(weather-.5)+.263*(b.b-.5)+.146*(g.b-.5);
    float close=1.-smoothstep(.004,.025,max(fwidth(p.x),fwidth(p.y)));
    float edge=clamp(1.-dot(NORMAL,VIEW),0.,1.);
    float heel=1.-smoothstep(.112,.334,world.y+.079*(b.g-.5));
    float salt=brine_at(world.y,d.g,b.g);
    if(world.y<.243 && carve_grade>0){
        // Fine grainy efflorescence on braces as well as vertical piles.
        vec2 run_uv=vec2(world.y*1.16,world.x*2.77+world.z*1.67);
        vec3 run=texture(carving,run_uv).rgb;
        float taper=1.-smoothstep(.045,.18,abs(world.y-.082));
        float crust=smoothstep(.545,.771,.61*run.g+.39*run.b);
        salt=clamp(salt*(.56+.63*crust)+.39*crust*taper,0.,1.);
    }
    float tide=soak_at(world.y,d.g);
    float top=smoothstep(.4,.95,crown);
    float splash=stain*(1.-smoothstep(.32,.49,world.y));
    float film=max(.69*splash,.81*wash_state.y*(.26+.74*top)*(.57+.74*b.g));
    float damp=max(max(.47*heel,tide),film);
    float bump=mix(mineral,pulp,wood);
    if(kind==5.){
        // A three-ply hemp strand, the tighter countertwist sits in the ridges.
        float twist=cos(p.x*198.+p.y*163.);
        float tow=cos(p.x*293.-p.y*373.+twist);
        bump=.56*mineral+(.212*twist+.072*tow-.043)*close;
    }else if(kind==6.){
        float warp=cos(p.x*299.);
        float weft=cos(p.y*330.+.32*warp);
        bump=.63*mineral+(.088*warp*weft+.041*warp)*close;
    }
    vec3 c=COLOR.rgb*(1.+bump*(1.-.79*lamp));
    c=mix(c,vec3(.578,.373,.217),paint*weathered*.22);
    c=mix(c,vec3(.162,.462,.398),brass*stain*.74);
    c=mix(c,vec3(.64,.278,.124),iron*stain*.46);
    // Bleached, salt-split end fibres. Wet stain and fixed calcite are
    // independent, so the high-water tide line doesn't travel with the sea.
    c=mix(c,vec3(.886,.797,.666),weathered*(.25*wood+.12*stone));
    c*=vec3(1.)-damp*vec3(.337,.247,.172);
    c=mix(c,vec3(.128,.295,.217),heel*stain*(.55*wood+.37*stone));
    c=mix(c,vec3(.827,.839,.747),salt*(.48+.19*stone));
    c+=vec3(.027,.079,.051)*weed*(1.+stain);
    c=mix(c,vec3(.76,.917,.93),shell*(.19+.25*edge));
    float ao=texture(contact,vec2(world.x/32.+.5,world.z/8.)).r;
    c*=1.-ao*.53*(1.-smoothstep(.018,.125,abs(world.y-.35)));
    c*=1.-.067*top*wood;
    c=clamp(c,vec3(.008),vec3(.988));
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    if(carve_grade>0){
        NORMAL=etched_normal(VERTEX,NORMAL,(.0034+.0018*stone-.0014*metal)*bump*close);
    }
    METALLIC=metal*(.625-.41*stain);
    ROUGHNESS=clamp(.744+.189*bump-.433*metal-.392*shell-.339*damp+.095*stone+.247*stain*metal+.064*salt,.206,.966);
    SPECULAR=.18+.24*metal+.205*damp+.217*shell;
    EMISSION=ALBEDO*(.025+.82*lamp)+edge*edge*(vec3(.125,.141,.16)*metal+vec3(.135,.076,.147)*shell);
    if(world.y<.06)EMISSION+=vec3(.117,.217,.184)*dapples(world,wash_state.x);
}
