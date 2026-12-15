// The cooper's primer | X is ALWAYS along the timber member.
// R: finite latewood, checks & knots. G: exposed sapwood or long rain traces.
// B: rough mineral / oxidation. A: gathered light of a periodic wave field.
uniform sampler2D carving : repeat_enable, filter_linear_mipmap;
uniform int carve_grade=1;
uniform vec4 wash_state=vec4(-.418,0.,0.,1.); // tide, rain, 720s fraction, sunlight

// Mikkelsen surface gradient in view space: no tangent attribute, no view-
// locked normals. Bound shifts for near-degenerate facets and thin ropes.
vec3 etched_normal(vec3 v,vec3 n,float height){
    vec3 dx=dFdx(v),dy=dFdy(v);
    vec3 a=cross(dy,n),b=cross(n,dx);
    float determinant=dot(dx,a);
    vec3 grad=(dFdx(height)*a+dFdy(height)*b)*sign(determinant);
    grad/=max(max(abs(determinant),1.e-8),length(grad)*1.8);
    return normalize(n-grad);
}
// Historical high-water salt scar is stable. A separate advancing damp film
// follows capillary absorption above the true physical tide level.
float soak_at(float y,float grit){
    return 1.-smoothstep(.026,.228,y-wash_state.x+.155*(grit-.5));
}
float brine_at(float y,float grit,float run){
    float h=y+.143*(grit-.5)+.078*(run-.5);
    float rim=1.-smoothstep(.015,.094,abs(h-.063));
    return rim*smoothstep(.25,.66,grit+.21*(run-.5));
}
// The two dephased fields are projected in metres, not stretched over each
// individual rock, rib, pier or boat. Their speeds meet after exactly 720 s.
float dapples(vec3 p,float floor_y){
    float wet=floor_y-p.y;
    float gain=smoothstep(-.008,.136,wet)*(1.-smoothstep(1.56,3.89,wet));
    gain*=wash_state.w*(1.-.87*wash_state.y);
    if(gain<.001)return 0.;
    vec2 v=p.xz+p.y*vec2(.33,.21);
    vec2 u=vec2(.271*v.x+.105*v.y,-.21*v.x+.542*v.y);
    float age=wash_state.z;
    float a=texture(carving,u+age*vec2(22.,-27.)).a;
    if(carve_grade!=0){
        vec2 k=vec2(-.134*v.x+.316*v.y,.632*v.x+.268*v.y);
        float b=texture(carving,k+age*vec2(27.,32.)+.022*a).a;
        a=.57*a+.43*b+.53*a*b;
    }
    return gain*a;
}
