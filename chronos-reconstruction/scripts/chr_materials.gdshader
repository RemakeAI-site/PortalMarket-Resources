shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Grain is data, not a colour image: bed / accretions / two gradient channels.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 palette=vec4(1.,1.,1.,0.);
uniform vec4 ellipse=vec4(0.);
uniform vec3 section=vec3(0.);
uniform int tier=2;
varying vec2 site;
varying vec2 panel;
varying vec2 span;
varying float elevation;

void vertex(){
    vec3 axis=abs(NORMAL);
    vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    elevation=at.y;
    if(ellipse.w>0.){
        // Unwrap the actual elliptical stone courses. A metric arclength
        // approximation and the exact joint coordinates keep both sides aligned.
        vec2 ring=vec2(VERTEX.x,max(0.,VERTEX.y-ellipse.x)/ellipse.y);
        float a=atan(ring.y,ring.x);
        float t=axis.z>.7 ? (length(ring)-ellipse.z) : VERTEX.z-section.z;
        float half_span=axis.z>.7 ? section.x : section.y;
        span=vec2(ellipse.z*PI/ellipse.w,half_span*2.);
        site=vec2(ellipse.z*a,t);
        panel=vec2(a*ellipse.w/PI,t/span.y);
    }else{
        // Art primitives are unit models. Keep the texture locked to each
        // shutter when it descends; never use world Y for its grain phase.
        vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
        bool top=axis.y>.71;
        bool side=axis.x>axis.z;
        panel=top ? VERTEX.xz : (side ? VERTEX.zy : VERTEX.xy);
        span=top ? size.xz : (side ? size.zy : size.xy);
        vec3 pin=MODEL_MATRIX[3].xyz;
        site=panel*span+vec2(pin.x+.31*pin.z,pin.z-.45*pin.x);
    }
}
float stripe(float d,float w,float aa){
    return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
    vec2 uv=site*vec2(.967,1.113);
    vec4 bed=texture(grain,uv);
    vec2 broad=vec2(.5);
    if(tier>0){
        broad=texture(grain,vec2(.31*uv.x+.14*uv.y,.27*uv.y-.18*uv.x)).rg;
    }
    vec2 cell=panel;
    bool curved=ellipse.w>0.;
    if(curved) cell.x=fract(cell.x)-.5;
    vec2 border=(vec2(.5)-abs(cell))*span;
    float edge=max(0.,min(border.x,border.y));
    float px=clamp(max(length(dFdx(site)),length(dFdy(site))),.0005,.125);
    float crisp=1.-smoothstep(.012,.065,px);
    float bevel=min(.023,min(span.x,span.y)*.084);
    float lip=(1.-smoothstep(.001,bevel+.58*px,edge))*crisp;
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float cloud=bed.g*.57+broad.y*.43;
    vec3 ink=curved ? COLOR.rgb*vec3(1.13,1.11,1.12) : palette.rgb;
    vec3 glow=vec3(0.);
    float metal=0.;
    float rough=.82;
    float bump=.065;

    if(palette.w<.5){
        float pits=1.-smoothstep(.05,.37,bed.r);
        float strata=1.+(bed.r-.5)*.51+(broad.x-.5)*.41-.155*pits;
        ink*=strata;
        ink=mix(ink,vec3(.39,.46,.467),smoothstep(.615,.88,cloud)*.32);
        ink*=.80+.20*smoothstep(-.02,.58,elevation);
        ink*=1.-.24*lip+.13*stripe(edge-bevel,bevel*.35,.003+px*.5)*crisp;
        rough=.93-.18*bed.g;
        bump=.18;
        if(curved){
            // Inlaid brass rails, a lozenge on every voussoir and a ribbed
            // soffit. The existing per-face colours and masonry joints survive.
            float dy=abs(cell.y);
            float dx=abs(cell.x);
            float a=min(.12,px*.62/span.y+.003);
            float joint=(1.-smoothstep(.004,.027+px,border.x))*crisp;
            ink*=1.-.36*joint;
            float brass=stripe(dy-.353,.022,a);
            float channel=stripe(dy-.353,.049,a);
            float lozenge=dx*1.03+dy*1.43;
            float socket=1.-smoothstep(.235-a,.235+a,lozenge);
            float jewel=1.-smoothstep(.178-a,.178+a,lozenge);
            float facet=1.-smoothstep(.082-a,.082+a,lozenge);
            vec3 gilt=vec3(.98,.685,.34)*(.79+.39*cloud);
            vec3 glaze=mix(vec3(.045,.15,.226),vec3(.146,.50,.524),.75*bed.g+.25);
            ink=mix(ink,vec3(.17,.14,.132),channel*crisp);
            ink=mix(ink,gilt,max(brass*crisp,socket));
            ink=mix(ink,glaze,jewel);
            ink=mix(ink,vec3(.88,.965,.82),facet);
            metal=.38*max(brass*crisp,socket-jewel);
            rough=mix(rough,.366,max(brass*crisp,socket));
            glow+=gilt*(.18*brass*crisp+.16*(socket-jewel)) + .09*jewel*glaze+vec3(.33,.51,.47)*facet;
        }
    }else if(palette.w<1.5){
        float tarnish=smoothstep(.574,.815,cloud);
        ink*=.72+.30*bed.r+.23*broad.x;
        ink=mix(ink,vec3(.104,.368,.348),.70*tarnish);
        ink+=vec3(.234,.187,.119)*lip;
        rough=.25+.18*bed.r+.28*tarnish;
        metal=.47-.22*tarnish;
        glow+=ink*(.125+.23*lip+.16*rim*rim);
    }else if(palette.w<2.5){
        ink*=.79+.31*bed.r+.11*broad.y;
        ink+=vec3(.054,.09,.079)*lip;
        rough=.227+.16*cloud;
        metal=.21;
        glow+=vec3(.04,.087,.134)*rim*rim;
        // Recessed navy doors of the closed lock, not text-bearing plates.
        if(span.x>1.8 && span.y>1.1){
            float chase=stripe(edge-.079,.011,.003+px*.5)*crisp;
            float kite=abs(cell.x)+abs(cell.y+.079)*.84;
            float frame=stripe(kite-.188,.008,.003+.31*px);
            ink*=.72+.28*smoothstep(.04,.098,edge);
            ink=mix(ink,vec3(.68,.442,.238)*(.75+.42*bed.g),max(chase,frame));
            ink=mix(ink,vec3(.09,.31,.324)*(.75+.42*bed.g),1.-smoothstep(.15,.168,kite));
            float pin=length((abs(cell)-.5)*span+vec2(.144));
            float stud=(1.-smoothstep(.025,.034+px,pin))*crisp;
            ink=mix(ink,vec3(.937,.677,.364),stud);
            glow+=vec3(.19,.125,.061)*frame;
        }
    }else{
        // Parchment: two ruled pages, interrupted strokes, a red seal.
        ink*=.87+.20*bed.r+.08*broad.x;
        if(min(span.x,span.y)<.05){
            // A stack of bound leaves, not another seal on the cut edge.
            float cut=span.x<span.y ? cell.x : cell.y;
            ink*=.80+.19*abs(fract(cut*5.)-.5)*crisp;
        }else{
            float page=abs(cell.x);
            vec2 sheet=vec2(page-.246,cell.y);
            float line=stripe(fract(sheet.y*15.+.5)-.5,.117,.045+px*20.);
            float writing=step(abs(sheet.x),.118+bed.g*.053)*step(abs(sheet.y),.315);
            ink*=1.-.46*line*writing*crisp-.32*stripe(page,.006,.003+px);
            ink*=1.-.19*stripe(edge-.021,.002,.001+px);
            float seal=length((cell-vec2(.318,.265))*span);
            ink=mix(ink,vec3(.58,.184,.128),1.-smoothstep(.032,.036+px,seal));
        }
        rough=.86;
    }

    if(tier>1){
        vec2 slope=(bed.ba-.5)*bump;
        vec3 N=NORMAL;
        vec3 T=abs(N.y)<.98 ? normalize(vec3(N.z,0.,-N.x)) : vec3(1.,0.,0.);
        NORMAL=normalize(N+T*slope.x+cross(N,T)*slope.y);
    }
    glow+=ink*(curved && ellipse.w!=16. ? .169 : .065);
    if(!OUTPUT_IS_SRGB){
        ink=pow(max(ink,vec3(0.)),vec3(2.2));
        glow=pow(max(glow,vec3(0.)),vec3(2.2));
    }
    ALBEDO=ink;
    METALLIC=metal;
    ROUGHNESS=rough;
    EMISSION=glow;
}
