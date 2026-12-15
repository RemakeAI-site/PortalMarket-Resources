shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/stf_surfaces_stone.gdshaderinc"
uniform sampler2D striations : repeat_enable,filter_linear_mipmap;
uniform float wetness : hint_range(0.,1.)=.43;
uniform bool fine=true;
varying vec3 site;
varying vec3 up;
void vertex(){
    site=VERTEX;
    up=NORMAL;
}
void fragment(){
    vec3 p=site;
    vec3 n=normalize(up);
    vec3 color=COLOR.rgb;
    float rough=.838;
    float spec=.208;
    float metal=0.;
    float response=0.;
    float depth=1.-smoothstep(-15.,-.45,p.y);
    float cave=smoothstep(12.7,14.7,p.x)*(1.-smoothstep(18.34,20.33,p.x))*smoothstep(16.02,18.43,-p.z)*(1.-smoothstep(23.91,26.35,-p.z))*(1.-smoothstep(3.96,5.87,p.y));
    float rain=wetness*(1.-.91*cave);
    vec3 relief=vec3(0.);
    if(UV.x<.5){
        // Footpath: compressed slate ash in the middle; broken plates on
        // either side. UV.y is the baked route field, not a texture index.
        vec2 st=vec2(dot(p.xz,vec2(.933,.36)),dot(p.xz,vec2(-.36,.933)));
        vec4 cut=texture(fault,st*vec2(.226,.269));
        vec4 silt=texture(striations,p.xz*vec2(.098,.111)+vec2(.731,.621));
        vec4 loam=cut;
        if(fine){
            vec2 twin=vec2(.397*p.x-.313*p.z,.313*p.x+.397*p.z);
            loam=texture(fault,twin+vec2(.376,.034));
        }
        float low=silt.a-.5;
        float sway=clamp(.56+low+.472*(silt.r-.5),.17,.943);
        float fracture=mix(loam.b,cut.b,sway);
        float ash=0.;
        float glint=0.;
        if(storm_grade>1){
            vec4 fleck=texture(striations,st*1.387);
            ash=.073*(fleck.r-.5)+.095*(fleck.a-.5);
            glint=smoothstep(.704,.925,fleck.a+.32*(fracture-.48));
        }
        float way=UV.y+(.397*low+.198*(loam.b-.51))*(1.-.74*UV.y);
        float path=smoothstep(.18,.872,way);
        float plates=mix(loam.a,cut.a,sway);
        float nick=(1.-smoothstep(.081,.329,fracture))*(1.-.35*path);
        float scar=1.-smoothstep(.008,.22,cut.b+.12*low);
        float salt=smoothstep(.62,.834,fracture);
        float warm=smoothstep(.67,.894,plates+.21*low+.17*(color.r-color.b));
        float frost=smoothstep(.6,.81,loam.b-.18*low);
        float tint=dot(color,vec3(.292,.518,.19));
        vec3 basalt=mix(color,vec3(.914,1.,1.173)*tint,.776);
        basalt*=.977+.188*low+.179*(plates-.5);
        vec3 coat=mix(vec3(.382,.423,.466),vec3(.487,.487,.468),warm);
        coat*=.914+.22*tint+.113*low;
        color=mix(basalt,coat,path*(.912-.431*cave));
        color=mix(color,vec3(.485,.375,.286),.231*warm*(1.-path));
        color*=.997+.644*(fracture-.504)-.171*nick-.132*scar+ash;
        color+=vec3(.085,.085,.077)*(salt+.46*frost+.644*glint);
        // Capillary stain and polished film have different thresholds.
        // Water gathers in lee grooves first. The trampled path drains.
        float slope=1.-smoothstep(.039,.31,1.-n.y);
        float hollow=.503-plates+.152*(.53-silt.r)+.148*nick+.099*scar;
        float threshold=.54*rain+.76*hollow-.091*path;
        float damp=rain*(.60+.40*smoothstep(-.07,.42,threshold));
        float flow=smoothstep(.248,.547,threshold)*slope*rain;
        color*=mix(vec3(1.),vec3(.673,.749,.839),damp);
        color+=vec3(.024,.033,.039)*flow;
        rough=.915-.174*damp-.401*flow-.042*path+.062*(fracture-.5);
        spec=.162+.085*damp+.17*flow;
        vec2 a=(cut.rg-.5)*sway;
        vec2 b=(loam.rg-.5)*(1.-sway);
        vec2 du=vec2(dot(a,vec2(.933,-.36)),dot(a,vec2(.36,.933)));
        du+=vec2(dot(b,vec2(.785,.619)),dot(b,vec2(-.619,.785)));
        du+=(silt.gb-.5)*.117;
        du*=.679*(1.-.471*flow-.123*path);
        relief=vec3(du.x,0.,du.y);
    }else if(UV.x<1.5){
        vec4 chip=storm_rock(p,n,relief);
        float grit=0.;
        if(fine)grit=texture(striations,p.xy*.511+p.z*vec2(.212,.163)).r-.5;
        float wet=storm_cliff(color,p,n,chip,clamp(rain+.28*cave+.141*depth,0.,1.),grit,rough,spec);
        relief*=.584-.103*wet;
    }else if(UV.x<2.5){
        response=UV.y;
    }else if(UV.x<3.5){
        float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
        float facet=texture(fault,vec2(p.x-p.z,p.y+.13*p.x)*1.59).b;
        color=storm_prism(p,color,edge*edge,facet,.84);
        rough=.238+.156*edge;
        spec=.473;
        response=.051+.873*UV.y+.135*edge;
    }else{
        metal=.64;
        rough=.39+.14*UV.y-.13*rain;
        spec=.46;
        if(UV.x>4.5){metal=.14;response=.43+UV.y;}
    }
    relief-=n*dot(relief,n);
    NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*relief);
    // Retain the actual opening in the cave and the light from the thunder bed.
    float field=1.-smoothstep(.13,2.01,length(p.xz-vec2(17.68,-22.3)));
    float shaft=1.-smoothstep(.36,1.9,length(p.xz-vec2(16.34,-21.57)+p.y*vec2(.098,.038)));
    color+=cave*(field*vec3(.036,.122,.148)+shaft*vec3(.091,.123,.155));
    response+=cave*(.132+.188*field+.163*shaft);
    color=mix(color,vec3(.284,.343,.464),depth*.78);
    response+=depth*.52;
    color=clamp(color,vec3(.008),vec3(.976));
    ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
    EMISSION=ALBEDO*response;
    ROUGHNESS=clamp(rough,.17,.97);
    SPECULAR=spec;
    METALLIC=metal;
}
