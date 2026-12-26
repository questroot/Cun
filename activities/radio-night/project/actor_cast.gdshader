shader_type canvas_item;
render_mode unshaded, blend_sub;
#include "res://aperture.gdshaderinc"

uniform vec2 bulb;
uniform float shutter;
uniform float lamp;
uniform float floor_top;
uniform vec2 weight_shift;
uniform float knee_settle;
uniform float pull_load;
uniform vec2 release_shift;
uniform float source_gate = 1.0;
uniform vec4 post_feet;
uniform vec2 lamp_floor;
uniform bool spatial_grade = false;
varying vec2 plane;
varying float body_height;
varying vec2 actor_local;
varying float weight;

void vertex() {
    plane = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    body_height = -VERTEX.y;
    actor_local = VERTEX;
    weight = COLOR.a;
}

void fragment() {
    // Remove a portion of the warm direct light, not some of the already
    // rendered ambient. This conservative lower bound works for recesses,
    // stone tops and imported terrace materials, including standing water.
    float beam = station_spill(plane, bulb, shutter, lamp);
    if (spatial_grade) beam *= post_light_visibility(plane, lamp_floor, post_feet);
    float far_taper = mix(1.05, 0.84, smoothstep(590.0, 648.0, plane.y));
    // Seven overlapping soft-edge taps sum to at most 2.88. Keep their
    // total below even a recessed authored stone at a dark post foot.
    vec2 px = dFdx(UV) / max(abs(dFdx(plane.x)), 0.0001);
    // Varying y follows the sprite before its ground projection is sheared.
    float local_y_per_pixel = -dFdy(body_height);
    vec2 py = vec2(0.0, dFdy(UV.y) * sign(local_y_per_pixel) / max(abs(local_y_per_pixel), 0.0001));
    float shift_x=actor_weight_mask(body_height)*weight_shift.x-4.8*knee_settle*actor_knee_mask(body_height);
    float shift_y=weight_shift.y*actor_weight_mask(body_height)-2.7*pull_load*actor_pull_hip_mask(body_height);
    vec2 hand=release_shift*actor_reach_mask(actor_local);
    vec2 moved = UV - (px * (shift_x+hand.x) + py * (shift_y+hand.y));
    COLOR = vec4(vec3(0.95, 0.62, 0.31) * beam * 0.068 * far_taper,
                 texture(TEXTURE, moved).a * weight * source_gate * step(floor_top, plane.y));
}
