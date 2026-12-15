shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One opaque draw. R: wind lips; GB: surface gradient;
// A: angular quartz chips and desiccation joints. Sizes in metres.
uniform sampler2D strata : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool fine = true;
varying vec3 p;
varying vec3 world_n;
void vertex() {
    p=VERTEX;
    world_n=NORMAL;
}

void fragment() {
    vec3 c=COLOR.rgb;
    vec3 n=normalize(world_n);
    float rough=.88;
    float glint=.19;
    bool apron=UV.x>7.5;
    bool toe=UV.y<0.;
    vec3 clay=c;
    vec3 clay_normal=NORMAL;
    if (UV.x<1.5 || apron || toe) {
        float iron=apron ? UV.x-8. : (toe ? UV.x-2. : UV.x);
        float track=toe ? .0 : UV.y;
        vec2 w=vec2(dot(p.xz,vec2(.834,.552)),dot(p.xz,vec2(-.552,.834)));
        vec4 silt=texture(strata,w*vec2(.127,.191));
        vec4 slab=texture(strata,p.xz*.279+vec2(.28,-.41));
        float road=smoothstep(.13,.87,track+.34*(silt.r-.5));
        float cinder=smoothstep(.13,.87,iron+.42*(slab.r-.5));
        vec2 drift=silt.gb-.5;
        float hill=silt.r-.5;
        float grain=.0;
        if (fine) {
            vec4 dust=texture(strata,w*vec2(.924,1.142));
            drift+=(dust.gb-.5)*.38;
            grain=(dust.a-.5)*.27+(dust.r-.5)*.095;
        }
        float chip=smoothstep(.716,.938,slab.a);
        float cleft=1.-smoothstep(.082,.38,slab.a);
        vec3 warm=c*vec3(1.054,1.042,.996);
        vec3 cold=c*vec3(.93,.915,.936);
        float t=.51*slab.r+.24*silt.a+.36*silt.r+.14*road-.09*cinder;
        c=mix(cold,warm,smoothstep(.325,.71,t));
        c*=1.02+.187*hill+(.175+cinder*.17)*(slab.a-.5)+grain;
        c*=1.-cleft*(.098+.138*cinder);
        c+=vec3(.133,.11,.084)*chip*(1.-road*.52);
        vec2 d=vec2(.834*drift.x-.552*drift.y,.552*drift.x+.834*drift.y);
        d+=(slab.gb-.5)*(.32+.34*cinder);
        NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(d.x,0.,d.y,0.)).xyz*(.416-.182*road));
        rough=clamp(.953-.087*cinder-.055*road+.092*hill,.71,.985);
        glint=.17+.106*road;
        clay=c;
        clay_normal=NORMAL;
    }
    if (UV.x>1.5 && UV.x<3.5) {
        c=COLOR.rgb;
        // Cross-projected stone. A smooth major-axis weight prevents
        // texture pinching on the steep bends of the western arch.
        vec2 xy=vec2(p.x*.164,p.y*.21+.004*p.x);
        vec2 zy=vec2(p.z*.161,p.y*.209+.006*p.z);
        vec4 rock_a=texture(strata,xy);
        vec4 rock_b=texture(strata,zy);
        float blend=smoothstep(.065,.91,abs(n.x));
        vec4 rock=mix(rock_a,rock_b,blend);
        float grain=rock.a-.5;
        float ripple=rock.r-.5;
        if (fine) {
            vec2 plan=vec2(.71*p.x+.69*p.z,.51*p.x-.58*p.z+p.y);
            vec4 chips=texture(strata,plan*vec2(.51,.457));
            grain+=(chips.a-.5)*.49;
            ripple+=(chips.r-.5)*.25;
        }
        float bed=p.y+.29*sin(.36*p.x+.16*p.z)+.064*p.x+.046*p.z+.19*grain+.085*ripple;
        float crown=smoothstep(.20,.74,n.y+.31*grain);
        float oxide=UV.x-2.;
        float streak=smoothstep(.31,.72,oxide+.45*grain+.24*ripple);
        float laminae=sin(12.17*bed+1.27*sin(3.63*bed+.37*p.z));
        float lip=smoothstep(.72,.997,laminae)*(1.-smoothstep(.015,.137,fwidth(bed)));
        float dark=1.-smoothstep(.02,.112,abs(sin(bed*1.84+1.72*grain)-.44*ripple));
        float pale=smoothstep(.35,.715,.56*oxide+.31*ripple+.29*grain+.26*crown);
        float cleavage=1.-smoothstep(.065,.39,rock.a+.059*rock.r);
        vec3 stone=c*(.952+.304*grain+.18*ripple+.058*streak-.144*cleavage);
        stone=mix(stone,stone*vec3(1.08,1.17,1.162)+vec3(.024,.022,.013),pale);
        stone+=vec3(.073,.056,.039)*lip*streak;
        stone*=1.-.16*dark*streak;
        stone+=vec3(.041,.032,.018)*crown;
        stone=mix(stone,stone*vec3(.78,.82,.86),smoothstep(.6,.97,-n.y));
        float wt=smoothstep(-1.,-.075,UV.y);
        c=mix(clay,stone,wt);
        NORMAL=normalize(mix(clay_normal,(VIEW_MATRIX*vec4(n,0.)).xyz,wt));
        rough=.907-.077*streak+.051*grain;
        glint=.17+.081*streak;
    } else if (UV.x>3.5 && UV.x<5.5) {
        // Remote folded ranges. Slight atmospheric fill on shadowed faces;
        // real environment fog supplies the continuous aerial perspective.
        vec4 farcut=texture(strata,vec2(UV.y+.017*p.y,p.y*.063));
        float striae=farcut.a-.5;
        c*=.976+.21*striae+.075*smoothstep(.2,.76,n.y);
        EMISSION=c*vec3(.118,.118,.15);
        rough=.95;
        glint=.12;
    } else if (UV.x>5.5 && UV.x<7.5) {
        // Distant high railway and suspended ore buckets. Silhouettes use
        // the same single opaque pass as their ridge abutments.
        float fired=UV.y;
        EMISSION=c*fired;
        rough=.74;
        glint=.27;
    }
    c=clamp(c,vec3(.004),vec3(.997));
    ALBEDO=OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
    ROUGHNESS=rough;
    SPECULAR=glint;
}
