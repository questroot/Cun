shader_type canvas_item;
render_mode unshaded;

uniform float progress = 1.0;
uniform vec4 dyes[5] : source_color;
const vec2 CHEST = vec2(0.0, 52.0);
const float EXPANSION = 0.64;
const vec2 CARDINAL[4] = vec2[4](vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(-1.0, 0.0), vec2(0.0, -1.0));
varying vec2 pixel;
varying vec2 step_uv;
varying vec4 tint;

void vertex() {
	vec2 scale = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
	// Expand from the chest, including the furthest reach of the weapon.
	vec2 padding = (EXPANSION * (VERTEX * scale + CHEST) + sign(VERTEX) * 7.0) / scale;
	if (progress >= 1.0) { padding = vec2(0.0); }
	VERTEX += padding;
	UV += padding * TEXTURE_PIXEL_SIZE;
	pixel = VERTEX * scale + CHEST;
	step_uv = TEXTURE_PIXEL_SIZE / scale;
	tint = COLOR;
}

// Each wave stays within the active walk or attack frame.
bool inside(vec2 uv, vec4 rect) {
	vec2 pos = uv - rect.xy;
	return all(greaterThanEqual(pos, vec2(0.0))) && all(lessThan(pos, rect.zw));
}

vec3 silk(float phase) {
	vec3 gold = vec3(1.0, 0.76, 0.28);
	vec3 jade = vec3(0.20, 1.0, 0.85);
	vec3 iris = vec3(0.73, 0.48, 1.0);
	float u = fract(phase) * 3.0;
	if (u < 1.0) { return mix(gold, jade, smoothstep(0.0, 1.0, u)); }
	if (u < 2.0) { return mix(jade, iris, smoothstep(1.0, 2.0, u)); }
	return mix(iris, gold, smoothstep(2.0, 3.0, u));
}

void fragment() {
	vec4 body = COLOR;
	// The lossless sprites encode the equipped slot in the blue channel of neutral cloth.
	vec3 ink = texture(TEXTURE, UV).rgb;
	int slot = int(round((ink.b - ink.r) * 255.0)) - 1;
	int edge = int(round((ink.r - ink.g) * 255.0));
	if (slot >= 0 && slot < 5 && edge >= 0 && edge <= 1 && dyes[slot].a > 0.0) {
		float value = ink.r;
		vec3 dye = dyes[slot].rgb;
		if (edge == 1) {
			dye = dye.b > dye.g ? vec3(0.77, 0.8, 1.0) : vec3(1.0, 0.69, 0.23);
		}
		vec3 dyed = dye * (value * value * 1.52 + 0.05);
		float shine = smoothstep(0.80, 1.0, value);
		vec3 trim = slot < 3 ? vec3(1.0, 0.87, 0.56) : vec3(1.0);
		body.rgb = mix(dyed, trim, shine * 0.76) * tint.rgb;
	}
	if (!inside(UV, REGION_RECT)) { body.a = 0.0; }
	vec2 p = floor(pixel * 0.5) * 2.0 + 1.0;
	float phase = progress * 1.58 + (p.y + p.x * 0.32 + sin(p.x * 0.09 + progress * 7.0) * 6.0) / 126.0;
	float envelope = smoothstep(0.0, 0.09, progress) * (1.0 - smoothstep(0.72, 1.0, progress));
	if (body.a > 0.0) {
		float gleam = smoothstep(0.91, 0.995, cos(phase * 6.283));
		vec3 shine = silk(phase) * (0.36 + gleam * 0.44) + 0.13 * gleam;
		body.rgb = body.rgb * (1.0 - 0.12 * envelope) + shine * envelope * tint.rgb;
	}
	vec3 glow = vec3(0.0);
	float alpha = 0.0;
	// Two silhouettes travel outwards in succession behind the original pose.
	for (int i = 0; i < 2; i++) {
		if (progress >= 1.0 || body.a == 1.0) { break; }
		float t = progress * 1.4 - float(i) * 0.4;
		if (t < 0.0 || t > 1.0) { continue; }
		float grow = t * (2.0 - t);
		vec2 uv = UV + (p / (1.0 + EXPANSION * grow) - pixel) * step_uv;
		float core = inside(uv, REGION_RECT) ? texture(TEXTURE, uv).a : 0.0;
		float rim = 0.0;
		for (int j = 0; j < 4; j++) {
			vec2 near_uv = uv + CARDINAL[j] * step_uv * 1.8;
			vec2 far_uv = uv + CARDINAL[j] * step_uv * 3.8;
			if (inside(near_uv, REGION_RECT)) { rim = max(rim, texture(TEXTURE, near_uv).a); }
			if (inside(far_uv, REGION_RECT)) { rim = max(rim, texture(TEXTURE, far_uv).a * 0.36); }
		}
		float strength = (rim * (1.0 - core) + core * 0.21) * smoothstep(0.0, 0.08, t) * (1.0 - t * t);
		if (strength > alpha) {
			alpha = strength;
			glow = silk(phase - t * 0.52) * 1.2;
		}
	}
	alpha *= envelope * tint.a * (1.0 - body.a);
	float coverage = body.a + alpha;
	COLOR = vec4((glow * tint.rgb * alpha + body.rgb * body.a) / max(coverage, 0.001), coverage);
}
