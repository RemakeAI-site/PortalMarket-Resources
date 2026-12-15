/* Скол / common 3.84 metre chip scale on terrain, talus and the gallery.
   Packed RG = signed, tangent-plane slope (not view normals);
   B = fissures, bright clasts and bevel; A = depth of the drainage bed. */
uniform sampler2D fault : repeat_enable, filter_linear_mipmap;
uniform int storm_grade=2;

// Project irregular bedding on all three axes. The slant shears the
// bedding only, not the side normals; avoid triplanar-cap stretching.
vec4 storm_rock(vec3 p,vec3 n,out vec3 grad) {
    vec3 u=p*vec3(.267,.302,.267);
    u.y+=dot(u.xz,vec2(.123,-.134));
    vec3 w=abs(n);
    w*=w; w*=w;
    w/=max(.001,w.x+w.y+w.z);
    vec4 x=texture(fault,u.zy+vec2(.07,.345));
    vec4 y=texture(fault,u.xz+vec2(.69,.218));
    vec4 z=texture(fault,u.xy);
    grad=vec3(0.,x.g-.5,x.r-.5)*w.x+
          vec3(y.r-.5,0.,y.g-.5)*w.y+
          vec3(z.r-.5,z.g-.5,0.)*w.z;
    return x*w.x+y*w.y+z*w.z;
}

// Wet shelves darken; water in the cuts is smoother than damp grit.
// The windward side picks up veins. Down-facing rock keeps a dry soffit.
float storm_cliff(inout vec3 col,vec3 p,vec3 n,vec4 chip,float water,float fleck,
                  out float shine,out float gleam) {
    float up=clamp(.17+.85*n.y,0.,1.);
    float face=1.-abs(n.y);
    float field=.103*p.x+.13*p.z-.24*p.y;
    float swale=(chip.a-.497);
    float grit=chip.b-.52;
    float scar=1.-smoothstep(.087,.38,chip.b);
    float wet=clamp(water*(.58+.32*up+.165*face-.42*swale+.21*scar),0.,1.);
    float flow=smoothstep(.15,.80,wet-.58*swale);
    float vein=0.;
    if(storm_grade>0){
        // Discontinuous side lenses, never straight rings around a column.
        float incline=p.y+.130*p.x-.117*p.z+.127*sin(field*4.)+.188*swale;
        float strata=abs(fract(.619*incline+.022*(chip.b-.4))-.5);
        float band=(1.-smoothstep(.005,.032,strata))*face;
        vein=band*smoothstep(-.02,.16,swale+.34*grit+.18*fleck)
             *(1.-smoothstep(.042,.208,fwidth(incline)));
    }
    // Preserve the baked aspect, lilac granite caps and individual shaded facets.
    float clast=smoothstep(.599,.832,chip.b+.091*fleck);
    float weathering=smoothstep(.029,.213,swale+.37*fleck);
    col*=.988+.64*grit+.132*fleck-.129*scar;
    col*=mix(vec3(.943,.990,1.034),vec3(1.039,.987,.929),weathering);
    col+=.048*clast*vec3(1.08,1.04,.988)+vein*vec3(.118,.115,.104);
    col*=mix(vec3(1.),vec3(.671,.769,.838),wet);
    shine=clamp(.879-.157*wet-.286*flow+.072*grit+.04*weathering,.285,.96);
    gleam=.181+.092*wet+.144*flow;
    return wet;
}
// Birefringence is drawn inside an opaque facet, not using frame copies.
vec3 storm_prism(vec3 p,vec3 col,float edge,float glint,float blue) {
    float ribbon=dot(p,vec3(.97,2.127,-.723))+.18*glint;
    float line=abs(fract(ribbon)-.5);
    float lace=(1.-smoothstep(.019,.065,line))*(1.-smoothstep(.042,.294,fwidth(ribbon)));
    vec3 inner=mix(vec3(.28,.537,.875),vec3(.516,.935,.974),blue);
    return col*(.764+.21*glint)+inner*(.115*lace+.316*edge)+.036*blue;
}
