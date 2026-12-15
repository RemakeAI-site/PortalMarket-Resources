shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Compatibility: one opaque draw per original batch. No generated tangents:
// signed normal slopes follow the same metre projection as the abrasion map.
uniform sampler2D finish : filter_linear_mipmap, repeat_enable;
uniform int layout_id = 0;
uniform int tier = 2;
varying vec3 station;
varying vec3 axis;
varying vec3 pigment;
varying vec4 stock;   // metal, roughness, copper fraction, original patina
varying vec4 stamp;   // surface class, lamp, bright brass, dirt susceptibility
// surface classes: powder coat 0, mortar 1, rolling stock 2, tread 3,
// ventilated stair nosing 4, glazed ceramic 5, cable jackets & rubber 6.
void vertex() {
    station=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    vec3 c=COLOR.rgb;
    float code=COLOR.a;
    float lamp=step(.91,code);
    bool gum=false;
    bool slots=false;
    bool porcelain=false;
    if (layout_id==1) {
        code=UV.y;
        lamp=step(.10,UV.x);
    } else if (layout_id==2) {
        float t=UV.x;
        code=t>.5 && t<1.5?.31:(t>2.5 && t<3.5?.47:0.);
        gum=t>1.5 && t<2.5;
        lamp=t>14. || (t>3.5 && t<4.5)?1.:0.;
        porcelain=t<.5 && c.r>.55 && c.b>.38 && c.g>.46;
    } else if (layout_id==3) {
        c=vec3(UV,UV2.x);
        float f=UV2.y;
        code=f>.9?.63:((f>.455 && c.r-c.b>.11)?.47:(f>.4?.31:0.));
        slots=f>.916 && f<.926;
        lamp=0.;
    }
    float brass=0.;
    float kind=0.;
    float soiling=1.;
    vec4 metal=vec4(.055,.51,0.,0.);
    if (layout_id==0 && code<.085 && c.r>.77 && c.g>.68 && c.b>.57) porcelain=true;
    if (gum) {
        kind=6.;
        metal=vec4(.004,.817,0.,0.);
        soiling=.32;
    } else if (porcelain) {
        kind=5.;
        metal=vec4(.015,.292,0.,0.);
        soiling=.118;
        c*=.889;
    } else if (code>.09 && code<.23) {
        kind=1.;
        metal=vec4(0.,.874,0.,0.);
        soiling=1.17;
    } else if (code>.23 && code<.55) {
        kind=2.;
        float cu=step(.386,code);
        float aged=smoothstep(.025,.132,c.g-c.r)*cu;
        // The cyan old collar and the bare copper pipe are different alloys.
        brass=max(cu*smoothstep(.735,.91,c.r),step(.27,c.r-c.b)*step(.51,c.g));
        float bright=smoothstep(.23,.70,c.g);
        metal=vec4(.48+.22*bright+.104*cu+.052*brass,.455-.145*bright-.091*brass,cu,aged);
        if (c.r>.64 && c.g<.336 && c.b<.22) {
            // Preserve the red pressure stem's coloured protective lacquer.
            metal=vec4(.09,.453,.19,0.);
            soiling=.55;
        }
        if (aged>.0) soiling=.84;
    } else if (code>.55 && code<.72) {
        kind=slots?4.:3.;
        metal=vec4(.434,.58,0.,0.);
    } else {
        float terracotta=smoothstep(.18,.35,c.r-c.b);
        metal=vec4(.063+.068*terracotta,.527,.211*terracotta,0.);
        if (c.r<.107 && c.b<.16) soiling=.14;
        if (c.r>.74 && c.g>.50 && c.b<.39) soiling=.31;
    }
    // Maintained tool and control faces lose much less coating than their
    // housings. Keep the outer castings noticeably older than the fittings.
    if (layout_id==2) soiling*=.63;
    pigment=c;
    stamp=vec4(kind,lamp,brass,soiling);
    stock=metal;
}

