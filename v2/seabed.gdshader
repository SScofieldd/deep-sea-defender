shader_type spatial;
render_mode diffuse_lambert;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
 vec2 i=floor(p); vec2 f=fract(p); vec2 u=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_pos.xz;
 float patch=noise2(p*0.16)*0.63+noise2(p*0.62)*0.27+noise2(p*3.6)*0.10;
 float ripple=sin(p.x*3.7+p.y*1.1+noise2(p*0.35)*5.0)*0.5+0.5;
 float grain=noise2(p*58.0);
 float grit=smoothstep(0.86,0.96,noise2(p*15.0));
 ALBEDO=mix(vec3(0.105,0.13,0.125),vec3(0.36,0.32,0.23),patch)*mix(0.82,1.12,ripple*0.55+grain*0.45);
 ALBEDO=mix(ALBEDO,vec3(0.15,0.17,0.16),grit*0.65);
 ROUGHNESS=0.94;
}
