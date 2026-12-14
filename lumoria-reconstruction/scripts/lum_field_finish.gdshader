shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A single opaque surface per find, even where leaves, dew and broken
// branches mingle. The artist's fourth colour channel selects the finish.
uniform sampler2D fibres : filter_linear_mipmap,repeat_enable;
varying vec3 local_point;
varying vec3 face;
varying float kind;
void vertex(){
    local_point=VERTEX;
    face=NORMAL;
    kind=floor(COLOR.a*7.0+.5);
    if(kind>6.5){
        float t=TIME*1.72+VERTEX.y*6.7+VERTEX.x*15.0;
        VERTEX.xz+=.014*vec2(cos(t),sin(t));
        VERTEX.y+=.043*sin(.7*t);
    }
}
void fragment(){
    vec3 n=abs(face);
    vec2 uv=n.y>max(n.x,n.z)? local_point.xz: (n.x>n.z?local_point.zy:local_point.xy);
    float wood=1.0-step(.5,abs(kind-1.0));
    vec3 grain=texture(fibres,uv*mix(vec2(1.9),vec2(4.5,1.05),wood)).rgb;
    float lustre=smoothstep(3.2,4.0,kind);
    float stone=1.0-step(.5,kind);
    float leaf=1.0-step(.5,abs(kind-3.0));
    float brass=1.0-step(.5,abs(kind-4.0));
    float dew=step(5.5,kind);
    float lit=step(4.5,kind);
    float tooth=dot(grain-.50,vec3(.36+.24*wood,.24+.35*stone,.27));
    vec3 dye=COLOR.rgb;
    if(!OUTPUT_IS_SRGB){dye=pow(dye,vec3(2.2));}
    ALBEDO=dye*(1.015+tooth*mix(.89,.18,lustre));
    ROUGHNESS=clamp(.827+tooth*.38-lustre*.48-.14*leaf,.21,.97);
    METALLIC=brass*.54+dew*.12;
    SPECULAR=.24+.21*lustre;
    float shine=1.0-max(0.,dot(NORMAL,VIEW));
    EMISSION=ALBEDO*(.057*leaf+lit*(.57+.046*sin(TIME*1.77+local_point.y*2.7))+.13*dew*shine*shine);
}
