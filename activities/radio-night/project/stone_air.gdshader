shader_type canvas_item;
render_mode unshaded;

uniform float film : hint_range(0.0,1.0);
uniform float pool : hint_range(0.0,1.0);
uniform float aperture : hint_range(0.0,1.0);
uniform float lamp : hint_range(0.0,1.0);
uniform float precipitation : hint_range(0.0,1.0);
uniform float sim_seconds;
uniform vec2 lamp_center = vec2(793.0,376.0);
uniform vec4 post_feet; // x of both front feet, foot y, half width
uniform vec2 lamp_floor; // floor projection of the lamp, not the image of the bulb
uniform bool spatial_grade = false;
uniform bool overhead_diffuse = true;
uniform sampler2D mountain_plate : filter_linear, repeat_disable;
uniform sampler2D drainage_map : filter_linear, repeat_disable;
uniform bool has_mountain = false;
uniform sampler2D terrace_albedo : source_color, filter_linear, repeat_disable;
uniform sampler2D terrace_relief : filter_linear, repeat_disable;
uniform bool has_terrace_plate = false;

float hash2(vec2 x){ return fract(sin(dot(x,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p){
  vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
  return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+1.0),f.x),f.y);
}
#include "res://aperture.gdshaderinc"
void fragment(){
  vec2 p=vec2(UV.x*1152.0,465.0+UV.y*183.0);
  vec3 drainage=texture(drainage_map,UV).rgb;
  float wet=film*drainage.g;
  vec2 t=vec2((p.x-576.0)/(82.0+UV.y*49.0),4.0*log(1.0+UV.y*2.5));
  float row=floor(t.y);
  t.x+=mod(row,2.0)*0.5;
  vec2 id=floor(t);
  vec2 q=abs(fract(t)-0.5);
  q+=vec2(noise2(p*0.12)-0.5)*0.04;
  float stone=1.0-smoothstep(0.462,0.497,max(q.x,q.y));
  float border=smoothstep(0.426,0.464,max(q.x,q.y));
  float pores=(noise2(p*0.28)-0.5)*0.105+(noise2(p*0.045)-0.5)*0.12;
  vec3 slab=mix(vec3(0.23,0.29,0.32),vec3(0.40,0.42,0.41),hash2(id)+pores);
  slab*=1.0-0.36*wet;
  vec3 color=mix(vec3(0.10,0.145,0.17),slab+vec3(0.085)*border*float(fract(t.y)>0.5),stone);
  float face_sheen=0.17+0.83*hash2(id+vec2(9.0,27.0));
  float bevel=stone*border*float(fract(t.y)>0.5);
  float relief=mix(0.39,0.85+1.24*pores,stone)+0.19*bevel;
  if(has_terrace_plate){
    vec2 surface=texture(terrace_relief,UV).rg;
    stone=surface.r;
    face_sheen=surface.g;
    relief=mix(0.30,0.97,stone);
    color=texture(terrace_albedo,UV).rgb*(1.0-wet*mix(0.16,0.36,stone));
  }
  float shelf=drainage.r-(1.08-0.58*pool);
  float standing=smoothstep(0.0,0.12,shelf)*wet*drainage.b;
  float reflected=pow(max(0.0,1.0-abs(p.x-(322.0+(p.y-520.0)*1.9))/320.0),2.1);
  vec3 reflection=mix(vec3(0.19,0.28,0.32),vec3(0.39,0.48,0.50),noise2(vec2(p.x*0.037,p.y*0.10)));
  if(has_mountain){
    // At the terrace back edge reflect the forest line; nearer the eye, reflect sky.
    float wake=(noise2(vec2(p.x*0.032,p.y*0.15+sim_seconds*2.0))-0.5)*precipitation*standing;
    vec2 mirror=vec2(p.x/1152.0 + wake*0.012,clamp(0.92-UV.y*0.99+wake*0.10,0.05,0.95));
    vec3 valley=texture(mountain_plate,mirror).rgb;
    reflection=mix(reflection,valley*0.79+vec3(0.105,0.13,0.139),0.69);
  }
  if(has_terrace_plate){
    // A shallow water layer transmits the stone and its seams, with a
    // narrow, interrupted reflection as the water reaches the lip of a basin.
    // This is optical only: shared standing depth still drives rain and boots.
    float margin=0.012+0.008*noise2(p*vec2(0.11,0.22));
    // Spatial antialiasing alone can leave a bright one-frame edge on flat
    // basin crests. Let the rim emerge through a soft shoulder on the wet
    // side only, so it still disappears at exactly the shared waterline.
    float aa=clamp(fwidth(shelf),0.002,0.018);
    float rim=smoothstep(0.0,margin+aa,shelf)*(1.0-smoothstep(margin,margin*2.6+aa,shelf))*wet*drainage.b;
    float breakup=mix(0.13,1.0,smoothstep(0.35,0.73,noise2(p*vec2(0.055,0.25))));
    vec3 reflected_tint=mix(vec3(dot(reflection,vec3(0.21,0.68,0.11))),reflection,0.58);
    // The nearby water still reflects on grazing stone faces, but deep
    // cracks remain visible. Preserve the wet stone instead of painting it blue.
    color=mix(color*(1.0-0.03*standing),reflected_tint,standing*(0.19+0.30*reflected)*mix(0.42,1.0,stone));
    color+=reflected_tint*rim*breakup*(0.09+0.15*reflected)*mix(0.22,1.0,stone);
  }else{
    color=mix(color,reflection,standing*(0.29+0.34*reflected));
  }
  // Residual damp sheen follows the stone faces, not the centerline of the drain.
  // Keep the separate standing-water mask above: it also drives impacts and footsteps.
  float microfacet=smoothstep(0.36,0.77,noise2(p*vec2(0.082,0.24)+vec2(4.7,12.3)));
  color+=vec3(0.030,0.044,0.051)*wet*stone*face_sheen*microfacet*(0.45+0.55*UV.y);
  // Warm footprint follows the stone relief: thin lit edges and subdued recessed joints.
  // Keep a separate low-roughness response where standing water covers the relief.
  float ray=station_spill(p,lamp_center,aperture,lamp);
  if(spatial_grade){
    // Trace across the terrace from the lamp's ground projection. A front
    // post only removes direct light *behind* its footprint, not ambient light.
    ray*=post_light_visibility(p,lamp_floor,post_feet);
    // Stone faces and bevels can face the lamp; joints are recessed. Do not
    // apply this normal cue to the part covered by shallow standing water.
    vec2 slope=clamp(vec2(dFdx(stone),dFdy(stone))*3.3,vec2(-1.8),vec2(1.8));
    vec3 direction=normalize(vec3((lamp_floor-p)*vec2(1.0,2.2),86.0));
    float plane=dot(normalize(vec3(-slope.x,-slope.y,1.0)),direction);
    relief*=mix(0.64,1.19,smoothstep(0.04,0.95,plane));
  }
  if(spatial_grade && overhead_diffuse){
    // The canopy blocks part of the blue sky, while the deck in front
    // opens back to the valley. Do not attenuate direct lantern light.
    float shelter_x=smoothstep(post_feet.x-15.0,post_feet.x+88.0,p.x);
    float shelter_z=1.0-smoothstep(post_feet.z+1.0,post_feet.z+46.0,p.y);
    color*=1.0-vec3(0.125,0.165,0.205)*shelter_x*shelter_z;
  }
  float glint=0.37*standing*(0.53+0.47*microfacet);
  color+=vec3(0.95,0.62,0.31)*ray*(mix(relief,0.66,standing*0.45)+glint);
  // Two narrow contact patches under the actual timber feet. World-space,
  // matte, always present; the warm aperture stays with the shared light.
  vec2 foot_dist=vec2(min(abs(p.x-post_feet.x),abs(p.x-post_feet.y)),abs(p.y-post_feet.z));
  float contact=1.0-smoothstep(0.23,1.0,length(foot_dist/vec2(post_feet.w+8.0,10.5)));
  color*=1.0-0.33*contact;
  color*=mix(1.05,0.84,smoothstep(590.0,648.0,p.y));
  if(spatial_grade){
    // Quiet the big near slabs, leaving the contact / puddle lane ungraded.
    float near_plane=smoothstep(575.0,648.0,p.y);
    color=mix(color,vec3(0.18,0.23,0.26),0.32*near_plane)*mix(1.0,0.81,near_plane);
  }
  COLOR=vec4(color,1.0);
}
