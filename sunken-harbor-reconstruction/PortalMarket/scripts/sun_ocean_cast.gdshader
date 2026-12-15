shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// One small surface for all rings and the individual ballistic beads.
// packet: time since hit / strength / active droplets / incident light.
uniform vec4 packet = vec4(0.,1.,14.,1.);
varying float visible_bead;
varying float kind;
void vertex() {
    float t=packet.x;
    float force=packet.y;
    float i=UV2.x;
    vec2 q=UV*2.-1.;
    kind=i;
    visible_bead=0.;
    if(i<.5) {
        VERTEX=vec3(q.x,.009,q.y)*vec3(force,1.,force);
    } else {
        float s=fract(i*.618034);
        float f=fract(i*.211325);
        float u=clamp((t-.082*s)/(.314+.292*f),0.,1.);
        float a=i*2.399963;
        float radius=(.028+u*(.21+.337*s))*force;
        float size=(.006+.014*f)*force;
        vec3 path=vec3(cos(a)*radius,u*(1.-u)*(.31+1.02*f)*force,sin(a)*radius);
        VERTEX=path+INV_VIEW_MATRIX[0].xyz*q.x*size+INV_VIEW_MATRIX[1].xyz*q.y*size*(1.+abs(2.*u-1.));
        visible_bead=step(i,packet.z)*smoothstep(.0,.072,u)*(1.-smoothstep(.78,1.,u));
    }
}
void fragment() {
    vec2 q=UV*2.-1.;
    float t=packet.x;
    float a=0.;
    vec3 foam=vec3(.86,.978,.963);
    if(kind<.5){
        float radius=length(q);
        float n=sin(q.x*26.+t*3.)*sin(q.y*18.-2.*t);
        float d=radius+.007*n-(.038+.795*t-.155*t*t);
        float band=1.-smoothstep(.002,.014+.01*t,abs(d));
        float echo=1.-smoothstep(.0,.029,abs(d+.138+.01*n));
        float centre=1.-smoothstep(.0,.21+t*.12,radius);
        float dark=1.-smoothstep(.005,.043,abs(d+.037));
        float white=band+.58*echo*smoothstep(.19,.37,t)+centre*(1.-smoothstep(.0,.57,t));
        a=(.87+.13*n)*max(white,dark*.47)*(1.-smoothstep(.33,1.34,t));
        foam=mix(vec3(.028,.34,.43),foam,clamp(white*2.3,0.,1.));
    } else {
        a=visible_bead*(1.-smoothstep(.15,1.,dot(q,q)));
    }
    ALBEDO=foam*packet.w;
    ALPHA=clamp(a,0.,1.);
}
