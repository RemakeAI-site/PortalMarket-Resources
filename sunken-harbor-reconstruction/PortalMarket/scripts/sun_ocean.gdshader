shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Harbour 07 | Windward Sound. One continuous sheet. Shoreline depth is the
// role 01 terrain survey, NOT a back-buffer/depth read. All lighting is local.
uniform sampler2D chart : filter_linear_mipmap, repeat_disable;
uniform sampler2D short_waves : filter_linear_mipmap, repeat_enable;
uniform vec4 ocean; // local wave seconds, tide, wind, squall
uniform vec3 air_top : source_color = vec3(.24,.57,.80);
uniform vec3 air_line : source_color = vec3(.81,.89,.88);
uniform vec3 key_light : source_color = vec3(1.,.92,.74);
uniform vec3 key_dir = vec3(-.49,.45,-.747);
uniform int grade = 2;
varying vec3 sound;
varying vec4 train;
varying float offshore;
const vec4 speed = vec4(137.,189.,274.,326.) * .00872664625997;
const vec4 wave_x = vec4(.606,-.352,1.358,.962);
const vec4 wave_z = vec4(.410,.891,-.524,2.232);
const vec4 power = vec4(.49,.26,.157,.093);
void vertex() {
    // Wind fetch changes smoothly outside the harbour. Densely tessellate
    // only the 48-m port square. The last strips reach the visible horizon.
    vec2 p = VERTEX.xz * 45.;
    vec2 k = max((abs(p)-41.)*.25,vec2(0.));
    vec2 shoulder = max(abs(p)-27.,vec2(0.));
    p += sign(p)*(shoulder*shoulder*.067+k*k*k*k*1050.);
    p.y -= 8.;
    float fetch = smoothstep(0.,13.,max(abs(p.x)-22.5,abs(p.y+8.5)-22.));
    float swell = mix(.028+.018*ocean.z+.014*ocean.w,.32+.27*ocean.z+.29*ocean.w,fetch);
    float detail = 1.-smoothstep(33.,52.,max(abs(p.x),abs(p.y+8.)));
    swell *= detail;
    vec4 phase = p.x*wave_x+p.y*wave_z-speed*ocean.x;
    vec4 s = sin(phase);
    vec4 slope = cos(phase)*(1.+.44*s)*power;
    float y = dot((s+.22*s*s-.11), power);
    float scale = swell*.9009009;
    sound = vec3(p.x,ocean.y+y*scale,p.y);
    train = vec4(-dot(slope,wave_x)*scale,-dot(slope,wave_z)*scale,y*.90*detail,(s.x*.52+s.y*.36)*detail);
    offshore = fetch;
    VERTEX=sound;
    // The last rim visually converges on eye height, so no strip of the
    // artificial ground hemisphere appears above the distant sea when high
    // on the lantern gallery. The physical/near surface is unchanged.
    float radius = length(p - CAMERA_POSITION_WORLD.xz);
    VERTEX.y=mix(VERTEX.y,CAMERA_POSITION_WORLD.y,smoothstep(475.,1050.,radius));
    // Compress only far DEPTH, never XY. Lighthouses still silhouette
    // against the true horizon, not the visible edge of a 136 m plane.
    vec4 clip = PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
    // Godot 4.7 reversed Z: far plane -w on Compatibility, 0 elsewhere.
    clip.z = max(clip.z,CLIP_SPACE_FAR*clip.w+.000004*clip.w);
    POSITION=clip;
}
void fragment() {
    vec2 p=sound.xz;
    float age=ocean.x;
    float gale=ocean.w;
    float wind=ocean.z;
    float fetch=offshore;
    float chop=.43+.34*wind+.41*fetch+.26*gale;
    vec3 eye=CAMERA_POSITION_WORLD-sound;
    float d=length(eye);
    vec3 view=eye/max(.001,d);
    float range=1.-smoothstep(22.,97.,d);
    vec2 zone=vec2(p.x,p.y+8.);
    vec2 atlas=zone*1.;
    vec2 excess=max(abs(atlas)-24.,vec2(0.));
    atlas-=sign(atlas)*excess*excess/(8.+excess);
    vec4 bank=texture(chart,atlas/64.+.5);
    float depth=max(.0,sound.y+4.*bank.r*bank.r);
    float reef=1.-smoothstep(3.6,8.6,length(vec2((p.x-16.)*.9,p.y+23.9)));
    float lee=bank.b*(1.-.44*gale);

    float flow=age/720.;
    // Commensurate frequencies prevent accumulated-time jitter on WebGL.
    vec4 t0=texture(short_waves,p*vec2(.109,.138)-flow*vec2(19.,13.));
    vec2 offset0=vec2(-.169*p.y+.101*p.x,.129*p.x+.169*p.y);
    vec4 t1=texture(short_waves,offset0+flow*vec2(28.,-32.)+(t0.rg-.5)*.037);
    vec2 slopes=(t0.rg-.5)+vec2(t1.r+t1.g-1.,t1.g-t1.r)*.46;
    float rings=t1.b;
    float grit=t0.a*.56+t1.a*.44;
    if(grade>0) {
        vec4 curl=texture(short_waves,p*vec2(.014,.022)-flow*vec2(11.,8.));
        slopes+=curl.rg*fetch*.80-fetch*.4;
        grit=mix(grit,curl.a,.32*fetch);
        vec4 cap=texture(short_waves,p*vec2(.368,.478)-flow*vec2(42.,23.)+(t1.rg-.5)*.027);
        slopes+=(cap.rg-.5)*.46;
        rings+=cap.b*.57;
        grit=mix(grit,cap.a,.28);
    }
    // Ramp toward opaque transmission before a shallow ray could escape
    // the finite physics shelf. The irregular swash mask hides its cutoff.
    vec2 probe=zone-view.xz*min(6.,depth/max(.06,view.y));
    vec2 border=vec2(26.,25.)-abs(probe);
    float drop=1.-smoothstep(1.1,5.0,min(border.x,border.y)+grit*1.3+.34*train.z);
    float fade=(1.-smoothstep(.18,5.,min(26.-abs(zone.x),25.-abs(zone.y))));
    drop=max(drop,fade);
    float ink=depth+drop*(1.92+.61*train.w);
    float shallows=1.-smoothstep(.22,2.85,ink);
    float blue=smoothstep(.22,2.96,ink);
    vec2 tilt=(train.xy+slopes*chop*.69)*(1.-.28*lee)*(1.-.81*smoothstep(28.,84.,d));
    vec3 n=normalize(vec3(tilt.x,1.,tilt.y));
    vec3 refl=reflect(-view,n);
    float facing=clamp(dot(view,n),0.,1.);
    float glancing=1.-facing;
    float fresnel=.052+.72*glancing*glancing*glancing*glancing;
    float illumination=clamp(.20+.94*dot(air_line,vec3(.26,.54,.20))+.16*key_light.g,.21,1.13);
    // Through-colour / absorption. Reef is turquoise and more transmissive;
    // the leeward alleys grey into mineral jade instead of a global blue tint.
    float marbling=clamp((grit-.50)*1.6+.23*train.w+.50,.0,1.);
    vec3 bank_green=mix(vec3(.052,.551,.582),vec3(.148,.780,.773),marbling);
    vec3 tide_blue=mix(vec3(.012,.200,.325),vec3(.023,.460,.537),marbling);
    vec3 body=mix(bank_green,tide_blue,blue);
    body=mix(body,vec3(.10,.73,.754)+marbling*vec3(.09,.067,.051),reef*.54*(1.-drop));
    body=mix(body,vec3(.031,.190,.337)+marbling*vec3(.01,.129,.107),fetch*.75);
    body*=illumination*(1.-.36*lee)*(1.-gale*.27);
    body+=vec3(.023,.078,.061)*(1.+train.z)*illumination;
    // Analytic skydome and a broad cloudy band. No scene colour readback,
    // planar camera or SSR. Ripples break both the reflection and sun track.
    float reflected_altitude=clamp(refl.y*1.21+.13,0.,1.);
    vec3 reflection=mix(air_line,air_top,reflected_altitude);
    reflection*=1.-.53*lee;
    float cloud=smoothstep(.445,.703,t0.a+.055*train.z)*.27;
    reflection=mix(reflection,air_line,cloud);
    vec3 c=mix(body,reflection,fresnel);
    float glint=max(dot(refl,key_dir),0.);
    float fire=pow(glint,27.)*.22+pow(glint,460.)*1.27;
    fire*=(1.-.77*lee)*(1.-.82*gale);
    c+=key_light*fire;
    // Corrugations, thin rolling line at the waterline, isolated froth
    // at piles, a separate rougher crest signal in the outer fetch.
    float shore=max(.0,depth/max(.16,bank.a*1.75)+.21*(grit-.5)+.07*slopes.x);
    float wash=sin(shore*16.+age*2.146755+grit*4.+train.z);
    float bead=max(1.-smoothstep(.018,.113+grit*.075,shore),smoothstep(.75,.98,bank.g));
    float shoal=(1.-smoothstep(.12,.57+grit*.33,shore))*(.61+.39*wash);
    float skirt=smoothstep(.24,.95,bank.g)*(1.+train.z*.3);
    float contact=clamp(.86*bead+max(shoal,skirt),.0,1.);
    float cells=clamp(rings*1.08+t0.b*.60+3.44*(grit-.515),.0,1.);
    float breaker=smoothstep(.55-.14*gale,.915,train.z+grit*.135);
    float caps=breaker*(.66*fetch+.35*gale)*(.16+.84*cells);
    float foam=clamp(contact*(.08+.79*cells)+bead*.15+caps,.0,1.);
    vec3 white=mix(vec3(.9,.994,.932)*illumination,air_line,.32);
    c=mix(c,white,foam);
    c+=vec3(.04,.12,.108)*rings*shallows*(1.-lee);
    // Apparent depth follows incidence. Preserve submerged silhouettes and
    // let the sandy bottom sell the colour; no blue glass at the horizon.
    float alpha=mix(.32,.973,smoothstep(.0,3.04,ink));
    alpha=mix(alpha,min(alpha,.38+blue*.14),reef*.94);
    alpha=mix(alpha,1.,max(drop,fetch));
    alpha=mix(alpha,1.,clamp(.77*fresnel+fire+foam*.91+gale*.085,0.,1.));
    if(view.y<0.) {
        c=mix(vec3(.022,.37,.393)*illumination,air_line,.3+rings*.44);
        alpha=.43+.29*cells;
    }
    // Salt haze close to horizon. Sky and horizon colours follow weather.
    c=mix(c,air_line,.03*(1.-range)+smoothstep(25.,132.,d)*.36+smoothstep(120.,775.,d)*.61);
    if(!OUTPUT_IS_SRGB) c=pow(max(c,vec3(0.)),vec3(2.2));
    ALBEDO=c;
    ALPHA=alpha;
}
