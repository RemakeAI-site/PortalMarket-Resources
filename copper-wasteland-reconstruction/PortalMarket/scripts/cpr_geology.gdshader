shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D delta : filter_linear_mipmap,repeat_enable;
uniform bool fine = true;
varying vec3 basin_p;
varying vec3 basin_n;

void vertex(){
    basin_p=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    basin_n=normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
    // The ore axis is authored on the mesh, crossing ledges and faults. The
    // three projections do not stretch at the cleft or the arch's soffit.
    vec3 n=normalize(basin_n);
    vec3 weights=abs(n);
    weights*=weights;
    weights*=weights;
    weights/=max(.001,weights.x+weights.y+weights.z);
    vec3 p=basin_p*.421;
    float rake=dot(p.xz,vec2(.061,-.048));
    vec2 across=vec2(p.z,p.y+rake);
    vec2 along=vec2(p.x,p.y+rake);
    vec4 rz=texture(delta,across);
    vec4 ry=texture(delta,mat2(vec2(.63,.74),vec2(-.74,.63))*p.xz);
    vec4 rx=texture(delta,along);
    vec4 bed=rz*weights.x+ry*weights.y+rx*weights.z;
    vec4 fleck=bed;
    if (fine){
        vec2 chips=vec2(p.x+.81*p.z+.22*p.y,p.y+.57*p.x-.29*p.z);
        fleck=texture(delta,chips*3.787+bed.ba*.019);
    }
    vec3 gradient=vec3(0.,rz.a-.5,rz.b-.5)*weights.x
                 +vec3(ry.b-.5,0.,ry.a-.5)*weights.y
                 +vec3(rx.b-.5,rx.a-.5,0.)*weights.z;
    vec3 gravel=vec3(fleck.b-.5,fleck.a-.5,fleck.b-.5);
    // Exposure is not transparency. The oxidised selvage, dark contact
    // and metallic interior share a depth-writing draw with the host rock.
    float exposure=COLOR.a;
    float vein_group=smoothstep(.43,.94,exposure);
    float pale=clamp(.52+.52*bed.g-.59*bed.r,0.,1.);
    float ridge=bed.r-.5, pitting=bed.g-.5;
    float distortion=.043*ridge+.047*pitting+.018*(fleck.r-.5);
    float wheel=abs(UV.x+distortion);
    float branch=abs(UV.y+.41*distortion);
    float vein=min(wheel,branch*2.17);
    float oxide=(1.-smoothstep(.014,.057,vein))*exposure;
    float copper=(1.-smoothstep(.001,.018,vein))*exposure;
    float iron=(1.-smoothstep(.032,.088,vein))*exposure;
    vec3 rust=mix(vec3(.066,.215,.213),vec3(.301,.69,.577),clamp(.47+pitting*1.65+.43*ridge,0.,1.));
    vec3 ochre=mix(vec3(.115,.082,.067),vec3(.87,.554,.242),pale);
    rust=mix(ochre,rust,vein_group);
    vec3 col=COLOR.rgb;
    col*=1.-.6*iron;
    col=mix(col,rust,oxide);
    col=mix(col,mix(vec3(.68,.274,.147),vec3(.994,.746,.412),fleck.g),copper);
    float macro=.87+.33*bed.g;
    float strike=(basin_p.y+.049*basin_p.x-.061*basin_p.z+.046*ridge+.07*pitting);
    float sediment=sin(20.7*strike+3.*bed.r);
    float beds=smoothstep(.43,.88,sediment)*(1.-smoothstep(.045,.15,fwidth(strike)));
    float ledge=(1.-weights.y)*smoothstep(.22,.74,bed.g);
    col*=macro+.354*ridge+.145*(fleck.r-.5)+(.154*beds-.038)*ledge;
    col+=vec3(.034,.021,.014)*beds*ledge;
    col+=vec3(.045,.025,.021)*ridge;
    col*=.73+.27*smoothstep(.013,.193,bed.g);
    // Organic slots use the same texture as a light ring-and-sand etch only.
    float leaf=smoothstep(2.8,3.2,UV.x);
    col=mix(col,COLOR.rgb*(.95+.117*fleck.r),leaf);
    vec3 emboss=mix(gradient*.61+gravel*.126,gravel*.06,leaf);
    if (fine) NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(emboss-n*dot(n,emboss)));
    col=clamp(col,vec3(.015),vec3(.996));
    ALBEDO=OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
    ROUGHNESS=clamp(.874-.159*pitting-.21*oxide-.46*copper-.23*leaf,.19,.988);
    METALLIC=.08*oxide+.721*copper+leaf*.21;
    SPECULAR=.28+.24*copper+.11*leaf;
}
