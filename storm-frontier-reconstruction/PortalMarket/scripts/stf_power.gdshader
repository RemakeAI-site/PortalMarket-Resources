shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Plume/Diadem: opaque PBR castings and luminescent enamel in one pass.
// Metric UVs plus UV2.x (track), UV2.y (height, wave distance or stop).
uniform sampler2D casting : repeat_enable,filter_linear_mipmap;
uniform float charge : hint_range(0.,1.)=0.;
uniform float active : hint_range(0.,1.)=0.;
uniform float wave : hint_range(0.,1.)=0.;
uniform float segment=0.;
uniform vec3 route=vec3(.39,.76,1.);
uniform float from_a : hint_range(0.,1.)=0.;
uniform float wetness : hint_range(0.,1.)=.52;
uniform float detail : hint_range(0.,1.)=1.;
varying vec3 worldp;
void vertex() {
    worldp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
    float kind=floor(COLOR.a*16.+.5);
    float copper=float(kind==3.);
    float nickel=float(kind==2.);
    float metal=copper+nickel;
    float ceramic=float(kind==4.);
    float rubber=float(kind==5.);
    float coat=float(kind==1.);
    float stone=float(kind==0.);
    float amber=float(kind==6.);
    float corona=float(kind==7.);
    vec2 p=UV*vec2(.81,.64);
    vec4 c=texture(casting,p);
    vec4 d=texture(casting,vec2(.59*worldp.x+.48*worldp.z-.17*worldp.y,.34*worldp.y-.18*worldp.x+.25*worldp.z));
    float near_face=1.-smoothstep(.007,.031,max(fwidth(p.x),fwidth(p.y)));
    float deposit=smoothstep(.57,.84,.42*c.g+.58*d.g+.16*(c.r-.44));
    float rain=(.34+.42*d.b+.24*c.g)*wetness;
    float droplet=c.a*rain*near_face*detail;
    float abrasion=c.r-.46;
    float oxide=c.b-.48;
    float pits=d.g-.46;
    float scale=.43*abrasion+.21*oxide+.17*pits;
    vec3 surface=COLOR.rgb*(1.+scale*(.67+.34*metal+.47*stone));
    surface=mix(surface,vec3(.17,.48,.44),deposit*copper*.71);
    surface=mix(surface,vec3(.50,.315,.17),deposit*nickel*.35);
    surface=mix(surface,vec3(.49,.56,.58),coat*smoothstep(.737,.914,c.r+.21*pits)*.53);
    surface*=1.-rain*(.12+.18*stone-.06*ceramic);
    surface+=vec3(.072,.095,.102)*droplet;
    float track=floor(UV2.x+.5);
    float t=UV2.y;
    float light=amber*.76;
    float glow=0.;
    if (track>.5) {
        if (track<1.5) {
            // Prism and rotating basket.
            glow=.26+.26*charge+.16*active+.25*wave;
        } else if (track<2.5) {
            // Real normalized fill, not a forever-looping animation.
            float band=1.-smoothstep(charge-.016,charge+.016,t);
            glow=.062+.78*band;
        } else if (track<3.5) {
            // The five physical windows advance one by one.
            glow=.094+.84*active*(1.-smoothstep(segment-.18,segment+.18,t+.5));
        } else {
            // A path goes quiet while B is selected; the trunk adopts its hue.
            float strength=track==5.?from_a:1.;
            vec3 tint=track>4.5?route:surface;
            float crest=1.-smoothstep(.04,.235,abs(fract(t*.26-TIME*.71)-.5));
            float train=crest*wave*strength;
            surface=mix(tint,vec3(.76,.98,1.),train*.69);
            glow=.165+.075*active*strength+.205*charge*strength+.676*train;
            if(track>4.5) glow+=.076;
        }
    }
    // Local brightness is bounded, no weather flash or screen-space glow pass.
    surface=mix(surface,surface*min(.31+.83*glow,1.12),corona);
    surface=clamp(surface,vec3(.003),vec3(1.));
    ALBEDO=OUTPUT_IS_SRGB?surface:pow(surface,vec3(2.2));
    EMISSION=ALBEDO*(.034+light+corona*glow*.84);
    METALLIC=metal*(.61-.32*deposit)+.142*coat;
    ROUGHNESS=clamp(.65-.254*metal-.22*ceramic+.195*stone+.14*rubber-.251*rain-.16*droplet+.205*deposit+.09*scale,.18,.96);
    SPECULAR=.245+.17*metal+.11*ceramic+.065*droplet;
    // Detail bump from the surface gradient avoids tangent attributes.
    float height=(.65*abrasion+.17*oxide+.32*droplet+.09*pits)*near_face;
    vec3 ex=dFdx(VERTEX),ey=dFdy(VERTEX);
    vec3 qx=cross(ey,NORMAL),qy=cross(NORMAL,ex);
    float det=dot(ex,qx);
    vec3 delta=(qx*dFdx(height)+qy*dFdy(height))*sign(det);
    NORMAL=normalize(NORMAL-delta*(.0017+.0013*stone)*detail/max(.0000001,abs(det)));
}
