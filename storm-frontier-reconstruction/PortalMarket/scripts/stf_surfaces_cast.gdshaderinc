/* Синяя сталь • metre-space finish shared by four separate mesh packers.
   R brushed stock, pits & blade nicks; G oxide growth; B water run;
   A height of round water beads. Always a data texture. */
uniform sampler2D bead : repeat_enable,filter_linear_mipmap;
uniform int storm_grade=2;

// Height in metres to surface gradient. No extra tangent or bitangent arrays.
// Bound the gradient at vanishing triangles and near grazing angles.
vec3 storm_relief(vec3 pos,vec3 n,float hi) {
    vec3 dx=dFdx(pos),dy=dFdy(pos);
    vec3 s=cross(dy,n),t=cross(n,dx);
    float det=dot(dx,s);
    vec3 gradient=(s*dFdx(hi)+t*dFdy(hi))*sign(det);
    float den=max(max(abs(det),1.e-8),length(gradient)*2.42);
    return normalize(n-gradient/den);
}

// PBR = metallic, roughness, specular. Recipe = copper, bare steel,
// porcelain, cable skin. Zero is protected enamel. The owner supplies a
// texture scale AND its older low-frequency weathering, not a random seed.
float storm_cast(inout vec3 paint,inout vec3 pbr,vec2 metric,float up,
                 float rain,vec4 recipe,float older,float base_height) {
    float cu=recipe.x;
    float steel=recipe.y;
    float ceramic=recipe.z;
    float sleeve=recipe.w;
    float alloy=cu+steel;
    float lacquer=clamp(1.-alloy-ceramic-sleeve,0.,1.);
    float crown=max(0.,up);
    float hang=1.-abs(up);
    float alum=steel*smoothstep(.417,.695,paint.g);
    vec4 wear=vec4(.50,.461,.284,0.);
    vec4 water=wear;
    if(storm_grade>0)wear=texture(bead,metric*vec2(.831,.764));
    if(storm_grade>1)water=texture(bead,metric*1.704+vec2(.146,.33));
    else water=wear;
    float tone=wear.r-.5;
    float oxide=smoothstep(.571,.781,.639*wear.g+.387*older+.047*(water.g-.41));
    float nail=smoothstep(.696,.926,wear.r+.16*(older-.501));
    float stroke=(wear.b-.29)*hang;
    // Capillary oxidation is static, not conjured by weather transitions.
    float coat=oxide*clamp(alloy-.63*alum,0.,1.);
    paint=mix(paint,mix(vec3(.475,.261,.146),vec3(.148,.439,.389),cu),coat*.75);
    paint=mix(paint,vec3(.526,.609,.672),nail*lacquer*.469);
    paint*=1.+tone*(.245+.189*alloy-.178*ceramic-.189*sleeve);
    paint+=vec3(.119,.112,.098)*nail*alloy;
    // Runoff is strongest on vertical skins. Undersides remain sheltered.
    float beads=water.a*rain*(.30+.68*hang+.59*crown);
    float spread=clamp(.142+.289*older+.38*crown+.285*hang+.73*stroke,0.,1.);
    float film=rain*spread;
    paint*=1.-film*(.089+.051*sleeve+.086*lacquer-.044*ceramic);
    paint+=vec3(.088,.123,.155)*beads;
    pbr.x=clamp(pbr.x*(1.-.529*coat)+.038*nail*alloy,.0,.836);
    pbr.y=clamp(pbr.y+.213*coat-.118*nail*alloy+.111*tone
                    -film*(.166+.082*lacquer-.087*ceramic)-beads*.212,.164,.943);
    pbr.z=clamp(pbr.z+.053*film+.101*beads-.088*coat,.134,.588);
    return base_height+.00151*tone*(1.-.746*ceramic)+.00092*oxide*alloy
                         +.00176*beads-.00052*nail;
}
