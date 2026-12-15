shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// Corollas release flecks with two fine wings. They are anchored to the
// authored individual blossom, not to the camera; long gusts carry them
// across the flower beds. Rare moon lilies release silvery seeds at night.
uniform vec4 passage; // movement time, wind, night, rain
uniform vec3 density; // lifting breeze, flower mist, strength
varying float strength;
varying vec3 petals;
varying float twist;
varying float wing;

void vertex() {
    vec4 grain_key=INSTANCE_CUSTOM;
    vec3 anchor=MODEL_MATRIX[3].xyz;
    float t=passage.x;
    float life=fract(t*(.094+.097*grain_key.y)+grain_key.x);
    float wave=6.283185*(life+grain_key.w);
    float sunseed=step(.51,grain_key.z)*(1.-step(.89,grain_key.z));
    float cave=step(.89,grain_key.z);
    float spread=1.-cave*.65;
    vec3 swing=vec3(sin(wave*1.03),.36*cos(wave*1.61),cos(wave+grain_key.y*4.));
    vec3 drift=swing*(.42+.59*grain_key.y)+vec3(3.21*passage.y*life,life*(2.43+grain_key.w)-1.44,.50*passage.y*life);
    drift+=vec3(2.07*life*life,.31*cos(wave),.95*life)*density.x;
    vec3 p=anchor+drift*spread;
    float d=distance(CAMERA_POSITION_WORLD,p);
    float age=smoothstep(.03,.24,life)*(1.-smoothstep(.72,.99,life));
    float close=smoothstep(.74,1.77,d)*(1.-smoothstep(8.42,16.3,d));
    float glint=.66+.34*cos(t*(1.9+grain_key.x)+grain_key.y*41.);
    float nocturne=sunseed*passage.z;
    strength=age*close*glint*(.61+.28*density.y+.21*nocturne)*(1.-passage.w*.84)*density.z;
    petals=mix(vec3(1.,.674,.235),vec3(1.,.92,.47),grain_key.w);
    petals=mix(petals,vec3(.30,.944,.937),max(nocturne,cave*.63));
    float size=(.055+.065*grain_key.w+.055*nocturne)*min(1.47,.76+.12*d)*spread;
    vec2 xy=VERTEX.xy*size;
    vec3 pos=p+INV_VIEW_MATRIX[0].xyz*xy.x+INV_VIEW_MATRIX[1].xyz*xy.y;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
    twist=wave+.77*grain_key.y; wing=step(.57,grain_key.y);
}
void fragment(){
    vec2 xy=UV*2.-1.;
    float d=dot(xy,xy);
    float core=1.-smoothstep(.016,.197,d);
    float bloom=1.-smoothstep(.0,.926,d);
    vec2 a=vec2(cos(twist),sin(twist));
    float along=abs(dot(xy,a));
    float width=abs(dot(xy,vec2(-a.y,a.x))-.075);
    float edge=max(.0,1.-width*5.8)*smoothstep(.04,.31,along)*(1.-smoothstep(.36,.88,along));
    ALBEDO=petals+vec3(.084,.139,.32)*core;
    ALPHA=strength*(core+.24*bloom*bloom+.51*wing*edge);
}
