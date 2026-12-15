shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Local coordinates keep the brushed grain glued to the moving train.
// UV.x = surface treatment, UV.y = mechanical tag, never packed alpha.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform bool fine = true;
uniform float rig = 0.0;
uniform float clock_s = 0.0;
uniform float rolling = 0.0;
uniform float signal_state = 0.0;
uniform float loader = 0.0;
uniform float emptying = 0.0;
uniform float chain = 0.0;
varying vec2 st;
varying vec3 pigment;
varying float coating;
varying float tag;
varying float sky;

void vertex() {
    vec3 p=VERTEX;
    vec3 n=abs(NORMAL);
    st=n.y>max(n.x,n.z)?p.xz:(n.x>n.z?p.zy:p.xy);
    pigment=COLOR.rgb;
    coating=UV.x;
    tag=UV.y;
    sky=max(0.,NORMAL.y);
    if (rig>0.5 && rig<1.5 && abs(tag)>0.5) {
        // Flanged axle, hubs, spokes and polish rotate around the same pivot.
        float c=cos(rolling),s=sin(rolling);
        mat2 rot=mat2(vec2(c,s),vec2(-s,c));
        vec2 hinge=vec2(.522,tag);
        VERTEX.yz=hinge+rot*(VERTEX.yz-hinge);
        NORMAL.yz=rot*NORMAL.yz;
    } else if (rig>1.5 && rig<2.5) {
        // Each stone owns one phase, vertices stay rigid (no shredded particles).
        float u=fract(clock_s*2.75+tag);
        VERTEX.y-=tag+u*u*.97;
        VERTEX.x+=.036*sin(20.*tag+u*3.);
    } else if (rig>2.5 && rig<3.5) {
        float u=fract(clock_s*3.4+tag);
        VERTEX.xy+=vec2(-.26*u,-.35*u*u);
    } else if (rig>3.5 && rig<4.5 && tag>8.5) {
        VERTEX=mix(VERTEX,vec3(.0,.064,.0),emptying);
    } else if (rig>4.5 && rig<5.5) {
        // The last ore falls into the foundry hopper rather than rewinding.
        float path=chain-(tag-2.)*.50;
        VERTEX.x-=clamp(path,0.,1.)*4.71;
        VERTEX.y-=(1.-smoothstep(-.095,0.,path))*.36;
        float k=max(0.,path-1.);
        VERTEX.y-=min(.93,k*k*31.);
        if (path < -.095 || path>1.16) {
            VERTEX=vec3(0.);
        }
    } else if (abs(tag)>4.9 && abs(tag)<5.1) {
        VERTEX.x+=.252*sign(tag)*loader;
    }
}
void fragment() {
    vec3 c=pigment;
    vec3 energy=vec3(0.);
    float metal=.33;
    float rough=.55;
    vec4 t=texture(wear,st*.92);
    float crack=0.;
    float fres=1.-max(0.,dot(NORMAL,VIEW));
    if(coating<4.5){
        if (coating<1.5){ metal=.41;rough=.57; }
        else if(coating<2.5){metal=.18;rough=.49;}
        else if(coating<3.5){metal=.55;rough=.35;}
        else {metal=.02;rough=.78;}
        float material_wear=t.r*.53+t.b*.47;
        float stain=smoothstep(.65,.88,material_wear+.081*(1.-sky));
        float wear_scale=stain*.42;
        if(fine){
            vec4 v=texture(wear,st*vec2(2.2,3.12));
            material_wear+=.32*(v.g-.45)+.15*(v.a-.52);
            crack=smoothstep(.83,.96,v.g+t.b*.15);
            wear_scale+=crack*.45;
        }
        vec3 oxide=c.r>c.g*1.22 ? vec3(.16,.36,.29) : vec3(.52,.24,.14);
        c=mix(c,oxide,wear_scale);
        c*=.844+.247*material_wear+.083*t.g;
        c+=vec3(.13,.081,.037)*sky*stain;
        c+=vec3(.09,.14,.17)*metal*fres;
        metal*=1.-.48*wear_scale;
        rough+=.15*stain-.16*crack;
    } else if(coating<6.5) {
        metal=.03;rough=.88;
        if(coating<5.5) {
            c*=.62+.432*t.g+.31*t.r;
        } else {
            vec4 s=texture(wear,st*1.87);
            c*=.59+.32*t.r+.49*s.b;
        }
    } else if(coating<7.5){
        // Stamped floor, with derivative-based fade at oblique angles.
        vec2 uv=vec2(st.x+st.y,st.x-st.y)*10.75;
        float aa=clamp(max(fwidth(uv.x),fwidth(uv.y)),.007,.52);
        vec2 cut=abs(fract(uv)-.5);
        float rib=1.-smoothstep(.016,.123+aa,min(cut.x,cut.y));
        float shadow=smoothstep(.204,.36+aa,min(cut.x,cut.y));
        c=c*(.78+.27*t.r+.133*t.g);
        c+=vec3(.121,.126,.116)*rib*(1.-1.9*aa);
        c*=1.-.73*shadow;
        rough+=.15-.26*rib;
    } else if(coating<8.5){
        metal=.22;rough=.16;
        c+=vec3(.08,.26,.31)*(.28+fres)+vec3(.04,.08,.13)*t.b;
        energy+=vec3(.05,.17,.2)*(.32+fres*fres);
    } else if(coating<11.5) {
        energy=c*.92;c*=.24;rough=.28;metal=.05;
    } else if(coating<13.5) {
        float clear=coating<12.5 ? step(.5,signal_state) : step(signal_state,-.5);
        float on=tag>.0 ? clear : 1.-clear;
        vec3 bulb=tag>.0 ? vec3(.31,1.,.69) : vec3(1.,.23,.061);
        c=.093*bulb; energy=bulb*on*.99;
    } else {
        float belt=fract((st.x+chain*4.71)*4.19);
        c=c*(.73+.56*t.r)+vec3(.17,.12,.064)*(1.-smoothstep(.08,.11,belt));
        metal=.02;rough=.81;
    }
    energy+=c*.135;
    c*=.94;
    if(!OUTPUT_IS_SRGB){
        c=pow(max(c,vec3(0.)),vec3(2.2));
        energy=pow(max(energy,vec3(0.)),vec3(2.2));
    }
    ALBEDO=c;
    EMISSION=energy;
    METALLIC=metal;
    SPECULAR=.34;
    ROUGHNESS=clamp(rough,.19,.94);
}
