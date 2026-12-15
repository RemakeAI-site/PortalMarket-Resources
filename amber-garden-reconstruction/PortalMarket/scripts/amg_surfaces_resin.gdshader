// Amber Garden · fixed variant / regenerate via author/bind.py.
shader_type spatial;
render_mode specular_schlick_ggx;
// Lacuna · opaque body. UV is true arc length on every flow, local metric
// coordinates on pools. UV2.x selects a finish; UV2.y is its deformation mask.
// COLOR is artist tint and estimated thickness, not alpha blending.
uniform sampler2D lacquer : repeat_enable, filter_linear_mipmap;
uniform vec4 action = vec4(0.0);
uniform vec2 weather = vec2(.33,.21);
uniform bool fine = true;
varying vec3 wp;
varying float upward;
varying float fold;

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
    float tag=floor(UV2.x+.5);
    float t=TIME;
    fold=0.;
    if(tag==2.) {
        float s=UV.y;
        float phase=UV.x*7.+.6*sin(s*1.35-t*.63+UV.x);
        fold=.5*sin(s*5.7-phase-t*1.76)+.5*sin(phase*1.61+s*4.8-t*1.29);
        VERTEX+=NORMAL*UV2.y*(fold*.132+.031*sin(phase*.56-t*.51));
    } else if(tag==3.) {
        float r=length(UV*vec2(.8,1.));
        fold=sin(r*18.6-t*2.7+.23*sin(UV.x*3.41-t*.4));
        VERTEX.y+=fold*.008*max(.15,1.-r*.41);
    } else if(tag==8.) {
        VERTEX.y=.615+(VERTEX.y-.615)*action.x;
        VERTEX.xz*=.70+.30*action.x;
    } else if(tag==9.) {
        float level=action.y;
        VERTEX.y=.68+action.x*(.051+(VERTEX.y-.736)*level);
        VERTEX.xz*=(.73+.27*level)*smoothstep(.0,.08,level);
    } else if(tag==10.) {
        float falling=fract(t*.81);
        VERTEX-=vec3(0.,1.45,0.);
        VERTEX*=action.z*(.5+.5*min(1.,falling*8.));
        VERTEX+=vec3(0.,1.45-falling*falling*(.68-.45*action.y),0.);
    } else if(tag==11.) {
        vec2 hinge=vec2(.415*UV2.y,.795);
        float a=UV2.y*action.y*.91;
        VERTEX.xy=hinge+mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*(VERTEX.xy-hinge);
    } else if(tag==15.) {
        VERTEX.y-=UV2.y*.077*(.52+.48*sin(t*1.39+VERTEX.x*.58));
    }
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    upward=(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment() {
    float tag=floor(UV2.x+.5);
    float t=TIME;
    vec3 col=COLOR.rgb;
    vec3 glow=vec3(0.);
    float metal=.0;
    float rough=.78;
    float specular=.25;
    vec3 n=normalize(NORMAL);
    float rim=1.-max(0.,dot(n,VIEW));
    rim*=rim;
    vec2 polar=wp.xz*vec2(.54,.42)+vec2(.29,.83)*wp.y;
    if(tag==2.||tag==3.||tag==4.||tag==9.||tag==10.||tag==15.) {
        bool flow=tag==2.;
        bool pool=tag==3.;
        vec2 p=polar*.62;
        if(flow) p=vec2(UV.x*.713,UV.y*.39-t*.114);
        if(pool) p=UV*.42-vec2(0.,t*.012);
        vec4 marble=texture(lacquer,p*.731);
        vec2 dist=marble.rb-vec2(.5);
        vec2 stream=p*(flow?vec2(1.0,.62):vec2(1.0))+dist*.162;
        vec4 detail=texture(lacquer,stream);
        // Amber takes its light from the sky, not a row of emissive stripes.
        // Inclusions drift under the surface; a view offset separates them.
        vec2 depth=(VIEW.xy+NORMAL.xy)*.061;
        vec4 inner=texture(lacquer,stream*1.54+depth+vec2(.3,flow?t*.071:.4));
        vec3 reflection=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
        float thickness=flow?COLOR.a:pool?.48:.45;
        float threads=flow?detail.g*.68+inner.g*.32:detail.b*.61+inner.r*.39;
        float angle=.47*reflection.y+.42*reflection.x+.25*reflection.z;
        float space=clamp(.17+threads*.68+.13*marble.r+.065*fold-.18*thickness,.0,1.);
        vec3 core=mix(vec3(.386,.117,.021),vec3(.967,.498,.063),smoothstep(.078,.528,space));
        core=mix(core,vec3(1.,.836,.45),smoothstep(.403,.887,space+.19*rim));
        float vein=smoothstep(.57,.98,threads+.12*fold);
        float lobe=angle+(detail.b-.5)*.51+(inner.g-.5)*.21+fold*.108;
        float flare=(1.-smoothstep(.004,.098,abs(lobe-.263)))*.32;
        float sheen=smoothstep(.41,.72,lobe)*.11+flare;
        float pearl=(detail.a*.73+inner.a*.63)*(fine?.78:.38);
        float salt=(vein*.164+pearl)*.79;
        vec3 sunlight=vec3(1.,.926,.631);
        float fres=.04+rim*.43;
        col=mix(col,core,(flow||pool)?.82:.37);
        if(pool) {
            // Bronze depth, green reflections and double rings at the two impact zones.
            float shore=clamp(length(UV*vec2(.457,.79)),.0,1.);
            float drop=length((UV-vec2(.827,.139))*vec2(.70,1.))+.03*dist.x;
            float drop2=length((UV+vec2(.867,-.103))*vec2(.86,1.0))+.05*dist.y;
            float lip=smoothstep(.79,.988,sin(drop*22.-t*2.16))*(1.-smoothstep(.23,1.04,drop))*.26;
            lip+=smoothstep(.71,.972,sin(drop2*31.-t*2.78))*(1.-smoothstep(.13,.75,drop2))*.21;
            vec3 leaf=mix(vec3(.117,.182,.111),vec3(.70,.863,.745),smoothstep(-.17,.54,reflection.y+dist.x*.25));
            vec3 base=mix(vec3(.374,.142,.037),vec3(.847,.478,.128),.29*threads+.61*shore);
            col=mix(mix(base,col,.26),leaf,clamp(fres*.43+.08,0.,.55));
            sheen+=lip+smoothstep(.89,.99,shore)*.04;
        }
        col=mix(col,sunlight,clamp(sheen+salt+fres*.33,.0,.93));
        glow=col*(.337+.079*space)+sunlight*(.152*fres+.53*sheen+.23*salt);

        // Preserve the hand-keyed fill and hinge. Faint air pockets are
        // suspended between the two scrolling veins, never a second shell.
        vec4 inclusion=texture(garden_grain,stream*1.32+depth*.79);
        float pocket=smoothstep(.29,.83,inclusion.a);
        float shadow=1.-smoothstep(.27,.53,inclusion.b);
        vec3 ember=vec3(.804,.265,.054);
        col=mix(col,ember,(.11+.18*shadow)*(1.-rim));
        col=mix(col,vec3(.984,.851,.49),pocket*.53);
        glow=glow*vec3(1.015,.996,.969)+vec3(.094,.071,.036)*pocket;
        if(flow) glow+=vec3(.126,.071,.023)*(.52*vein+.48*space);
        col*=pool?.45:.531;
        specular=.302;
        rough=.341+.081*(1.-detail.b);
    } else {
        vec4 pat=texture(lacquer,polar);
        float grit=pat.r-.5;
        float coarseness=pat.b-.5;
        float grain=fine?texture(lacquer,polar*3.1).r-.5:.0;

        vec2 mineral_uv=polar*1.81;
        vec4 tile=texture(garden_grain,mineral_uv);
        if(tag==0.) {
            float spread=clamp(grit*.88+coarseness*.45+.47,.0,1.);
            float crack=abs(pat.b-.32+.05*grain);
            float old=.73+.34*spread+.15*grain;
            float wet=weather.y*clamp(.64+coarseness,0.,1.);
            float moss=smoothstep(.39,.73,grit*.83+.68*max(upward,0.)+.11*grain);
            col=mix(col,vec3(.32,.443,.212),moss*.65)*old;
            col*=.79+.21*smoothstep(.004,.044,crack);
            col+=vec3(.146,.054,.021)*smoothstep(.44,.968,wp.y*.29+.47+grit)*.32;

            float moss_skin=smoothstep(.562,.9,tile.b+.19*moss);
            col=mix(col,vec3(.138,.323,.248),.284*moss_skin);
            col*=.951+.187*(tile.b-.54)-.22*tile.a;
            if(garden_q>1) NORMAL=garden_raise(NORMAL,VERTEX,mineral_uv,tile.rg,.721);
            rough=.81-.27*wet;
            glow=col*(.152+.08*max(upward,.0));
        } else if(tag==6.||tag==8.||tag==11.||tag==12.) {
            col*=.85+.22*grit+.164*grain;
            rough=.336+.17*grit-.12*weather.y;
            metal=.42;
            glow=col*.24+vec3(.062,.075,.062)*rim;

            if(tag!=12.) {
                float cast=smoothstep(.582,.931,tile.b);
                col=mix(col,vec3(.178,.376,.283),cast*.384)+vec3(.112,.085,.044)*tile.a;
                rough=clamp(rough+.227*cast-.094*tile.a,.228,.627);
                metal+=.099-.219*cast;
            }
            if(tag==12.) {
                col=mix(vec3(.24,.18,.12),mix(col,vec3(.376,.98,.704),max(.0,action.w)),step(-.01,action.w));
                glow=col*(.18+action.x*.33+max(.0,action.w)*.25);
            }
        } else if(tag==7.) {
            float wood=texture(lacquer,vec2(wp.x+wp.z*.74,wp.y*.38)+.042*grit).g;
            col*=.75+.39*wood+.31*grit;
            glow=col*.17;
        } else {
            col*=.86+.25*coarseness+.19*grain;
            glow=col*(.21+rim*.24);
            rough=.63;
        }
    }
    if(!OUTPUT_IS_SRGB) {
        col=pow(max(vec3(.0),col),vec3(2.2));
        glow=pow(max(vec3(.0),glow),vec3(2.2));
    }
    ALBEDO=col;
    EMISSION=glow;
    METALLIC=metal;
    ROUGHNESS=rough;
    SPECULAR=specular;
}
