shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Pennants of virga in front of the skerries and rising waves in the gorge.
uniform sampler2D shear : filter_linear_mipmap,repeat_enable;
uniform int tier;
uniform float height_bias; // negative = hanging precipitation
uniform vec4 pressure; // wind drift, squall, diffuse glow, rainfall
varying vec3 world_p;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    if(height_bias>=0.){
        vec2 st=(p.xz-vec2(.73,.266)*pressure.x)*vec2(.091,.144)+height_bias;
        float lift=textureLod(shear,st,2.).r-.48;
        p.y+=lift*(1.46+pressure.y*.47)+.32*sin(p.x*1.25+p.z*.54-pressure.x*.533+height_bias*6.);
    }
    world_p=p;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
    vec3 eye=CAMERA_POSITION_WORLD;
    vec3 col;
    float alpha;
    if(height_bias<.0){
        float tag=COLOR.r;
        float v=UV.y;
        float u=UV.x+.24*(v-.5)+.011*pressure.x-.52*tag;
        vec3 base=texture(shear,vec2(u*.587,v*.223+tag)).rgb;
        float density=.61*base.r+.39*base.g;
        if(tier>0){
            vec2 bands=vec2(u*6.,.25*v+.051*pressure.x);
            density+=.23*(texture(shear,bands).g-.5);
        }
        float wing=smoothstep(.0,.26,UV.x)*(1.-smoothstep(.77,1.,UV.x));
        float hem=smoothstep(.0,.24,v)*(1.-smoothstep(.6,1.,v));
        float rain=pressure.w;
        col=mix(vec3(.593,.689,.805),vec3(.357,.413,.591),pressure.y);
        float shaft=smoothstep(.114,.82,density);
        float valley=smoothstep(7.,23.,distance(eye,world_p));
        col+=vec3(.082,.069,.056)*shaft;
        alpha=wing*hem*shaft*(.25+.49*rain)*valley;
    } else {
        vec2 st=(world_p.xz-vec2(.73,.266)*pressure.x)*vec2(.091,.144)+height_bias;
        vec3 body=texture(shear,st).rgb;
        vec3 shade=texture(shear,st*2.15+body.rg*.081+vec2(.053*pressure.x,.011*pressure.x)).rgb;
        float v=.735*body.r+.265*shade.r;
        float cut=height_bias*.248;
        float coverage=smoothstep(.108+cut,.808,v);
        float lit=.64*body.b+.27*shade.b+.19*body.r;
        col=mix(vec3(.137,.209,.344),vec3(.706,.863,.937),lit);
        col*=vec3(.667,.744,.871)+vec3(.279,.251,.129)*height_bias;
        col=mix(col,vec3(.144,.239,.417),pressure.y*.21);
        col+=vec3(.059,.174,.259)*body.g+vec3(.136,.102,.069)*height_bias*coverage;
        // Deepest plane almost opaque, then broken ribbons at the lip.
        alpha=mix(.836,.075,height_bias)+(.43+.44*height_bias)*coverage;
        alpha*=1.-smoothstep(10.,12.45,length(eye.xz));
        alpha*=1.-smoothstep(.421,.499,max(abs(UV.x-.5),abs(UV.y-.5)));
    }
    ALBEDO=col+pressure.z*vec3(.04,.087,.194);
    ALPHA=clamp(alpha,.0,.962);
}
