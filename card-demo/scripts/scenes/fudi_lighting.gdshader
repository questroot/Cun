shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scenery : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 view;
uniform vec4 sky;
uniform float clock;
uniform float daylight;
uniform vec2 hero;
uniform bool water;
uniform bool relief = true;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec2 extent;
uniform int count;
// xy = world position, z = radius, w = intensity (positive fire, negative spirit).
uniform vec4 lights[32];

float height_at(vec2 uv) {
	return dot(texture(scenery, uv).rgb, vec3(0.27, 0.6, 0.13));
}

float falloff(float r2) {
	float edge = max(1.0 - r2, 0.0);
	return edge * edge / (1.0 + 6.0 * r2);
}

void fragment() {
	vec2 p = view.xy + UV * view.zw;
	vec3 base = texture(scenery, SCREEN_UV).rgb;
	// Read neighbouring texels for relief without filtering the visible artwork.
	vec3 normal = vec3(0.0, 0.0, 1.0);
	if (relief) {
		vec2 texel = 2.5 * SCREEN_PIXEL_SIZE / (fwidth(UV) * view.zw);
		vec2 dx = vec2(texel.x, 0.0);
		vec2 dy = vec2(0.0, texel.y);
		vec2 slope = vec2(height_at(SCREEN_UV - dx) - height_at(SCREEN_UV + dx),
			height_at(SCREEN_UV - dy) - height_at(SCREEN_UV + dy));
		normal = normalize(vec3(slope * 1.4, 1.0));
	}

	float haze = sin(p.x * 0.006 + p.y * 0.009 + clock * 0.16)
		+ sin(p.y * 0.021 - p.x * 0.002 + clock * 0.26);
	vec3 color = base * sky.rgb + vec3(0.18, 0.34, 0.60) * (0.065 + sky.a * (1.0 + 0.42 * haze));
	float sun = dot(normal.xy, vec2(-0.74, -0.67));
	color += base * sky.rgb * sun * 0.38 * daylight;
	color += base * vec3(0.0,0.055,0.142) * (1.0 - daylight);
	vec2 path = (p - hero + vec2(0.0, 28.0)) / vec2(455.0, 336.0);
	color += falloff(dot(path, path)) * (base * vec3(0.45, 0.31, 0.14) + vec3(0.06, 0.042, 0.025));

	float river = 0.0;
	float waves = 0.0;
	if (water && texture(shore, p / extent).r > 0.17) {
		// Painted water only. Exclude warm planks and foreground scenery.
		river = smoothstep(0.045, 0.14, min(base.g, base.b) - base.r);
		vec2 q = floor(p / 2.5);
		waves = sin(q.y * 1.52 + clock * 2.2 + sin(q.y * 0.35))
			+ sin(q.y * 0.7 + q.x * 0.125 - clock * 1.7);
	}
	vec3 light = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec4 lamp = lights[i];
		vec2 delta = p - lamp.xy;
		float r2 = dot(delta, delta) / (lamp.z * lamp.z);
		if (r2 >= 1.0) { continue; }
		bool warm = lamp.w > 0.0;
		vec3 tint = warm ? vec3(1.0, 0.49, 0.135) : vec3(0.27, 0.78, 1.0);
		float facing = dot(normal, normalize(vec3(-delta, 95.0)));
		float diffuse = falloff(r2) * (0.78 + 0.32 * facing);
		float wick = smoothstep(0.32, 0.92, warm ? base.r : base.b);
		float bloom = 0.097 * exp2(-r2 * 37.0) + 0.52 * exp2(-r2 * 350.0) * wick;
		vec3 glow = (base * 1.06 + 0.065) * diffuse + bloom;
		if (warm && river > 0.0 && delta.y > 0.0) {
			float streak = (delta.x + 14.0 * waves) / 35.0;
			glow += river * exp2(-streak * streak) * (0.50 + 0.24 * waves)
				* smoothstep(25.0, 90.0, delta.y) * (1.0 - smoothstep(0.40, 1.0, r2));
		}
		light += glow * tint * abs(lamp.w) * (1.0 - 0.42 * daylight);
	}
	vec2 edge = 2.0 * UV - 1.0;
	color *= 1.0 - 0.13 * smoothstep(0.45, 2.0, dot(edge, edge));
	COLOR = vec4(color + (1.0 - 0.88 * color) * (1.0 - exp(-light * 1.32)), 1.0);
}
