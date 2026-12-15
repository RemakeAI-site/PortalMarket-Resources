shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Janus: a single, opaque, mipmapped material across all ranges.
// R wind lip, G/B prefiltered slopes, A fragmented slate. World metric UVs.
// UV.x = 0..1: snowpack, 2..3: glacial rim, 4..5: horn and arête.
// UV.y = foot pressure / shale fraction / unwrapped meridian.
uniform sampler2D powder : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool fine = true;
varying vec3 site;
varying vec3 face;

void vertex() {
    site = VERTEX;
    face = NORMAL;
}

void fragment() {
    vec3 surface = COLOR.rgb;
    vec3 n = normalize(face);
    float rough = 0.87;
    float specular = 0.24;
    if (UV.x < 1.5) {
        // Two differently scaled crops. Wind features cross the path;
        // the glaze reads strongest on the compressed parts of the route.
        vec2 wind = vec2(dot(site.xz,vec2(.913,.408)),dot(site.xz,vec2(-.408,.913)));
        vec4 drift = texture(powder,wind*vec2(.137,.234));
        float pressure = smoothstep(.1,.93,UV.y+.82*(drift.r-.5));
        float glaze = smoothstep(.32,.84,UV.x+.29*(drift.a-.5));
        vec2 slope = drift.gb-.5;
        float relief = drift.r-.5;
        if (fine) {
            vec4 fleck = texture(powder,site.xz*1.126);
            slope += (fleck.bg-.5)*.49;
            relief += .43*(fleck.a-.5);
        }
        float lip = smoothstep(.47,.67,drift.r+.08*(drift.a-.5));
        surface *= .964+.071*lip+(.308-pressure*.078)*relief;
        surface = mix(surface,surface*vec3(.828,.925,.97),pressure*.68);
        surface += .032*max(0.,drift.r-.42);
        vec2 normal_shift = vec2(.913*slope.x-.408*slope.y,.408*slope.x+.913*slope.y);
        NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(normal_shift.x,0.,normal_shift.y,0.)).xyz*(.46-.18*glaze));
        rough = clamp(.955-.29*glaze+.1*relief,.61,.985);
        specular = .19+.19*glaze;
    } else {
        bool mountain = UV.x > 3.5;
        float cap = mountain ? UV.x-4. : UV.x-2.;
        float stone = mountain ? .78 : UV.y;
        // Two broad oblique projections: shelf cross-sections stay sharp
        // while the snow is continuous around turns of the contour.
        vec2 cut = vec2(.75*site.x-.54*site.z,site.y+.17*site.x+.15*site.z);
        vec4 shard = texture(powder,cut*(mountain ? vec2(.156,.142) : vec2(.292,.345)));
        float detail = shard.a-.5;
        float gully = 0.;
        float feather = shard.r-.5;
        if (fine) {
            vec4 fluff = texture(powder,vec2(.5*site.x+.86*site.z,.8*site.y+.41*site.z-.54*site.x)*.641);
            detail += (fluff.a-.5)*.41;
            gully = fluff.a-.5;
            feather += (fluff.r-.5)*.31;
        }
        float accumulation = smoothstep(.27,.72,cap+.42*feather+.37*detail);
        float polish = (1.-stone)*(1.-accumulation);
        float bands = site.y*15.3+site.z*1.34+.85*site.x+feather*1.82;
        float vein = smoothstep(.54,.91,sin(bands))*(1.-smoothstep(.2,2.7,fwidth(bands)));
        surface *= 1.+mix(detail*.45,feather*.205,accumulation);
        surface *= mix(.865,1.076,accumulation);
        surface += vec3(.057,.104,.119)*vein*polish;
        if (mountain) {
            // Patchy snow at shallow hanging-valley breaks, not a row
            // of white artificial caps exactly halfway up each peak.
            float snowline = smoothstep(-1.,15.,site.y);
            // Cylindrical gully texture; the seam faces the hidden heel
            // of the divide. Strata lean along the direction of glacial flow.
            vec2 chute = vec2(UV.y+.045*site.y,site.y*.038);
            vec4 cutline = texture(powder,chute);
            float stripe = .16*gully+.33*detail+.52*(cutline.a-.5);
            float coat = .48*cap+.29*n.y+.18*snowline+stripe;
            float glacier = smoothstep(.31,.44,coat);
            vec3 granite = vec3(.19,.254,.347)+.145*snowline+.15*detail;
            vec3 cream = vec3(.735,.819,.898)+.067*snowline+.18*feather;
            surface = mix(surface,mix(granite,cream,glacier),.73);
            surface *= .95+.11*smoothstep(-.23,.03,stripe);
        } else {
            // Broken snow hanging on the lee side; blue layers continue
            // under the deposits rather than a stack of painted stripes.
            float drift = smoothstep(.28,.65,.56*cap+.24*n.y+.67*detail+.34*feather);
            vec3 slate = mix(vec3(.085,.29,.435),vec3(.171,.216,.281),stone);
            float crag = smoothstep(-.2,.155,detail+gully*.27);
            vec3 rime = vec3(.641,.811,.895)+.16*feather;
            surface = mix(surface,mix(slate*(.87+.34*crag),rime,drift),.35);
            surface *= .946+.07*crag;
        }
        rough = .872-.47*polish+.07*detail;
        specular = .25+.24*polish;
    }
    ALBEDO = OUTPUT_IS_SRGB ? clamp(surface,vec3(.002),vec3(.997)) : pow(clamp(surface,vec3(.002),vec3(.997)),vec3(2.2));
    ROUGHNESS = rough;
    SPECULAR = specular;
}
