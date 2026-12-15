shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// Local shafts and suspended ribbons of flower dust. Cross-section and
// orientation are computed from the actual light direction. Soft edges
// die out in each pocket; no fullscreen veil and no sampled scene depth.
uniform sampler2D silk : repeat_enable, filter_linear_mipmap;
uniform vec4 lamp;   // solar direction xyz and normalized beam intensity
uniform vec4 layer;  // visual time, morning, flower mist, night
varying float density;
varying float shaft_kind;
varying float offset;
varying vec3 ink;
void vertex(){
    vec3 p=MODEL_MATRIX[3].xyz;
    vec3 eye=CAMERA_POSITION_WORLD;
    vec4 anchor=INSTANCE_CUSTOM;
    float d=distance(p,eye);
    float gap=smoothstep(1.78,4.16,d)*(1.-smoothstep(17.,29.,d));
    float w=VERTEX.x;
    float s=VERTEX.y+.5;
    float phase=anchor.w*41.+layer.x*.34;
    vec3 pos;
    shaft_kind=anchor.z;
    offset=anchor.w;
    if(shaft_kind<.4){
        vec3 axis=lamp.xyz;
        vec3 side=cross(axis,p-eye);
        float pitch=dot(side,side);
        side*=inversesqrt(max(.0004,pitch));
        pos=p+axis*(s*anchor.y)+side*(w*anchor.x*(1.-.49*s)+.06*cos(phase));
        float angle=smoothstep(.133,.41,sqrt(pitch)/max(.001,d));
        density=gap*angle*lamp.w*(.096+.051*cos(phase*.74));
        ink=mix(vec3(1.,.772,.389),vec3(1.,.91,.709),anchor.w);
    } else {
        vec3 side=vec3(eye.z-p.z,0.,p.x-eye.x);
        side*=inversesqrt(max(.0004,dot(side,side)));
        pos=p+side*(w*anchor.x+.39*sin(phase))+vec3(.0,s*anchor.y+.095*sin(phase*.83),.0);
        float root=step(.85,shaft_kind);
        density=gap*(.052+.106*layer.y+.197*layer.z+.083*root*layer.w);
        ink=mix(vec3(.459,.691,.635),vec3(1.,.642,.244),layer.z);
        ink=mix(ink,vec3(.217,.558,.637),root*.77);
    }
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment(){
    vec2 local=UV*2.-1.;
    float drift=layer.x*.013;
    vec2 uv=UV+vec2(offset,.0);
    float x=abs(local.x), y=abs(local.y);
    float fade=(1.-smoothstep(.069,.968,x))*(1.-smoothstep(.139,.981,y));
    float alpha;
    if(shaft_kind<.4){
        vec2 breakage=texture(silk,uv*vec2(.13,.027)+vec2(drift*.17,.241)).gb;
        float side=.76*breakage.x+.24*breakage.y;
        float thin=smoothstep(.542,.78,texture(silk,uv*vec2(.21,.02)+vec2(.061-drift*.19,.889)).b);
        alpha=.22+.65*smoothstep(.31,.67,side)+thin*.257;
    } else {
        vec3 wave=texture(silk,uv*vec2(.516,.31)-vec2(drift,.141*drift)).rgb;
        alpha=smoothstep(.318,.75,.70*wave.r+.30*wave.g);
    }
    ALBEDO=ink;
    ALPHA=max(.0,fade*alpha*density);
}
