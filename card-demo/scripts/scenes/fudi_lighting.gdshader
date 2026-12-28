shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scenery : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 view;
uniform vec4 sky;
uniform float clock;
uniform float daylight;
uniform sampler2D drift : filter_linear, repeat_enable;
uniform sampler2D foliage : filter_linear, repeat_disable;
uniform sampler2D branches : source_color, filter_linear, repeat_disable;
uniform vec2 tile;
uniform vec2 crown;
uniform float canopy;
uniform float wind;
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
	// The painted ground, buildings and foliage share the props' two-pixel grid.
	// Actors, combat telegraphs and the HUD draw after this pass.
	vec2 grid = (floor(p / 2.5) + 0.5) * 2.5;
	vec2 step_px = 1.0 / (fwidth(UV) * view.zw);
	// Snap to pixel centres, including on the boundary of two source texels.
	vec2 shift = clamp(grid - view.xy, vec2(0.6), view.zw - 0.6) - (p - view.xy);
	vec2 sample_uv = SCREEN_UV + floor(shift * step_px + 0.51) * SCREEN_PIXEL_SIZE;
	vec3 base = texture(scenery, sample_uv).rgb;
	// Read neighbouring texels for relief without filtering the visible artwork.
	vec3 normal = vec3(0.0, 0.0, 1.0);
	if (relief) {
		vec2 texel = 2.5 * step_px * SCREEN_PIXEL_SIZE;
		vec2 dx = vec2(texel.x, 0.0);
		vec2 dy = vec2(0.0, texel.y);
		vec2 slope = vec2(height_at(sample_uv - dx) - height_at(sample_uv + dx),
			height_at(sample_uv - dy) - height_at(sample_uv + dy));
		normal = normalize(vec3(slope * 1.4, 1.0));
	}

	float haze = sin(p.x * 0.006 + p.y * 0.009 + clock * 0.16)
		+ sin(p.y * 0.021 - p.x * 0.002 + clock * 0.26);
	vec3 color = base * sky.rgb + vec3(0.18, 0.34, 0.60) * (0.065 + sky.a * (1.0 + 0.42 * haze));
	float sun = dot(normal.xy, vec2(-0.74, -0.67));
	color += base * sky.rgb * sun * 0.38 * daylight;
	color += base * vec3(0.0,0.055,0.142) * (1.0 - daylight);
	vec2 path = (p - hero + vec2(0.0, 28.0)) / vec2(455.0, 336.0);
	float focus = falloff(dot(path, path));
	// World-space gaps stay over the same ground as the camera moves.
	// Fine leaves bend with the wind while the larger shadows stay anchored.
	if (relief && canopy > 0.0) {
		float sway = sin(2.5 * clock - dot(grid, vec2(0.006, 0.002))) * wind;
		vec2 grove = grid * vec2(0.00044, 0.00074);
		float opening = texture(drift, grove).g;
		float leaves = texture(drift, grove * 6.6 + vec2(0.018 * sway, 0.0)).r;
		float gaps = smoothstep(0.43, 0.72, opening * 0.76 + leaves * 0.24 + focus * 0.28);
		vec3 shade = color * vec3(0.54, 0.69, 0.87) + vec3(0.017, 0.033, 0.052);
		vec3 lit = color * vec3(1.13, 1.06, 0.95) + vec3(0.035, 0.023, 0.0);
		color = mix(color, mix(shade, lit, gaps), canopy);
		float slant = grid.x - grid.y * 0.82 + 3.0 * sway;
		vec2 rays = texture(drift, vec2(slant / 1400.0, 0.31 + grid.y * 0.000027)).rg;
		float shaft = smoothstep(0.52, 0.83, rays.r * 0.63 + rays.g * 0.37);
		color += (1.0 - color) * vec3(1.0, 0.83, 0.48) * shaft * canopy * 0.37 * (1.0 - UV.y);
	}
	color += focus * (base * vec3(0.35, 0.24, 0.115) + vec3(0.055, 0.04, 0.022));
	float distance_haze = (1.0 - smoothstep(0.0, 0.54, UV.y + 0.028 * haze)) * (1.0 - focus);
	vec3 air = mix(vec3(0.13, 0.19, 0.32), vec3(0.45, 0.61, 0.69), daylight);
	color = mix(color, air, distance_haze * (0.21 + 0.84 * sky.a));

	float river = 0.0;
	float waves = 0.0;
	if (water && texture(shore, p / extent).r > 0.17) {
		// Painted water only. Exclude warm planks and foreground scenery.
		river = smoothstep(0.045, 0.14, min(base.g, base.b) - base.r);
		vec2 q = floor(p / 2.5);
		waves = sin(q.y * 1.52 + clock * 2.2 + sin(q.y * 0.35))
			+ sin(q.y * 0.7 + q.x * 0.125 - clock * 1.7);
		float glint = smoothstep(1.73 - 0.26 * wind, 1.98, waves);
		color += vec3(0.42, 0.62, 0.70) * river * glint * (0.14 + 0.46 * daylight);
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
	color *= 1.0 - 0.21 * smoothstep(0.45, 2.0, dot(edge, edge)) * (1.0 - focus);
	color *= 1.0 - vec3(0.20, 0.15, 0.085) * smoothstep(0.78, 1.0, UV.y) * (1.0 - focus);
	color += (1.0 - 0.88 * color) * (1.0 - exp(-light * 1.32));
	// The near bank passes faster than the ground. Only frame patches of
	// painted foliage, never put a new obstacle on a road or over an actor.
	if (relief && tile.x >= 0.0 && UV.y > 0.78) {
		vec2 land = clamp(grid / extent, vec2(0.004), vec2(0.996));
		vec3 mask = texture(foliage, (tile + land) / 3.0).rgb;
		float cover = smoothstep(0.02, 0.73, max(mask.b, mask.g));
		float sway = sin(clock * 2.5 - grid.x * 0.006) * wind;
		float u = fract((grid.x + view.x * 0.16 + sway * 6.0) / 425.0);
		float v = 0.30 + (grid.y - view.y - view.w) / 440.0 + 0.06 * sin(view.y * 0.009 + grid.x * 0.004);
		vec4 leaf = texture(branches, (crown + vec2(u, max(0.0, v))) / vec2(7.0, 4.0));
		vec3 near_color = leaf.rgb * sky.rgb * vec3(0.32, 0.43, 0.56) + vec3(0.013, 0.03, 0.054);
		color = mix(color, near_color, 0.88 * leaf.a * cover * smoothstep(0.78, 0.98, UV.y));
	}
	COLOR = vec4(color, 1.0);
}
