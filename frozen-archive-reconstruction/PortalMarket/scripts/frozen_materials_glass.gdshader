shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;

// Both the observation pane and sealed specimen lens occupy their original
// transparent draw, not a second translucent frost decal. No screen reads.
uniform sampler2D cast_tile : repeat_enable, filter_linear_mipmap;
uniform int tier = 1;
uniform bool specimen = false;
varying vec2 sheet;
void vertex() {
    // Expedition jars are cylindric and have no unit UVs. Two slanted
    // projections give the glass a coherent wipe pattern as the player moves.
    sheet=specimen?vec2(VERTEX.x+.45*VERTEX.z,VERTEX.y-.07*VERTEX.z):UV;
}
void fragment() {
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    float rim=1.-clamp(abs(dot(n,VIEW)),0.,1.);
    vec2 edge=min(UV2,1.-UV2);
    float dry=min(edge.x,edge.y*.82);
    vec4 veil=texture(cast_tile,sheet*vec2(.784,.718));
    vec4 crystal=veil;
    if(tier>0) crystal=texture(cast_tile,sheet*vec2(1.947,1.872)+vec2(.19,.317));
    float pool=.041*(1.-UV2.y);
    float border=dry-.09*(veil.r-.48)-.032*(crystal.r-.46)-pool;
    float feather=(1.-smoothstep(-.037,.117,border));
    float stem=1.-smoothstep(-.044,.034,border);
    float fern=clamp(.65*veil.a+.56*crystal.a,0.,1.);
    float lichen=feather*(.23+.82*fern);
    float hoar=clamp(stem*.41+lichen,0.,1.);
    float trace=0.;
    if (tier>0) {
        vec4 drip=texture(cast_tile,sheet*vec2(4.05,.447)+vec2(.176,.01));
        float dew=smoothstep(.71,.97,drip.r+.18*(veil.r-.45));
        trace=dew*(.25+.75*crystal.a);
    }
    float fresnel=rim*rim;
    float quote=.0;
    if(specimen) {
        // Cold water beads on the cylinder, thin elongated instrument glints.
        float lights=abs(dot(n,vec3(-.57,.14,.81)));
        quote=smoothstep(.91,.995,lights);
        hoar=.14*fern+.16*smoothstep(.65,.97,veil.r);
    }
    vec3 tint=mix(vec3(.23,.557,.672),vec3(.826,.935,.965),hoar);
    float highlights=trace*.089+quote*.107+fresnel*.217;
    vec3 glint=tint*(.084+hoar*.135)+vec3(.65,.86,.92)*highlights;
    ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?glint:pow(glint,vec3(2.2));
    // Two-sided vessel walls share one refractive impression with the
    // original glass opacity spread over both hits. Centre of a pane is clear.
    ALPHA=clamp((specimen?.071:.084)+hoar*(specimen?.124:.56)+highlights,.052,.78);
    ROUGHNESS=clamp(.15+.65*hoar-.052*trace,.113,.84);
    SPECULAR=.43;
    NORMAL=n;
}
