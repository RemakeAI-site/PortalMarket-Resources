shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Per-machine local servo rotation keeps the pumps, needles and cooling
// circuits in one submission. All pigments and coating types are baked.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 casing = vec3(.1,.33,.42);
uniform float solved=0.;
uniform float wheel=0.;
uniform vec2 needles=vec2(0.);
uniform float vent=0.;
uniform float sweep=0.;
uniform float state=0.;
uniform float retreat=0.;
varying vec3 ink;
varying vec3 here;
varying vec2 plate;
varying float tag;
varying float upper;
void vertex(){
    tag=UV2.y; ink=vec3(UV,UV2.x); here=VERTEX;
    upper=smoothstep(.26,.91,NORMAL.y);
    if(tag>5.5 && tag<8.5){
        float side=sign(VERTEX.x);
        vec2 hinge=vec2(0.,.781);
        float theta=wheel;
        if(tag>6.5){
            hinge=vec2(.393*side,.84);
            theta=side<0.?needles.x:needles.y;
        }
        if(tag>7.5){
            hinge=vec2(.463*side,.39);
            theta=side*TIME*(3.8+4.6*vent+1.2*solved);
        }
        float c=cos(theta),s=sin(theta);
        mat2 motor=mat2(vec2(c,s),vec2(-s,c));
        VERTEX.xy=hinge+motor*(VERTEX.xy-hinge);
        NORMAL.xy=motor*NORMAL.xy;
    } else if(tag>8.5 && tag<9.5){
        VERTEX.y+=.358*sweep;
    } else if(tag>9.5 && tag<10.5){
        vec3 centre=vec3(0.,.89,.13);
        float c=cos(TIME*.85),s=sin(TIME*.85);
        vec3 p=VERTEX-centre;
        p.xy=vec2(p.x*c+p.y*s,p.y*c-p.x*s);
        VERTEX=centre+p*(1.-retreat);
        VERTEX.y+=.393*retreat;
    }
    vec3 n=abs(NORMAL);
    plate=n.y>max(n.x,n.z)?here.xz:(n.z>n.x?here.xy:here.zy);
}
void fragment(){
    vec4 fleck=texture(grain,plate*vec2(.89,1.32));
    vec3 c=ink;
    float rim=1.-clamp(dot(NORMAL,VIEW),.0,1.);
    float steel=clamp(tag,.025,.77);
    float rough=.64-.39*steel;
    float glow=.16;
    if(tag>11.5 && tag<12.5) {
        c=casing;steel=.23;rough=.45;
    }
    if(tag<1. || (tag>5.5 && tag<9.5) || (tag>11.5 && tag<12.5)) {
        c*=.88+.14*fleck.r+.094*fleck.g;
        float chipped=smoothstep(.72,.94,fleck.r+.17*fleck.g);
        c=mix(c,vec3(.51,.67,.68),.22*chipped);
        rough+=.17*(fleck.g-.48);
        float frost=smoothstep(.51,.86,fleck.r+.16*upper+.15*vent);
        c=mix(c,vec3(.70,.84,.89),frost*(.38*upper+.19*vent));
        c+=vec3(.052,.096,.117)*rim*steel;
        if(tag>5.5 && tag<6.5){steel=.24;c=mix(c,casing,.24);}
        if(tag>8.5 && tag<9.5 && ink.y>.84){
            glow=.66+.29*step(1.,state);
            c=mix(c,vec3(.27,.38,.45),step(3.5,state));
        }
    } else if(tag<2.) {
        float cut=.5+.5*sin(plate.y*41.+fleck.r*2.5+.74*plate.x);
        c*=.81+.12*cut+.22*fleck.r;
        c+=vec3(.08,.13,.21)*rim*rim;
        steel=.03;rough=.28+.48*step(1.65,tag);
        glow=.31;
    } else {
        steel=.05;rough=.32;glow=.73;
        if(tag>3.5 && tag<5.5){
            float direction=tag<4.5?1.:-1.;
            float wave=fract(here.y*3.3-TIME*direction*(.74+.39*solved+.88*vent));
            float glint=smoothstep(.48,.90,wave)*(1.-smoothstep(.88,.98,wave));
            c=mix(c,vec3(.38,1.,.79),.29*solved);
            c=c*(.55+.28*wave)+vec3(.51,.59,.57)*glint;
            glow=.81;
        } else if(tag>9.5 && tag<10.5){
            c*=.87+.13*sin(TIME*3.45+here.y*2.);glow=.94;
        } else if(tag>10.5 && tag<11.5){
            c=mix(c,vec3(.24,1.,.65),solved);glow=.61+.22*solved;
        } else if(tag>12.5){
            c=mix(vec3(.34,.78,.96),vec3(.47,1.,.64),step(1.5,state));
            if(state>2.5)c=vec3(1.,.65,.24);
            if(state>3.5)c=vec3(.51,.59,.68);
            glow=.8;
        }
    }
    vec3 e=c*glow+steel*vec3(.075,.124,.157)*(.31+rim*rim);
    c*=1.-glow*.87;
    if(!OUTPUT_IS_SRGB){
        c=pow(max(c,vec3(0.)),vec3(2.2));
        e=pow(max(e,vec3(0.)),vec3(2.2));
    }
    SPECULAR=.36;ALBEDO=c;EMISSION=e;
    ROUGHNESS=clamp(rough,.14,.91);METALLIC=steel;
}
