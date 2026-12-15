shader_type spatial;
render_mode cull_disabled, specular_disabled;
// A shoulder-weighted leading edge with independently delayed dark primaries.
// Periods vary by bird. No alpha, shadow, second pass, texture, or TIME clock.
uniform float seconds;
uniform float weather;
void vertex(){
    float seed=INSTANCE_CUSTOM.x*6.283185;
    float active_wave=.5+.5*sin(seconds*(1.04+INSTANCE_CUSTOM.y*.38)+seed+sin(seed+seconds*.51)*.34);
    float stroke=smoothstep(.45-weather*.14,.83,active_wave);
    float phase=seconds*(15.09+INSTANCE_CUSTOM.z*3.17+weather*1.8)+seed;
    if (UV.x>.001){
        float arm=abs(VERTEX.x)-.046;
        float tip=smoothstep(.26,.75,arm);
        float spread=.605*sin(phase-tip*.91-UV.y*.31);
        float reach=.075*tip+.055*sin(phase*.39+UV.x);
        float tilt=reach+stroke*(spread+tip*.142*cos(phase-tip*.92));
        float s=sin(tilt),c=cos(tilt);
        float side=sign(VERTEX.x);
        float lift=VERTEX.y-.031;
        VERTEX.x=side*(.046+c*arm-s*lift);
        VERTEX.y=.031+c*lift+s*arm;
        VERTEX.z+=.035*UV.x*UV.y*sin(phase+1.31)*stroke;
        NORMAL.xy=vec2(c*NORMAL.x-side*s*NORMAL.y,c*NORMAL.y+side*s*NORMAL.x);
    }
    VERTEX.y+=.013*stroke*sin(phase-1.2);
}
void fragment(){
    vec3 col=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
    ALBEDO=col*.87;
    EMISSION=col*.105;
    ROUGHNESS=.77;
}
