shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vision : filter_linear, repeat_disable;
uniform sampler2D land : source_color, filter_nearest, repeat_disable;
uniform sampler2D paths : filter_linear, repeat_disable;
uniform bool snow;
uniform bool roads;
uniform vec2 foot;
uniform float town_edge;
uniform bool sheltered;

void fragment() {
	vec2 d = vec2(0.72) / vec2(textureSize(vision, 0));
	vec2 sight = texture(vision, UV).rg * 0.36;
	sight += (texture(vision, UV + d).rg + texture(vision, UV - d).rg +
	          texture(vision, UV + vec2(d.x, -d.y)).rg + texture(vision, UV + vec2(-d.x, d.y)).rg) * 0.16;
	vec2 near = (UV * vec2(textureSize(vision, 0)) - foot + vec2(0.0,1.3)) * vec2(1.0,0.67);
	sight.r = sheltered ? 0.0 : max(sight.r, 1.0 - smoothstep(2.3,3.8,length(near)));
	// The boundary can bisect a visibility cell. Apply it after filtering.
	if (UV.x <= town_edge) { sight.r = 1.0; }
	// The map remembers geography, never the live actors or their HUD.
	vec3 old = texture(land, UV).rgb;
	if (snow) { old = vec3(0.68 - old.r * 22.0); }
	if (roads) {
		vec3 route = texture(paths, UV).rgb;
		// Open ground covers most of the painting. Keep the old roads legible over it.
		float ground = smoothstep(0.08, 0.22, max(route.r, route.b));
		old = mix(old, vec3(0.70), 0.16 * ground + 0.46 * smoothstep(0.08, 0.22, route.b));
	}
	float value = dot(old, vec3(0.25, 0.55, 0.20));
	vec3 ink = vec3(0.048, 0.084, 0.135) + vec3(0.013,0.021,0.026) * sin(dot(UV,vec2(22.0, 19.0)) + 1.8 * sin(UV.y * 21.0));
	vec3 memory = ink + vec3(0.33,0.42,0.49) * value + old * 0.12;
	COLOR = vec4(mix(ink, memory, smoothstep(0.03,0.95,sight.g)), 1.0 - smoothstep(0.18,0.96,sight.r));
}
