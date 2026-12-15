shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://scripts/stf_surfaces_cast.gdshaderinc"
// All static bays and their separate moving parts share a single finish.
// Pigments and material classes are baked into UV,UV2 at authoring time.
// Cylindrical grain is sampled in metres, so a tall pier keeps its scale.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform int tier = 2;
uniform float charge : hint_range(0.0,1.0) = 0.0;
uniform float running = 0.0;
uniform float head = -100.0;
uniform float channel = -1.;
uniform float stage = 0.;
uniform float wetness = .56;
varying vec3 pigment;
varying float family;
varying vec2 tile;
varying vec3 ambient;
varying vec3 point_m;
varying float outdoor;
varying float up;
float pool(vec3 r) { return 1./(1.+dot(r,r)); }
void vertex(){
    up=(MODEL_NORMAL_MATRIX*NORMAL).y;
    point_m=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=abs(NORMAL);
    tile=(n.y>max(n.x,n.z))?VERTEX.xz:((n.x>n.z)?VERTEX.zy:VERTEX.xy);
    pigment=vec3(UV,UV2.x);
    family=UV2.y;
    vec3 hatch=vec3(9.43,1.87,-6.50);
    vec3 heart=vec3(0.,2.16,-19.40);
    vec3 dp=point_m-heart;
    float terminal=pool((point_m-hatch)*vec3(.69,.86,.61));
    float ledge=pool((point_m-vec3(9.27,2.38,-8.38))*vec3(.63,1.04,1.23));
    float book=pool((point_m-vec3(0.,1.61,-23.53))*vec3(.44,1.,1.));
    float entry=pool((abs(point_m)-vec3(1.69,2.35,15.173))*vec3(1.6,1.27,1.63));
    float bay=pool(dp*vec3(.53,.79,.53));
    float hive=pool((abs(dp)-vec3(4.21,.0,.0))*vec3(.8,1.,.75));
    float eye=pool((dp-vec3(.0,9.51,.0))*.53);
    outdoor=smoothstep(.0,.63,max(abs(dp.x)-5.13,max(abs(point_m.z+20.1)-4.47,point_m.y-4.9)));
    outdoor*=smoothstep(.0,.42,max(abs(point_m.x-9.43)-1.825,max(abs(point_m.z+6.50)-2.34,point_m.y-3.1)));
    ambient=vec3(1.,.553,.17)*(.88*terminal+.49*ledge+.51*book+.55*entry);
    ambient+=vec3(.12,.59,.9)*(.39*bay+.23*eye)*(.87+charge*.76);
    ambient+=vec3(.52,.39,.87)*.29*hive;
}
void fragment(){
    vec3 ink=pigment;
    float kind=family;
    float wet=wetness*outdoor;
    float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float rim=edge*edge;
    vec3 pbr=vec3(0.,.675,.256);
    vec3 glow=vec3(.0);
    float hi=0.;
    if(kind <1.96){
        vec4 n=texture(patina,tile*.806);
        float age=n.r;
        float grain=n.g;
        if(tier>0){
            vec2 slow=texture(patina,tile*.261+vec2(.112,.769)).rg;
            age=age*.69+.31*slow.r;
            grain=grain*.83+.17*slow.g;
        }
        if(kind<1.){
            float copper=smoothstep(.19,.42,ink.r-ink.b)*smoothstep(.346,.444,kind);
            float steel=smoothstep(.348,.449,kind)*(1.-copper);
            float rubber=1.-smoothstep(.053,.102,kind);
            ink*=.817+.195*age+.15*grain;
            pbr=vec3(kind,.658-.366*kind+.091*(age-.51)+.143*rubber,.213+.24*kind);
            hi=storm_cast(ink,pbr,tile,up,wet,vec4(copper,steel,0.,rubber),
                          age,.00174*grain);
            glow+=pbr.x*(.07+.131*rim)*vec3(.662,.734,.832);
        }else if(kind<1.29){
            ink*=.871+.183*grain+.052*age;
            if(kind<1.16){
                pbr=vec3(.039,.282,.346);
                hi=storm_cast(ink,pbr,tile,up,wet,vec4(0.,0.,1.,0.),age,.00067*grain);
            }else{
                pbr.y=.781;
                hi=.00111*grain;
            }
        }else if(kind<1.61){
            float soak=clamp((.63+.239*up-.392*(age-.5))*wet,0.,1.);
            ink*=.652+.514*age+.141*grain;
            ink*=mix(vec3(1.),vec3(.70,.788,.872),soak);
            pbr.y=.851-.293*soak+.144*(grain-.5);
            hi=.00321*age+.00191*grain;
        }else{
            // Embossed standing deck: narrow, alternating, staggered flutes.
            vec2 f=vec2(tile.x+tile.y,tile.y-tile.x)*vec2(4.5,8.75);
            float fade=1.-smoothstep(.15,.83,max(fwidth(f.x),fwidth(f.y)));
            vec2 u=abs(fract(vec2(f.x+.50*mod(floor(f.y),2.),f.y))-.5);
            float ridge=1.-smoothstep(.255,.424,length(u*vec2(1.,2.13)));
            ink*=.749+.233*age+.134*grain+.156*fade*ridge;
            pbr=vec3(.263,.597+.107*(grain-.47)-.116*ridge*fade,.292);
            hi=storm_cast(ink,pbr,tile,up,wet,vec4(0.,.48,0.,0.),
                          age,.00274*ridge*fade+.00103*grain);
        }
    }else{
        float level=.77;
        if(kind<2.1){
            level=.887+.148*rim;
        }else if(kind<2.34){
            level=.597+.26*charge+.115*running;
        }else if(kind<2.79){
            // Player-triggered travelling crest. Smooth, never screen-space.
            float band=max(.0,1.-abs(point_m.y-head)*.617);
            float moving=band*band*(3.-2.*band);
            if(kind<2.54){
                level=.378+.31*charge+.24*rim+.373*moving;
                ink=mix(ink,vec3(.717,.952,1.),rim*.44+.21*moving);
            }else{
                level=.225+.318*charge+.222*running+.469*moving;
                ink=mix(ink,vec3(.807,.974,1.),moving*.7);
            }
        }else if(kind<3.96){
            level=.128+.824*step((floor((kind-3.)/.085)+.46)*.1,charge);
        }else if(kind<4.96){
            level=.171+.824*(1.-step(.4,abs(floor((kind-4.)*10.)-channel)));
        }else if(kind<5.96){
            float i=floor((kind-5.)/.13);
            float ready=1.-step(.46,abs(i-min(4.,stage)));
            ink=mix(ink,vec3(1.,.628,.17),ready);
            level=.198+.737*ready+.418*step(i+.51,stage);
        }else{
            float i=floor((kind-6.)/.13);
            level=.141+.781*step(i-.24,stage);
        }
        pbr.y=.245;
        glow=ink*level;
        ink*=.215;
    }
    if(tier>0)NORMAL=storm_relief(VERTEX,NORMAL,hi);
    glow+=ambient*(.117+.32*ink+.181*pbr.x)+ink*(.074+.046*(1.-outdoor));
    ALBEDO=clamp(ink,vec3(.0),vec3(.994));
    EMISSION=glow;
    METALLIC=pbr.x;
    ROUGHNESS=clamp(pbr.y,.15,.946);
    SPECULAR=pbr.z;
}
