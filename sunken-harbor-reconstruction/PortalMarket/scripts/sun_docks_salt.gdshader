shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D saltwood : repeat_enable,filter_linear_mipmap;
uniform sampler2D contact : repeat_disable,filter_linear_mipmap;
uniform float staff_travel=.022;
varying vec3 world;
// One opaque coat. Metric UVs follow the long axis of the member, including
// raking braces and the sloping boarding bridge; vertex alpha is a finish ID.
void vertex(){
    VERTEX.y+=staff_travel*step(.97,COLOR.a);
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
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
    float pearl=float(kind==8.);
    float lamp=float(kind==9.);
    vec2 p=UV;
    vec4 g=texture(saltwood,p*vec2(.46,1.16));
    vec4 b=texture(saltwood,p*vec2(.98,2.17)+vec2(.47,.73));
    vec4 d=texture(saltwood,vec2(.74*world.x+.66*world.z-.34*world.y,world.y-.36*world.z+.32*world.x)*.57);
    float weather=g.g*.60+.40*d.g;
    float stain=smoothstep(.545,.78,weather+.14*(b.b-.5));
    float salt=smoothstep(.59,.95,d.g+.32*(g.a-.5)+.34*(b.a-.5));
    float grain=.70*(g.r-.5)+.30*(b.r-.5);
    float pulp=grain*(1.00-.48*paint)+.19*(b.a-.5)+.18*(b.b-.5);
    float mineral=.43*(weather-.5)+.19*(g.b-.5)+.14*(b.a-.5);
    float wet=max(1.-smoothstep(-.30,.12,world.y+.12*(d.g-.5)),.48*stain*(1.-smoothstep(.31,.58,world.y)));
    float micro=1.-smoothstep(.006,.032,max(fwidth(p.x),fwidth(p.y)));
    float yarn=cos(p.x*253.+p.y*155.)*micro;
    float weave=cos(p.x*218.)*cos(p.y*230.)*micro;
    float bump=mix(mineral,pulp,wood)+.12*cord*yarn+.055*canvas*weave;
    vec3 c=COLOR.rgb*(1.+bump*(1.-.68*lamp));
    c=mix(c,vec3(.56,.345,.225),paint*smoothstep(.65,.88,weather+.28*(b.r-.5))*.55);
    c=mix(c,vec3(.165,.47,.425),brass*stain*.74);
    c=mix(c,vec3(.64,.29,.13),iron*stain*.44);
    c=mix(c,vec3(.83,.816,.686),salt*(.18+.08*stone+.16*wet));
    c=mix(c,c*vec3(.64,.81,.83),.82*wet);
    // Fixed shadows at feet of the bench, winch and bearing posts.
    // A small R8 map stops the piles from looking pasted onto bright planks.
    float ao=texture(contact,vec2(world.x/32.+.5,world.z/8.)).r;
    c*=1.-ao*.53*(1.-smoothstep(.018,.125,abs(world.y-.35)));
    c=clamp(c,vec3(.007),vec3(1.));
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    // Mikkelsen-style surface gradient. No tangent attributes or extra texture.
    vec3 ex=dFdx(VERTEX), ey=dFdy(VERTEX);
    vec3 r1=cross(ey,NORMAL),r2=cross(NORMAL,ex);
    float det=dot(ex,r1);
    vec3 grad=(r1*dFdx(bump)+r2*dFdy(bump))*sign(det);
    vec3 shifted=NORMAL-grad*(.0039+.0016*stone)*micro/max(.0000001,abs(det));
    NORMAL=normalize(shifted);
    METALLIC=metal*(.63-.41*stain);
    ROUGHNESS=clamp(.76+.12*bump-.41*metal-.22*pearl-.31*wet+.095*stone+.17*stain*metal,.22,.97);
    SPECULAR=.19+.25*metal+.15*wet+.19*pearl;
    EMISSION=ALBEDO*(.025+.82*lamp);
}
