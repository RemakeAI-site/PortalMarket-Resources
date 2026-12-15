// Amber Garden · fixed variant / regenerate via author/bind.py.
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D enamel : repeat_disable, filter_linear_mipmap;
uniform float wind = .48;
uniform float wetness = .2;
uniform vec3 signal_level = vec3(.0);
uniform bool fine = true;
varying vec3 world_p;

void garden_chase(inout vec3 pigment,inout float metal,inout float rough,
                  vec4 tile,float wet_factor,bool clay,bool brass,bool board) {
    float variation=tile.b-.54;
    float scratch=tile.a;
    if(brass) {
        float age=smoothstep(.614,.986,tile.b);
        float glints=smoothstep(.116,.556,tile.a);
        pigment=mix(pigment,vec3(.139,.359,.302),age*.506);
        pigment*=.941-.125*variation;
        pigment+=vec3(.151,.104,.065)*glints;
        rough=clamp(rough+.295*age-.074*glints,.248,.696);
        metal=clamp(metal+.119-.247*age,.274,.678);
    } else if(clay) {
        float crazing=1.-smoothstep(.207,.36,tile.b);
        pigment*=vec3(.823,.84,.821)*(1.+.096*variation-.173*crazing);
        pigment+=vec3(.06,.099,.085)*scratch;
        rough=clamp(rough+.137+.144*crazing-.152*wet_factor*scratch,.294,.622);
    } else if(board) {
        pigment*=vec3(.934,.932,.917)*(1.+.199*variation-.22*scratch);
        rough=clamp(rough+.18*scratch,.47,.925);
    } else {
        float vein=smoothstep(.677,.929,tile.b);
        pigment*=vec3(.824,.861,.881)*(1.-.213*variation-.159*scratch);
        pigment=mix(pigment,vec3(.279,.44,.348),.18*vein*wet_factor);
        rough=clamp(rough+.097*variation-.15*scratch*wet_factor,.419,.954);
    }
}

// Microrelief, pigment and a fourth finish-specific mask, always data (not sRGB).
uniform sampler2D garden_grain : repeat_enable, filter_linear_mipmap;
uniform int garden_q = 2;

