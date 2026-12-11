shader_type canvas_item;
render_mode unshaded;
#include "res://aperture.gdshaderinc"

uniform vec2 bulb;
uniform float shutter;
uniform float lamp;
uniform float damp;
uniform float actor_x;
// World-space pull-release correction, zero outside the measured free-hand cell.
uniform vec2 release_shift;
uniform vec2 weight_shift;
uniform float knee_settle;
uniform float pull_load;
uniform vec4 near_post; // x, top, foot y, half-width in the fixed view
uniform bool spatial_grade = false;
uniform bool directional_eave = true;
varying vec2 plane;
varying vec4 tint;

void vertex(){
    plane=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
    tint=COLOR;
}

void fragment(){
    // Retarget only the small free-hand region; pin the shoulder and feet.
    float forearm=actor_reach_mask(plane-vec2(actor_x,520.0));
    vec2 uv_per_pixel=vec2(dFdx(UV.x)/max(abs(dFdx(plane.x)),0.0001),dFdy(UV.y)/max(abs(dFdy(plane.y)),0.0001));
    float height=520.0-plane.y;
    vec2 local_shift=weight_shift*actor_weight_mask(height)-vec2(4.8*knee_settle*actor_knee_mask(height),0.0);
    local_shift.y-=2.7*pull_load*actor_pull_hip_mask(height);
    vec2 body_shift=local_shift*vec2(sign(uv_per_pixel.x),1.0);
    vec2 sample_uv=UV-(release_shift*forearm+body_shift)*uv_per_pixel;
    vec4 albedo=texture(TEXTURE,sample_uv)*tint;
    float spill=clamp(station_spill(plane,bulb,shutter,lamp)*3.05,0.0,1.0);
    // Approximate a rounded torso consistently across the atlas cells. Face the falloff
    // toward the nearby emitter, rather than replacing the coat color within the cone.
    float toward=clamp((bulb.x-actor_x)/38.0,-1.0,1.0);
    float across=clamp((plane.x-actor_x)/22.0,-1.0,1.0);
    float incidence=0.72+0.25*toward*across;
    float lambert=1.0-(1.0-spill)*(1.0-spill);
    vec3 diffuse=vec3(.53,.65,.73)+vec3(.59,.405,.235)*lambert*incidence;
    float shell=smoothstep(.08,.32,albedo.r-albedo.b)*smoothstep(.035,.13,albedo.g-albedo.b);
    // The temporary coat is ochre, unlike the face, trousers and boots.
    // Keep the rain response on its colored fabric; don't darken the full sprite.
    float coat_y=smoothstep(402.0,415.0,plane.y)*(1.0-smoothstep(467.0,479.0,plane.y));
    float cloth=shell*coat_y;
    float fold=smoothstep(.22,.55,dot(albedo.rgb,vec3(.2126,.7152,.0722)));
    if(spatial_grade){
        // Cool sky fill helps the upper body read out on the terrace without
        // lighting the boots or replacing the warm key under the eaves.
        float sky=(1.0-smoothstep(414.0,474.0,plane.y))*(1.0-0.65*smoothstep(618.0,674.0,actor_x));
        // The lamp is inboard of this post. It blocks exterior fill here,
        // not the lamp. Fade along the penumbra of the nearby face instead.
        float dx=plane.x-near_post.x;
        float post_band=smoothstep(-1.0,5.0,dx)*(1.0-smoothstep(near_post.w*.38,near_post.w+13.0,dx));
        float height_band=smoothstep(near_post.y,near_post.y+8.0,plane.y)*(1.0-smoothstep(near_post.z-5.0,near_post.z+3.0,plane.y));
        if(directional_eave){
            // Local valley-side fill is intercepted between the post and its
            // brace. Restore it toward the interior bounce so the lamp stop
            // remains readable; the direct lantern term is never subtracted.
            float penumbra=smoothstep(-9.0,8.0,dx)*(1.0-smoothstep(25.0,65.0,dx))*height_band;
            float upper=1.0-smoothstep(461.0,501.0,plane.y);
            diffuse-=vec3(.13,.17,.20)*penumbra*upper;
            sky*=1.0-0.72*post_band*height_band;
        }else{
            sky*=1.0-0.72*post_band*height_band;
        }
        diffuse+=vec3(.07,.10,.12)*sky;
    }
    vec3 wet_fabric=albedo.rgb*(1.0-damp*cloth*mix(.28,.17,fold));
    vec3 glint=vec3(.09,.076,.055)*damp*spill*spill*cloth*fold;
    COLOR=vec4(wet_fabric*diffuse+glint,albedo.a);
}
