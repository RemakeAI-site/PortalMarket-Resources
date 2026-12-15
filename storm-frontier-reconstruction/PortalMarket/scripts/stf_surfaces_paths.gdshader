shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://scripts/stf_surfaces_cast.gdshaderinc"
uniform sampler2D steel_grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D markings : repeat_disable, filter_linear_mipmap;
uniform float wind : hint_range(0.,1.) = .54;
uniform float wetness : hint_range(0.,1.) = .62;
uniform float carriage : hint_range(0.,1.) = 0.;
uniform float power : hint_range(0.,1.) = 0.;
uniform bool fine = true;
varying vec3 world_p;
varying float up;
void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    up = (MODEL_NORMAL_MATRIX*NORMAL).y;
    if(UV2.x>10.5) {
        // Rope travel tapers to zero at the fixed sheave.
        VERTEX.y += UV2.y*carriage;
    } else if (UV2.y > .0001) {
        // Only the pennants and the centre of loose stays have weight.
        float t = dot(world_p,vec3(4.5,.9,1.9)) + TIME*(1.9+wind*1.6);
        float extent = UV2.y * (.33+.67*wind);
        VERTEX += vec3(.08*sin(t*1.3), .46*cos(t), .9*sin(t)+.21*cos(1.76*t))*extent;
    }
}
void fragment() {
    float type=floor(UV2.x+.5);
    vec3 col=COLOR.rgb;
    vec2 sample_at=world_p.xz*.51+world_p.y*vec2(.31,.66);
    vec3 pat=texture(steel_grain,sample_at).rgb;
    float rim=1.-abs(dot(NORMAL,VIEW));
    rim*=rim;
    vec3 bounce=vec3(.0);
    float glow=.255;
    vec3 pbr=vec3(.255,.552,.298);
    float hi=0.;
    if(type==0. || type==1. || type==3. || type==7.) {
        float grain=fine?texture(steel_grain,UV*vec2(1.4,.75)+.2).r:.5;
        float cu=float(type==1.);
        float plate=float(type==7.);
        float steel=float(type==0.)+.64*plate;
        pbr.x=type==3.?.105:(type==1.?.563:.417);
        pbr.y=.537-.118*cu-.076*steel;
        if(type==7.) {
            // Alternating embossed tread on the sheet between open gratings.
            float emboss=texture(steel_grain,world_p.xz*1.31).b;
            col*=.79+.427*emboss;
            grain+=.321*(emboss-.51);
            pbr.y=.694-.19*emboss;
            hi=.00283*emboss;
        }
        col*=.845+grain*.173+.134*pat.r;
        hi=storm_cast(col,pbr,UV,up,wetness,vec4(cu,steel,0.,0.),
                      pat.g,hi+.00187*grain);
        bounce=vec3(.153,.202,.258)*rim*(.479+.389*wetness);
        glow=.277;
    }else if(type==4. || type==8.) {
        // Low constant path lamps. The blue conductor reflects charge, not time.
        pbr=vec3(.04,.31,.334);
        glow=type==4.?.947:.62+.317*power;
        bounce=col*(.058+.14*rim);
    }else if(type==9.) {
        col=texture(markings,UV).rgb*(.9+.20*pat.r);
        pbr=vec3(.12,.56,.214);
        glow=.4;
    }else if(type==10.) {
        col*=.934+.127*pat.g;
        pbr=vec3(.058,.303,.366);
        bounce=vec3(.174,.216,.247)*rim;
        hi=storm_cast(col,pbr,UV,up,wetness,vec4(0.,0.,1.,0.),pat.g,0.);
    }else{
        float cable=float(type==6.);
        // At macro distance fade the twist before it aliases into a dotted line.
        float phase=dot(world_p,vec3(65.,71.,84.));
        float braid=cable*sin(phase)*(1.-smoothstep(.72,2.44,fwidth(phase)));
        col*=.91+.151*pat.r+.103*braid;
        pbr=vec3(.041+.152*cable,.813-.057*cable,.216);
        hi=storm_cast(col,pbr,UV,up,wetness,vec4(0.,0.,0.,1.),pat.g,.000823*braid);
    }
    if(fine)NORMAL=storm_relief(VERTEX,NORMAL,hi);
    vec3 indirect=col*glow+bounce;
    col*=1.-min(glow*.81,.91);
    if(!OUTPUT_IS_SRGB) {
        col=pow(max(col,vec3(0.)),vec3(2.2));
        indirect=pow(max(indirect,vec3(0.)),vec3(2.2));
    }
    ALBEDO=col;
    EMISSION=indirect;
    METALLIC=pbr.x;
    ROUGHNESS=pbr.y;
    SPECULAR=pbr.z;
}
