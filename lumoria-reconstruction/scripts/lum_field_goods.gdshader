shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Field-only light wrap and patina. Keeps the catalogue mesh's UV/UV2
// craft channels and its two native topology LODs, even for the forest heart.
uniform sampler2D fibres:filter_linear_mipmap,repeat_enable;
uniform int sku=0;
varying vec3 p;
varying vec3 local_n;
void vertex(){p=VERTEX;local_n=NORMAL;}
float band(float x,float centre,float width){
    float px=clamp(fwidth(x)*.68,.0005,.007);
    return 1.-smoothstep(width,width+px,abs(x-centre));
}
void fragment(){
    vec3 n=normalize(NORMAL);
    vec3 view=normalize(VIEW);
    vec3 orient=abs(local_n);
    vec2 uv=orient.y>max(orient.x,orient.z)?p.xz:(orient.x>orient.z?p.xy:p.zy);
    vec3 noise=texture(fibres,uv*7.35).rgb;
    float polish=1.-UV2.y;
    float shine=smoothstep(.43,.76,polish);
    float lit=UV.x;
    float spec=UV2.x;
    vec3 dye=COLOR.rgb;
    if(!OUTPUT_IS_SRGB){dye=pow(dye,vec3(2.2));}
    float seam=0.;
    float mote=0.;
    float depth=0.;
    // Inlaid necks and fine suspended pollen are only on the glass SKUs.
    if(sku==0 || sku==6 || sku==7 || sku==10){
        float h=sku==6 ? .231:(sku==0?.207:.194);
        seam=band(p.y,h,.0021)+.72*band(p.y,h-.006,.00072);
        depth=(1.-smoothstep(h-.036,h-.033,p.y));
        if(sku==0 || sku==10){
            float dust=smoothstep(.74,.876,noise.z)*depth;
            mote=dust*(.58+.35*sin(TIME*1.41+p.y*34.7));
        }
        dye=mix(dye,vec3(.98,.746,.335),clamp(seam,0.,1.));
    }
    float core=sku==11?(.265+.045*sin(TIME*3.18))*step(dye.r,dye.g)*smoothstep(.31,.60,dye.g):0.;
    float hood=sku==2?smoothstep(.159,.196,p.y):0.;
    float agate=float(sku==4||sku==9||sku==5);
    float fresh=float(sku==3||sku==8);
    float rim=1.-clamp(dot(n,view),0.,1.);
    vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-view,n);
    float glint=smoothstep(.34,.91,ray.y+.28*ray.x);
    float streak=1.-smoothstep(.055,.20,abs(ray.x+.39*ray.z-.31));
    vec3 sky=vec3(.66,.88,.99)*glint+.48*vec3(1.,.845,.58)*streak;
    float grain=(noise.g-.5)*mix(.36,.086,shine);
    float base=.86+.14*smoothstep(.0,.07,p.y);
    ALBEDO=dye*base*(.81+grain-.08*spec);
    METALLIC=spec*.68;
    ROUGHNESS=clamp(UV2.y+.12*(noise.r-.50),.235,.96);
    SPECULAR=.29+polish*.21;
    float lustre=shine*(.025+.15*rim*rim+.038*depth);
    vec3 fill=vec3(.34,.306,.273)+vec3(.0,.025,.068)*fresh;
    EMISSION=dye*base*(fill+lit*.58+depth*.10+.095*agate+core)
        +sky*lustre+vec3(.95,.68,.28)*(.25*mote+.045*seam)
        +vec3(.14,.07,.009)*hood+vec3(.045,.054,.03)*rim*rim;
}