void fragment() {
    vec3 n=normalize(axis);
    vec3 q=abs(n);
    bool top=q.y>max(q.x,q.z);
    bool side=!top && q.x>q.z;
    // Per-fragment choice avoids interpolating across unrelated projections
    // on a smoothed elbow, cylindrical piston, cable or chamfer.
    vec2 uv=top?station.xz:(side?station.zy:station.xy);
    vec2 dd=fwidth(uv);
    float footprint=max(dd.x,dd.y);
    float close=1.-smoothstep(.007,.039,footprint);
    vec4 grain=texture(finish,uv*vec2(.813,1.14));
    vec4 scuff=grain;
    if (tier>0) {
        vec2 big=uv*vec2(.307,.196)+vec2(.27,.73);
        if (top) big=vec2(big.x*.8-big.y*.6,big.y*.8+big.x*.6);
        scuff=texture(finish,big);
    }
    vec3 c=pigment;
    float brass=stamp.z;
    float coat=stamp.x;
    float wear=stamp.w;
    float copper=stock.z;
    float verdigris=stock.w;
    float gloss=stock.x;
    float rough=stock.y;
    float exposure=clamp(n.y+.04,0.,1.);
    float base=1.-smoothstep(.03,.59,station.y+.28*(scuff.r-.48));
    float dirty=grain.r-.478;
    float streak=scuff.g-.482;
    float face=.45*dirty+.55*(scuff.r-.477);
    float chips=smoothstep(.64,.85,grain.r+.23*streak);
    float scrape=smoothstep(.71,.91,grain.g-.174*dirty)*close;
    float salt=smoothstep(.118,.293,face+.12*streak+.045*chips);
    float rust=(salt+.36*chips)*(1.-.52*brass);
    if (layout_id==2) rust*=.78-.43*exposure;
    float tarnish=clamp((rust*.79+verdigris*.66)*wear,0.,.945);
    float relief=.218;
    float oil=.0;
    vec2 slope=(grain.ba-vec2(.494));
    if (tier>0) slope+=.28*(scuff.ba-vec2(.494));
    c*=1.+wear*(.511*face+.173*streak+.193*(grain.g-.48));
    if (coat<.5) {
        // Weathered enamel: chipped pigment reveals old primer, not light.
        float bare=wear*(.23*salt+.36*chips+.53*scrape);
        c=mix(c,vec3(.396,.319,.257),bare*.71);
        gloss+=.32*bare;
        rough+=.124*salt-.174*bare;
        relief=.192*wear;
    } else if (coat<1.5) {
        // Split mineral aggregate on a cast plinth; fine pocks catch powder.
        float pit=smoothstep(.57,.864,grain.r-.18*grain.g);
        float grit=smoothstep(.64,.881,grain.g+.136*dirty);
        c*=.99+.47*dirty-.44*pit;
        c+=grit*vec3(.198,.16,.118);
        relief=.89;
        rough+=.105*pit;
    } else if (coat<2.5) {
        vec3 copper_salt=mix(vec3(.157,.319,.274),vec3(.315,.591,.511),scuff.r);
        vec3 scar=mix(vec3(.472,.227,.128),copper_salt,copper);
        c=mix(c,scar,.837*tarnish);
        c=mix(c,vec3(.675,.389,.207),verdigris*scrape*.49);
        gloss=mix(gloss,.073,tarnish);
        rough+=tarnish*.332;
        relief=.21+.255*tarnish;
        // Carbonised ring near the compressor drive and blue heat tint at
        // the actual feed collars. Controlled by position, not a tile stripe.
        if (tier>1 && layout_id==0 && station.z>1.515 && station.z<2.25 && station.y>.61 && station.y<3.12) {
            float in_tank=1.-smoothstep(.342,.381,min(abs(station.x-15.615),abs(station.x-19.918)));
            float band=abs(fract((station.y-.826)/.52+.5)-.5)*.52;
            float seat=(1.-smoothstep(.043,.12,band+.053*dirty))*in_tank;
            c=mix(c,c*vec3(.543,.59,.719),seat*.793);
            rough-=.072*seat;
        }
        // The ring welds only belong to the two horizontal pressure feeds,
        // not a grid or a repeated stripe across every part of the building.
        if (layout_id==0 && tier>0 && station.x< -9.44 && station.x> -13.04 && abs(station.z+6.54)<.145 && copper>.52) {
            float joint=station.x< -11.55?abs(station.x+12.105):abs(station.x+10.017);
            float feed=1.-step(.15,abs(station.y-(station.x< -11.55?1.553:1.13)));
            float line=joint+.009*dirty;
            float heat=(1.-smoothstep(.006,.072,line))*feed*close;
            float bead=(1.-smoothstep(.004,.013,line))*feed*close;
            float ripple=sin(353.*(uv.y+.003*grain.r));
            c=mix(c,vec3(.262,.197,.233),.566*heat);
            c+=vec3(.356,.244,.155)*bead*(.895+.275*ripple);
            slope.y+=bead*ripple*.81;
            rough+=heat*.116;
        }
    } else if (coat<4.5) {
        vec2 m=vec2(uv.x+uv.y,uv.x-uv.y)*6.1;
        vec2 p=fract(m)-.5;
        vec2 o=abs(p);
        if (coat>3.5) {
            // Depth-writing recessed grille including the vertical stair skirt.
            vec2 v=abs(fract(uv*vec2(9.31,15.63))-.5);
            float slot=1.-smoothstep(.258,.377,max(v.x*.868,v.y*1.15));
            float lip=smoothstep(.229,.323,v.y)*(1.-smoothstep(.313,.41,v.y))*step(v.x,.34);
            c*=1.+close*(-.716*slot+.248*lip);
            rough+=.113*slot;
        } else {
            // Two knurled chevrons. Keep the alternating light/dark flanks
            // below one pixel very low contrast instead of making them sparkle.
            float d=length(p*vec2(3.04,9.61));
            float e=length((vec2(.5)-o)*vec2(9.61,3.04));
            float line=1.-smoothstep(.62,1.03,min(d,e));
            float sun=(d<e?p.y:-sign(p.x)*(.5-o.x))*7.13;
            c*=1.+close*line*(.183+.411*sun);
            slope.y+=close*line*sun*.52;
            rough-=close*.117*line;
        }
        oil=smoothstep(.432,.713,scuff.r+.11*dirty)*.47;
        c=mix(c,c*vec3(.722,.766,.781),oil);
        rough-=.19*oil;
    } else if (coat<5.5) {
        relief=.063;
        rough+=.067*face;
    } else {
        relief=.134;
        rough+=.048*face;
    }
    float grit=clamp((base*.31+exposure*.103)*(.67+.91*face)*wear,0.,.395);
    if (coat>2.5 && coat<4.5) {
        // The mineral plume only reaches the threshold. At a protected
        // station the graphite tread must stay distinct from the sand.
        float opening=smoothstep(1.99,2.99,station.z);
        if (station.x>0.) opening=smoothstep(.69,1.69,station.z);
        grit*=.112+.46*opening;
    }
    c=mix(c,vec3(.692,.469,.316),grit);
    c+=vec3(.17,.164,.132)*scrape*gloss;
    gloss*=1.-grit;
    rough+=.29*grit+.233*wear*face-.156*scrape*gloss;
    if (tier>0) {
        vec3 g=top?vec3(slope.x,0.,slope.y):(side?vec3(0.,slope.y,slope.x):vec3(slope,0.));
        NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(g-n*dot(n,g))*relief*close);
    }
    // Subtle skylight rim, clipped masked lamps; directional illumination,
    // actual shadows, GGX and sky still supply the primary specular response.
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float ambient=layout_id==2?.269:.107;
    vec3 bounce=c*(ambient+gloss*.103);
    bounce+=vec3(.162,.21,.232)*(gloss+.19*oil)*(.107+.91*rim*rim);
    if (tier>0 && coat>1.5 && coat<2.5) {
        vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
        float skyline=1.-smoothstep(.043,.17+.44*rough,abs(ray.y-.112));
        vec3 belt=mix(vec3(.111,.144,.157),c*vec3(.233,.216,.179),copper);
        bounce+=belt*(.10+.96*skyline)*gloss*(1.-.64*rough);
    } else if (coat>4.5 && coat<5.5) {
        bounce+=c*.146;
    }
    c*=1.-ambient*.73;
    if (stamp.y>.5) {
        float current=layout_id==2?.909:(layout_id==1?.849:.981);
        bounce=pigment*(current+.062*face)+vec3(.018,.019,.008);
        c=pigment*.167;
        gloss=0.;
        rough=.29;
    }
    c=clamp(c,vec3(.007),vec3(.994));
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?bounce:pow(bounce,vec3(2.2));
    ROUGHNESS=clamp(rough,.182,.975);
    METALLIC=clamp(gloss,.0,.917);
    SPECULAR=.344+.149*gloss;
}
