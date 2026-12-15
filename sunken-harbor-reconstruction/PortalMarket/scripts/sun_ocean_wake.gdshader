shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Local strips only. A small pair of moored skiffs part the tidal stream;
// on the outer roadstead a second, sparser pair follow the moving hulls.
uniform sampler2D short_waves:filter_linear_mipmap,repeat_enable;
uniform vec4 ocean; // as on sea
uniform float illumination=1.;
uniform float cutoff=35.;
varying float wash;
varying vec2 strip;
void vertex(){
    vec2 p=VERTEX.xz;
    float fetch=smoothstep(0.,13.,max(abs(p.x)-22.5,abs(p.y+8.5)-22.));
    float swell=mix(.028+.018*ocean.z+.014*ocean.w,.32+.27*ocean.z+.29*ocean.w,fetch);
    swell*=1.-smoothstep(33.,52.,max(abs(p.x),abs(p.y+8.)));
    vec4 phase=p.x*vec4(.606,-.352,1.358,.962)+p.y*vec4(.410,.891,-.524,2.232)
        -vec4(137.,189.,274.,326.)*.00872664625997*ocean.x;
    vec4 s=sin(phase);
    VERTEX.y=ocean.y+.011+dot(s+.22*s*s-.11,vec4(.49,.26,.157,.093))*.9009009*swell;
    wash=mix(.32+.27*ocean.z,.65,fetch);
    if(fetch<.5)wash*=1.-smoothstep(cutoff-6.,cutoff,distance(CAMERA_POSITION_WORLD.xz,p));
    strip=vec2(UV.x*2.-1.,UV.y);
}
void fragment(){
    vec2 p=strip;
    vec4 noise=texture(short_waves,vec2(p.x*.66,p.y*1.18)-vec2(6.,118.)*ocean.x/720.);
    float x=abs(p.x+.076*(noise.g-.5));
    float line=.157+.59*p.y;
    float fringe=1.-smoothstep(.01,.095+p.y*.096,abs(x-line));
    float centre=(1.-smoothstep(.045,line,x))*(1.-smoothstep(.01,.76,p.y));
    float arc=.44+.32*sin(p.y*56.-ocean.x*3.1154+noise.g*1.9);
    float shimmer=clamp(.14+.93*noise.b+1.53*(noise.a-.35),0.,1.);
    float end=smoothstep(.0,.17,p.y)*(1.-smoothstep(.3,1.,p.y));
    ALBEDO=vec3(.826,.986,.975)*illumination;
    ALPHA=clamp((fringe+centre*arc)*shimmer*end*wash,0.,.79);
}
