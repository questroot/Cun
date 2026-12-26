// Fixed-camera projection. All receiving materials share this shape.
uniform vec4 aperture_profile = vec4(300.0,0.14,0.27,0.92); // reach, inner, outer, opening
float station_spill(vec2 sample_pos, vec2 emitter_pos, float openness, float enabled) {
    vec2 ray=sample_pos-emitter_pos;
    float edge=abs(ray.x)/max(5.0,ray.y);
    float shift=aperture_profile.w*openness;
    float beam=1.0-smoothstep(aperture_profile.y+shift,aperture_profile.z+shift,edge);
    float falloff=clamp(1.0-length(ray)/aperture_profile.x,0.0,1.0);
    return enabled*step(5.0,ray.y)*beam*falloff*falloff;
}

// Project the same front post footprints on the floor for the receiver and
// the actor cast. The latter cannot subtract light already blocked by timber.
float post_light_visibility(vec2 p, vec2 source, vec4 feet) {
    float t=clamp((feet.z-source.y)/max(p.y-source.y,1.0),0.0,1.0);
    float x=mix(source.x,p.x,t);
    float edge=min(abs(x-feet.x),abs(x-feet.y));
    float penumbra=2.0+max(p.y-feet.z,0.0)*0.14;
    float block=(1.0-smoothstep(feet.w-penumbra,feet.w+penumbra,edge))*smoothstep(feet.z-3.0,feet.z+5.0,p.y);
    return 1.0-0.78*block;
}

// Camera-facing reach only: the correction excludes the shoulder and boots.
float actor_reach_mask(vec2 from_floor_anchor) {
    float y=from_floor_anchor.y;
    return smoothstep(9.0,22.0,from_floor_anchor.x)*smoothstep(-94.0,-84.0,y)*(1.0-smoothstep(-61.0,-51.0,y));
}

// The atlas anchor is on the ground. Keep both boot pixels fixed and let
// the pelvis and upper silhouette catch up over them, including in the cast.
float actor_weight_mask(float above_anchor) {
    return smoothstep(13.0,59.0,above_anchor);
}

// A 2D correction for the authored resting silhouette. The knee retracts
// toward the hip-ankle line; below the shin the original boots remain pinned.
// Small pelvis lift during the lever pull. Its band ends below the hand
// throughout the measured grip path, and below the shin it leaves boots fixed.
float actor_pull_hip_mask(float above_anchor) {
    return smoothstep(13.0,51.0,above_anchor)*(1.0-smoothstep(55.0,68.0,above_anchor));
}

float actor_knee_mask(float above_anchor) {
    return smoothstep(13.0,32.0,above_anchor)*(1.0-smoothstep(35.0,53.0,above_anchor));
}