// Tangent-free, mip-filtered normal detail on existing artist UVs. The
// scalar gate fades relief on highly foreshortened or remote fragments.
vec3 garden_raise(vec3 n,vec3 p,vec2 coord,vec2 rg,float amp){
    vec3 px=dFdx(p), py=dFdy(p);
    vec2 ux=dFdx(coord), uy=dFdy(coord);
    vec3 a=cross(py,n), b=cross(n,px);
    vec3 h=a*ux.x+b*uy.x, v=a*ux.y+b*uy.y;
    float inv=inversesqrt(max(1.e-14,max(dot(h,h),dot(v,v))));
    vec2 slope=rg*2.-vec2(1.);
    return normalize(n+(slope.x*h+slope.y*v)*inv*amp*(1.-smoothstep(.018,.056,max(length(ux),length(uy)))));
}
void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    float band = floor(UV2.x+.5);
    if ((band==5.||band==6.) && UV2.y>.00001) {
        float a = TIME*(1.12+.92*wind)+dot(world_p,vec3(.132,1.27,1.82));
        VERTEX += vec3(.87*sin(a),.25*cos(1.34*a),.48*cos(a*.78))*UV2.y*(.36+.77*wind);
    } else if (band==15.) {
        float t = .74*TIME+.12*sin(2.2*TIME);
        vec2 shift=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)))*UV-UV;
        VERTEX.zy+=vec2(-shift.x,shift.y);
    }
}
void fragment() {
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    float tag=floor(UV2.x+.5);
    vec3 base=COLOR.rgb;
    vec2 k=world_p.xz*.78+world_p.y*vec2(.397,.724);
    vec3 grit=texture(patina,k*.67).rgb;
    float edge=clamp(1.-abs(dot(n,VIEW)),0.,1.);edge*=edge;
    float metal=.0,rough=.71;
    float ambient=.31;
    vec3 spill=vec3(0.);
    if (tag==0.) {
        float snow=grit.y*.097+grit.x*.146;
        if(fine)snow+=.071*(texture(patina,UV*1.74).r-.5);
        base=base*(.866+snow);
        rough=.85-.17*grit.y;
    } else if (tag==1. || tag==3. || tag==15.) {
        bool glaze=tag==3.;
        float age=smoothstep(.57,.987,grit.y*.87+grit.r*.13);
        float moist=wetness*smoothstep(.32,.85,grit.g);
        if (!glaze)base=mix(base,vec3(.134,.45,.384),age*.36);
        base*=.871+.19*grit.x+.094*grit.y-.113*moist;
        rough=(glaze?.266:.371)+age*.261-moist*.164;
        metal=glaze?.066:.445;
        spill=vec3(.19,.317,.32)*edge*(.57+.41*moist);
        ambient=.34;
    } else if (tag==2.) {
        float fibre=texture(patina,UV*vec2(.286,1.45)).b;
        base*=.722+fibre*.418+.16*grit.x;
        rough=.76-.18*fibre;
    } else if (tag==4.) {
        ambient=.985;rough=.26;
        spill=vec3(.135,.056,.021);
    } else if (tag==5. || tag==6.) {
        float g=abs(UV.x-.5);
        float rib=abs(fract(UV.y*6.-g*1.94)-.5);
        float line=1.-smoothstep(.012,.036,g);
        float pulp=smoothstep(.452,.50,rib)*(1.-smoothstep(.29,.50,g));
        base*=.853+.192*grit.r+.105*line+.06*pulp;
        spill=base*(edge*.169+.079*UV.y);
        rough=tag==6.?.536:.648;
        ambient=tag==6.?.388:.329;
    } else if (tag==7. || tag==8.) {
        float wave=sin((world_p.x+world_p.z*.63)*17.31+world_p.y*13.9+TIME*4.3);
        float white=smoothstep(.67,.997,wave*.83+grit.x*.21);
        base=mix(base,vec3(.86,1.,.922),white*.58+.17*edge);
        rough=.19;metal=.054;ambient=tag==8.?.59:.378;
    } else if (tag==9.) {
        base=texture(enamel,UV).rgb*(.95+.08*grit.x);
        ambient=.467;rough=.551;metal=.039;
    } else {
        float power=.12;
        if (tag==12.)power=signal_level.x;
        else if (tag==13.)power=signal_level.y;
        else if (tag==14.)power=signal_level.z;
        if (tag==10.) power=.278;
        float flash=.72+.26*sin(2.2*TIME+.57*world_p.y);
        spill=base*(.33*power*flash+edge*.18);
        rough=.267;ambient=.391+.134*power;
    }

    vec2 mineral_uv=k*1.433;
    vec4 tile=texture(garden_grain,mineral_uv);
    if(tag<4.){
        garden_chase(base,metal,rough,tile,wetness,tag==3.,tag==1.,tag==2.);
        if(garden_q>1)n=garden_raise(n,VERTEX,mineral_uv,tile.rg,tag==3.?.182:.562);
        spill*=.761;
    } else if(tag==5. || tag==6.) {
        base*=vec3(.913,.932,.921)*(1.+.176*(tile.b-.54));
        base*=1.-.27*tile.a;
        rough+=.048;
    } else if(tag==10.) {
        float core=smoothstep(.51,.878,tile.b);
        base=mix(base,vec3(.93,.512,.083),.29*core);
        spill+=vec3(.088,.064,.028)*tile.a;
        rough+=.087*core;
    }
    vec3 c=base*(1.-ambient*.84);
    vec3 glint=base*ambient+spill;
    if (!OUTPUT_IS_SRGB) {
        c=pow(max(c,vec3(0.)),vec3(2.2));
        glint=pow(max(glint,vec3(0.)),vec3(2.2));
    }
    ALBEDO=c;
    NORMAL=n;
    ROUGHNESS=rough;
    EMISSION=glint;
    METALLIC=metal;
    SPECULAR=.34;
}
