shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/stf_surfaces_cast.gdshaderinc"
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
varying float up;
void vertex() {
    up=(MODEL_NORMAL_MATRIX*NORMAL).y;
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
    vec4 d=c;
    if(detail>.5)d=texture(casting,vec2(.59*worldp.x+.48*worldp.z-.17*worldp.y,.34*worldp.y-.18*worldp.x+.25*worldp.z));
    float abrasion=c.r-.46;
    float pits=d.g-.46;
    float grain=.31*abrasion+.112*(c.b-.48)+.159*pits;
    vec3 surface=COLOR.rgb*(1.+grain*(.62+.31*metal+.379*stone));
    vec3 pbr=vec3(.614*metal+.109*coat,.633-.233*metal-.296*ceramic+.231*stone+.155*rubber,
                  .207+.164*metal+.16*ceramic);
    float relief=0.;
    if(kind>0.5 && kind<5.5){
        // Tight wrapping follows the physical sleeve UV; no world-space
        // crawl on the local rotating crown, letters or analogue needle.
        float turns=UV.y*181.+UV.x*39.;
        float braid=sin(turns)*rubber*(1.-smoothstep(.81,2.56,fwidth(turns)));
        float age=.53*c.g+.47*d.g+.073*(c.r-.44);
        surface*=1.+.093*braid;
        relief=storm_cast(surface,pbr,UV,up,wetness,vec4(copper,nickel,ceramic,rubber),
                          age,.00156*abrasion+.000621*braid);
    }else if(kind<.5){
        float damp=clamp((.55+.33*up+.432*pits)*wetness,0.,1.);
        surface*=mix(vec3(1.),vec3(.653,.757,.872),damp);
        pbr.y-=.318*damp;
        pbr.z+=.123*damp;
        relief=.00308*grain;
    }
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
    METALLIC=pbr.x;
    ROUGHNESS=pbr.y;
    SPECULAR=pbr.z;
    if(detail>.5)NORMAL=storm_relief(VERTEX,NORMAL,relief);
}
