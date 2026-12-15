shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Vertex-class atlas batches all opaque materials, gauges and animated silk.
// Parameters are visual mirrors: the world controller alone owns progression.
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D signage : repeat_disable,filter_linear_mipmap;
uniform vec3 moisture=vec3(0.);
uniform vec3 lights=vec3(0.);
uniform bool running=false;
uniform bool linking=false;
uniform bool fine=true;
uniform float wet=0.;
uniform float wind=.15;
varying vec3 site;
varying vec3 normals;
float channel(vec3 v, float i) {return i<.5?v.x:i<1.5?v.y:v.z;}
void vertex(){
    float f=floor(COLOR.a*255.+.5);
    if(f>=12.&&f<=14.){
        float a=3.51858-3.895575*channel(moisture,f-12.);
        vec2 shift=vec2(cos(a)*UV.x-sin(a)*UV.y,sin(a)*UV.x+cos(a)*UV.y)-UV;
        VERTEX.y+=shift.y;
        if(f==14.){VERTEX.z+=shift.x;}else{VERTEX.x+=shift.x;}
    }
    if(f>=15.&&f<=17.&&!running){
        // Tuck the thread into its spout rather than discarding pixels.
        vec2 shift=vec2(.049,.04);
        VERTEX.y+=UV.y*.439;
        if(f==17.) {VERTEX.x+=UV.y*shift.y;VERTEX.z+=UV.y*shift.x;}
        else {VERTEX.x+=UV.y*shift.x;VERTEX.z-=UV.y*shift.y;}
    }
    if(f==25.){
        float a=running?.45:2.79;
        vec2 shift=vec2(cos(a)*UV.x-sin(a)*UV.y,sin(a)*UV.x+cos(a)*UV.y)-UV;
        VERTEX.y+=shift.y;
        VERTEX.z-=shift.x;
    }
    if(f==22.){
        VERTEX.y+=.043*wind*sin(UV.y*3.14159265)*sin(2.2*TIME+UV.x*5.+UV.y*4.);
    }
    site=VERTEX;
    normals=NORMAL;
}
float oval(vec2 d,vec2 span){
    vec2 p=d/span;
    return 1.-smoothstep(.28,1.,dot(p,p));
}
void fragment(){
    float f=floor(COLOR.a*255.+.5);
    float metal=float(f==1.||f==2.);
    float brass=float(f==2.);
    float enamel=float(f==3.);
    float earth=float(f==4.);
    float wood=float(f==6.);
    float foliage=float(f==7.);
    float signboard=float(f==8.);
    float river=float(f==10.);
    float water=float(f>=15.&&f<=17.);
    float nightlight=float(f>=18.&&f<=20.);
    float glow=float(f==5.)+nightlight*channel(lights,f-18.);
    float bridge=float(f==21.);
    vec2 st=mix(UV,vec2(UV.y*.811,UV.x),wood);
    vec4 a=texture(grain,st*vec2(.57,.84));
    vec4 b=texture(grain,st*1.711+vec2(.22,.15));
    float speckle=(a.r-.5)*.38+(a.g-.5)*.36+(b.a-.5)*.47;
    float vein=(a.b-.5)*.52+(b.b-.5)*.35;
    float texture_gain=mix(speckle,vein+.39*speckle,wood);
    float oxide=metal*smoothstep(.63,.91,.58*a.r+.42*a.g+.15*(a.b-.5));
    float roof=step(10.96,site.x)*step(site.x,17.65)*step(site.z,-1.08)*step(-6.94+.5015*max(0.,site.x-12.625),site.z);
    float damp=(1.-roof)*wet;
    float along_wall=min(min(abs(site.x-10.95),abs(site.x-17.65)),min(abs(site.z+1.08),abs(site.z+6.94-.5015*max(0.,site.x-12.625))));
    float rim=1.-smoothstep(.03,.31,along_wall);
    float shade=oval(site.xz-vec2(12.1,-5.7),vec2(.833,.829))+oval(site.xz-vec2(14.4,-4.88),vec2(.847,.831))+oval(site.xz-vec2(16.6,-3.48),vec2(.863,.816));
    shade+=oval(site.xz-vec2(12.1,-1.57),vec2(1.235,.745))+oval(site.xz-vec2(16.6,-1.69),vec2(.748,1.046));
    float occlusion=(1.-smoothstep(.037,.271,abs(site.y-.19)))*clamp(.58*shade+.38*rim,0.,.75)*roof;
    vec3 paint=COLOR.rgb*(1.+texture_gain*(.56+.31*earth+.17*wood-.25*enamel));
    paint=mix(paint,vec3(.175,.435,.387),oxide*(.36+.5*brass));
    paint*=1.-.2*damp-.09*metal*oxide;
    paint*=1.-occlusion;
    paint*=1.-nightlight*.19*(1.-glow);
    float shimmer=0.;
    if(river>.5){
        vec4 drift=texture(grain,site.xz*vec2(.79,.43)+vec2(0.,-TIME*.096));
        shimmer=smoothstep(.58,.93,drift.r+.173*sin(site.z*22.+drift.g*14.-TIME*3.3));
        paint=mix(vec3(.107,.353,.353),vec3(.345,.689,.629),drift.g)+.22*shimmer;
    }
    if(water>.5){
        shimmer=.42+.39*sin(UV.y*21.-TIME*14.);
        paint=COLOR.rgb*(.82+.24*shimmer);
    }
    float warm=.035+roof*.11;
    vec3 radiance=warm*vec3(1.,.84,.64)*paint+(.68*glow+.23*shimmer+.048*foliage)*COLOR.rgb;
    if(f==11.&&running){radiance+=.46*COLOR.rgb;}
    if(bridge>.5){
        if(linking){radiance+=COLOR.rgb*(.45+.25*cos(TIME*9.+site.x*16.));}
        else {paint*=.64;}
    }
    if(fine){
        float atten=1.-smoothstep(.014,.054,max(fwidth(st.x),fwidth(st.y)));
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec3 s=cross(dy,NORMAL),t=cross(NORMAL,dx);
        float det=dot(dx,s);
        vec3 grad=sign(det)*(s*dFdx(texture_gain)+t*dFdy(texture_gain));
        NORMAL=normalize(NORMAL-atten*(1.-max(max(glow,signboard),water))*.0021*grad/max(.0000001,abs(det)));
    }
    if(signboard>.5){
        vec3 ink=texture(signage,UV).rgb;
        paint=ink*.53;
        radiance=ink*.68;
    }
    ALBEDO=OUTPUT_IS_SRGB?max(paint,vec3(.001)):pow(max(vec3(.001),paint),vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?radiance:pow(max(vec3(.001),radiance),vec3(2.));
    METALLIC=metal*(.56-.24*oxide);
    ROUGHNESS=clamp(.73-.38*metal+.13*earth-.27*enamel-.48*river-.2*damp+.11*texture_gain,.18,.94);
    SPECULAR=.20+.21*metal+.23*river+.12*enamel;
}
