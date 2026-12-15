shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://scripts/stf_surfaces_stone.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float wetness : hint_range(0.,1.)=.57;
uniform bool distant=false;
uniform bool fine=true;
varying vec3 wp;
varying vec3 wn;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=normalize(wn);
    float slot=COLOR.a;
    float mineral=step(.13,slot)*(1.-step(.435,slot));
    float alloy=step(.43,slot)*(1.-step(.59,slot));
    float leaf=step(.61,slot);
    float light=mineral*smoothstep(.22,.31,slot);
    vec3 col=COLOR.rgb;
    float shine=.862;
    float gleam=.201;
    float flake=.5;
    float rain=wetness;
    if(!distant){
        vec3 grad;
        vec4 chip=storm_rock(wp,n,grad);
        vec3 stone=col;
        float grit=0.;
        if(fine){
            vec2 face=vec2(dot(wp,vec3(.701,.013,.745)),dot(wp,vec3(.168,.914,-.431)));
            vec4 flecks=texture(grain,face*.889+vec2(.196,.037));
            grit=.54*(flecks.b-.5)+.43*(flecks.a-.5);
            grad+=(flecks.rgr-.5)*.124;
        }
        rain=storm_cliff(stone,wp,n,chip,wetness,grit,shine,gleam);
        vec3 graze=grad-dot(grad,n)*n;
        NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*graze*(.587-.437*mineral-.19*leaf-.09*rain));
        flake=chip.b;
        col=mix(stone,col*(.97+.19*grit),clamp(mineral+alloy+leaf,0.,1.));
        col=mix(col,vec3(.218,.433,.398),alloy*.54*smoothstep(.49,.81,chip.a));
    }else{
        // Distant terraces are matte, one lookup; same tilted mineral influence.
        vec2 face=vec2(dot(wp,vec3(.174,.032,.093)),wp.y*.21);
        vec4 farfield=texture(grain,face);
        float cut=smoothstep(-13.,6.,wp.y);
        col*=1.+(farfield.b-.5)*.40;
        col*=(.766+.231*cut)*(.945+.126*max(n.y,0.));
        col*=1.-.109*rain*(1.-mineral);
    }
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    if(mineral>.5)col=storm_prism(wp,col,rim*rim,flake,.61);
    float phase=.52+.48*sin(.89*TIME+dot(wp,vec3(.61,-1.23,.39)));
    float strike=step(.351,slot)*mineral;
    float run=phase*phase;
    vec3 energy=COLOR.rgb*(.057*mineral+light*(.267+.154*phase+strike*(.10*run*run-.079)));
    ROUGHNESS=clamp(mix(shine,.321+.166*rim-.11*rain,mineral)-.145*alloy+.089*leaf,.184,.959);
    SPECULAR=gleam+.111*mineral;
    METALLIC=.51*alloy+.078*mineral;
    col=clamp(col,vec3(.018),vec3(.985));
    ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?energy:pow(energy,vec3(2.2));
}
