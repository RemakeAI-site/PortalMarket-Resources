shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert_wrap, specular_disabled;

// The silhouette is real, closed branch heads and curved sprays, not facing
// quads. Distance and shadow cost therefore don't depend on alpha overdraw.
uniform sampler2D broadleaf : repeat_enable, filter_linear_mipmap;
varying vec3 ink;
varying vec3 engraving;
void vertex() {
    float leaf = max(0.0,UV.y);
    float s = dot(VERTEX.xz,vec2(.31,.22));
    float wind = sin(s + TIME*1.16 + VERTEX.y*.15);
    float ripple = sin(TIME*2.6 - VERTEX.z*1.18 + VERTEX.x*.73);
    engraving = VERTEX*.69;
    VERTEX.xz += vec2(.76,.39)*(.054*wind+.031*ripple*leaf);
    VERTEX.y += .030*ripple*leaf;
    float opening = clamp(NORMAL.y*.47+.52,0.,1.);
    float dapple = .87+.075*sin(VERTEX.x*1.33-VERTEX.y*2.43+VERTEX.z*.77)
                          +.055*sin(VERTEX.z*2.7+VERTEX.y*3.1+VERTEX.x*.88);
    ink = COLOR.rgb * mix(vec3(.64,.83,1.08),vec3(1.11,1.02,.82),opening) * dapple;
    ink += vec3(.043,.029,.008)*max(.0,ripple*wind)*leaf;
    NORMAL = normalize(NORMAL + vec3(0.,.39,0.));
}
void fragment() {
    // Triangle-local dominant axis: one mip-filtered woodcut sample,
    // including the undersides of the heads seen at walking height.
    vec3 n=abs(cross(dFdx(engraving), dFdy(engraving)));
    vec2 plane=n.y>=max(n.x,n.z)?engraving.xz:(n.z>n.x?engraving.xy:engraving.zy);
    float pattern = texture(broadleaf,plane).r-.605;
    float vein = max(0.,1.-abs(UV.x-.5)*18.);
    float leaf = clamp(UV.y,0.,1.);
    vec3 base = ink*(.987+pattern*(1.0-.54*leaf)+vein*leaf*.24);
    base += vec3(.114,.077,.022)*max(0.,pattern);
    ALBEDO = base;
    ROUGHNESS = .92;
    EMISSION = base*(vec3(.080,.116,.067) + vec3(.078,.050,.016)*leaf);
}
