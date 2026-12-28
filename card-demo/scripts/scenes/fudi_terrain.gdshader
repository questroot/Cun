shader_type canvas_item;
render_mode unshaded;

uniform sampler2D brushes : filter_nearest, repeat_disable;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform ivec2 grid_origin;
uniform vec2 extent;
uniform bool snowridge;
uniform sampler2D paths : filter_linear, repeat_disable;
uniform sampler2D terrace : source_color, filter_nearest, repeat_disable;
uniform vec4 terrace_area;
uniform float snow_cover;
uniform bool open_path;
uniform bool masonry;
uniform bool bridge;
uniform vec4 paving : source_color;
uniform sampler2D painting : source_color, filter_nearest, repeat_disable;
uniform sampler2D foliage : filter_linear, repeat_disable;
uniform float wind;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform sampler2D current : filter_linear, repeat_enable;
uniform sampler2D rings : filter_nearest, repeat_disable;
uniform float rain;
uniform float wetness;
uniform float clock;
uniform int season;
uniform int lantern_count;
uniform vec2 lanterns[3];
uniform sampler2D lamp_art : source_color, filter_nearest, repeat_disable;

int cell(ivec2 at, ivec2 size) {
	return int(round(texelFetch(cells, grid_origin + clamp(at, ivec2(0), size - 1), 0).r * 255.0));
}

// The visible tile straddles four painted cells. All four materials use the
// same 16 cutouts, so adjoining edges meet without softening individual pixels.
int terrain(vec2 uv, float drift, out float edge) {
	ivec2 size = snowridge ? textureSize(cells, 0) : ivec2(192, 128);
	vec2 grid = uv * vec2(size) - 0.5;
	ivec2 p = ivec2(floor(grid));
	ivec4 ids = ivec4(cell(p, size), cell(p + ivec2(1, 0), size),
		cell(p + ivec2(0, 1), size), cell(p + ivec2(1), size));
	edge = 0.5;
	if (all(equal(ids, ivec4(ids.x)))) {
		return ids.x;
	}
	ivec2 local = ivec2(fract(grid) * 16.0);
	for (int k = 4; k > 0; k--) {
		ivec4 hit = ivec4(greaterThanEqual(ids, ivec4(k)));
		int mask = hit.x + 2 * hit.y + 4 * hit.z + 8 * hit.w;
		if (mask == 0) { continue; }
		float d = texelFetch(brushes, ivec2(512 + 16 * mask, 256) + local, 0).r - 0.5;
		d += drift * (k == 4 ? 0.28 : 1.0);
		edge = min(edge, abs(d));
		if (d > 0.0) { return k; }
	}
	return 0;
}

float relief(int kind, ivec2 at) {
	ivec2 origin = ivec2(kind % 3, kind / 3) * 256;
	if (kind == 4) { at.x += 97 * (at.y / 256); }
	return texelFetch(brushes, origin + at % 256, 0).r - 0.502;
}

// Same travelling gust as the individual herbs. Only painted leaves move.
vec3 windblown(vec3 base, vec2 uv, vec2 p) {
	vec2 local = clamp(uv * vec2(192, 128), vec2(0.25), vec2(191.75, 127.75));
	vec3 mask = texture(foliage, (vec2(grid_origin) + local) / vec2(576, 384)).rgb;
	if (wind > 0.0 && mask.r > 0.06) {
		vec2 world = p * 2.5;
		float phase = 2.5 * clock - dot(world, vec2(0.006, 0.002));
		float ripple = 4.3 * clock - dot(world, vec2(0.012, -0.018));
		float bend = wind * (0.22 + 0.78 * sin(phase) + 0.20 * sin(ripple));
		float shift = round(5.0 * mask.r * bend);
		base = texture(painting, uv - vec2(shift, 0.0) / vec2(textureSize(painting, 0))).rgb;
	}
	if (mask.b > 0.04) {
		float cover = mask.b * smoothstep(0.015,0.12, base.g - base.b) * smoothstep(-0.06,0.035, base.g - base.r);
		float value = dot(base, vec3(0.30,0.59,0.11));
		float tuft = relief(1, ivec2(p));
		// Cluster highlights on the painted canopy, leaving roofs and paths intact.
		float sun = smoothstep(0.25, 0.62, value + tuft);
		vec3 leaves = base * mix(vec3(0.83, 0.96, 1.05), vec3(1.12, 1.06, 0.93), sun);
		leaves += vec3(0.10, 0.07, 0.02) * floor(sun * 3.0) / 3.0;
		if (season == 0) {
			leaves += vec3(0.018, 0.052, 0.01);
		} else if (season == 2) {
			leaves = vec3(1.48,0.88,0.42) * value + vec3(0.11,0.045,0.01) + tuft * vec3(0.32,0.67,0.04);
		} else if (season == 3) {
			float frost = smoothstep(0.19,0.57, value + tuft);
			leaves = vec3(0.78,0.88,1.01) * value + vec3(0.37,0.40,0.43) * frost;
		}
		base = mix(base, leaves, cover);
	}
	if (wind > 0.0 && rain == 0.0 && mask.g > 0.02 && season != 3) {
		// One drifting grain per cell, on the same two-pixel grid as the grass.
		vec2 span = vec2(38.0, 31.0);
		vec2 cell = floor(p / span);
		float seed = fract(dot(cell, vec2(0.391, 0.719)) + cell.x * cell.y * 0.013);
		float t = fract(clock * (0.21 + wind * 0.28) + seed);
		float height = 6.0 + 14.0 * fract(43.0 * seed) + 3.0 * sin(8.0*t + 24.0*seed) + 5.0*t;
		vec2 delta = mod(p, span) - floor(vec2(2.0 + 34.0*t, height));
		if (delta.y == 0.0 && (delta.x == 0.0 || delta.x == -1.0)) {
			float glint = mask.g * sin(t * 3.14159) * (delta.x == 0.0 ? 1.0 : 0.32);
			base += (season == 2 ? vec3(0.94,0.31,0.04) : vec3(1.15, 0.93, 0.43)) * glint;
		}
	}
	return base;
}

// One staggered drop per patch. Keep only the bright rim of the workshop sprite.
float raindrop(vec2 p) {
	if (rain == 0.0) { return 0.0; }
	vec2 span = vec2(104.0, 54.0);
	vec2 cell = floor(p / span);
	float seed = dot(cell, vec2(0.317, 0.719));
	float cycle = clock * rain + seed;
	float age = fract(cycle) / rain;
	if (age >= 0.54) { return 0.0; }
	vec2 pos = fract((seed + floor(cycle)) * vec2(3.721, 6.389));
	ivec2 xy = ivec2(mod(p, span) - floor(pos * (span - vec2(56.0, 14.0))));
	if (xy.x < 0 || xy.x >= 56 || xy.y < 0 || xy.y >= 14) { return 0.0; }
	int frame = int(age / 0.06);
	vec4 ring = texelFetch(rings, xy + ivec2(frame % 2 * 56, frame / 2 * 14), 0);
	return smoothstep(0.28, 0.87, ring.g * ring.a) * (1.0 - age * 1.5);
}

// Sample the painted riverbed before roads, props and actors are drawn.
vec3 riverbed(vec3 base, vec2 uv, vec2 p, float noise) {
	vec3 bank = texture(shore, uv).rgb;
	if (bank.r == 0.0) { return base; }
	float d = bank.r * (255.0 / 8.0) - 5.5;
	float depth = bank.g;
	float phase = fract(clock * 0.25 - dot(p, vec2(0.0015, 0.0054)) + noise * 0.13);
	float crest = max(0.0, 1.0 - abs(phase - 0.38) * 4.0);
	float reach = 3.0 + bank.b * 1.3;
	float edge = d + noise * 2.8 - 1.1;
	float wash = edge + crest * reach;
	if (wash < 0.0) {
		// The receding edge crossed this pixel at this phase of the last cycle.
		float retreat = 0.63 + 0.25 * edge / reach;
		float wet = smoothstep(-1.0, 0.5, edge + reach) * (1.0 - smoothstep(0.0, 0.6, fract(phase - retreat)));
		return base * (1.0 - wet * vec3(0.38, 0.27, 0.14));
	}
	vec3 a = texture(current, (p * vec2(0.9, 1.7) + clock * vec2(-5.0, -8.0)) / 256.0).rgb;
	vec3 b = texture(current, (p * vec2(0.62, 2.4) + clock * vec2(3.0, 7.0) + a.rg * 4.0) / 256.0).rgb;
	float ripples = a.g + b.g - 1.0;
	vec2 offset = round(vec2(a.r - b.r, ripples) * vec2(4.0, 2.5));
	vec3 bottom = texture(painting, uv + offset * 2.5 / extent).rgb;
	base = mix(base, bottom, smoothstep(1.0, 4.0, d) * 0.78);
	vec3 water = mix(vec3(0.13, 0.63, 0.49), vec3(0.01, 0.18, 0.29), depth);
	base = mix(base, water, 0.23 + 0.18 * depth);
	float caustic = smoothstep(0.59, 1.45, a.b + b.b) * (1.0 - depth);
	base += vec3(0.32, 0.67, 0.53) * (0.20 * caustic + 0.08 * ripples + 0.09 * crest);
	float glint = smoothstep(0.47, 0.56, ripples + crest * 0.20);
	float foam = (1.0 - smoothstep(0.1, 0.85 + bank.b * 1.7, wash))
		* smoothstep(0.30, 0.80, crest + ripples) * (0.21 + bank.b * 0.78);
	return base + vec3(0.63, 0.87, 0.88) * (glint * 0.36 + foam + 0.47 * raindrop(p));
}

vec3 wet_stone(vec3 base, ivec2 pixel, float noise, bool paving_stone) {
	vec2 p = vec2(pixel);
	// An uneven depression under the lamp catches light even on a grassy verge.
	vec2 lamp = vec2(0.0);
	float basin = 0.0;
	for (int i = 0; i < lantern_count; i++) {
		vec2 delta = p * 2.5 - lanterns[i];
		if (delta.y <= 0.0 || delta.y > 114.0 || abs(delta.x) > 72.0) { continue; }
		lamp = delta;
		float radius = length((lamp - vec2(0.0,57.0)) / vec2(62.0,50.0));
		basin = 1.0 - smoothstep(0.55, 0.95, radius - clamp(noise, -0.2, 0.2));
		break;
	}
	if (!paving_stone && basin == 0.0) { return base; }
	float hollow = noise + 0.66 * (texelFetch(brushes, ivec2(512, 272) + ivec2(pixel.x, pixel.y * 2) % ivec2(256, 240), 0).r - 0.5);
	float wet = wetness * (paving_stone ? 1.0 : basin);
	float pool = smoothstep(0.36, 0.45, hollow + 0.24 * basin + wetness * 0.32) * wet;
	base *= mix(vec3(1.0), vec3(0.66, 0.74, 0.81), wet);
	if (pool > 0.0) {
		float sky = 0.4 + 0.3 * sin(p.y * 0.13 + noise * 5.0);
		vec3 reflection = vec3(0.16, 0.29, 0.36) + vec3(0.18, 0.31, 0.35) * (sky + 1.4 * raindrop(p));
		if (lamp.y > 0.0) {
			float ripple = sin(1.9*p.y + 3.0*clock) * rain * 6.0 + noise * 25.0;
			vec2 mirror = vec2(0.5 + (lamp.x-ripple)/64.0, 1.0-lamp.y/96.0);
			vec4 reflected = texture(lamp_art, mirror);
			reflection = mix(reflection, reflected.rgb, reflected.a * 0.94);
			vec2 q = (lamp - vec2(ripple, 58.0)) / vec2(21.0, 34.0);
			reflection += vec3(1.32,0.64,0.15) * exp(-dot(q,q)) * (0.85 + 0.15*sin(p.y*2.1));
		}
		base = mix(base, reflection, 0.71 * pool);
	}
	return base;
}

vec3 lay_path(vec3 original, ivec2 pixel, float noise, bool detail, vec3 d) {
	// Permanent open ground is already painted. Only the changing route needs a new surface.
	float clearance = max(d.r, d.b);
	if (!open_path || d.g < -27.0 || (!bridge && d.r >= d.g)) {
		float edge = clearance + 5.0 * noise;
		float lip = 1.0 - smoothstep(0.0, 18.0, abs(edge));
		return original * (0.78 + 0.22 * smoothstep(-25.0, 5.0, edge) - 0.22 * lip)
			+ vec3(0.15, 0.12, 0.08) * (1.0 - smoothstep(0.0, 5.0, abs(edge - 6.0)));
	}
	float bank = max(d.r, d.g);
	bool deck = bridge && open_path && d.g > 0.0;
	if (bank < -28.0 || (!deck && d.b > 66.0)) { return original; }
	float stone = relief(3, pixel);
	float silt = relief(0, pixel) + relief(0, pixel / 3) + noise * 0.27;
	float shoulder = bank + stone * 33.0 + noise * 42.0;
	float moss = smoothstep(22.0, 69.0, 82.0 - shoulder + noise * 135.0);
	vec3 base = paving.rgb;
	float weeds = relief(1, pixel);
	float grain = masonry ? mix(relief(4, pixel), stone + weeds, moss * 0.68) : mix(stone, weeds, moss);
	vec3 bank_color = vec3(0.54, 0.71, 0.48);
	if (detail && season == 2) { bank_color = vec3(0.98,0.59,0.27); }
	if (detail && season == 3) { bank_color = vec3(1.05,1.20,1.49); }
	base = mix(base, base * bank_color, moss * 0.66);
	base += (grain + silt * 0.73 + moss * weeds * 0.8) * vec3(1.07, 1.0, 0.84);
	// Rough edges on raised stone paths and gravel shores.
	if (shoulder < 6.0) {
		base = shoulder > 0.0 ? base * 1.26 : base * 0.56;
	}
	if (open_path) {
		if (deck) {
			int x = pixel.x % 11;
			base = vec3(0.61, 0.39, 0.23) + silt + relief(2, pixel.yx);
			if (x == 0 || d.g < 8.0) { base *= 0.48; }
			if (x == 1 || (d.g >= 8.0 && d.g < 13.0)) { base *= 1.25; }
			if (d.g > 14.0 && d.g < 20.0 && x >= 4 && x <= 5) { base *= 0.52; }
			return base;
		} else if (!bridge && d.g > d.r) {
			float wave = detail ? sin(float(pixel.y) * 0.25 + noise * 4.0 - clock * 2.3) : 0.0;
			float ripple = relief(2, pixel);
			float water = smoothstep(0.0, 0.21, noise + wave * 0.06 + ripple);
			base *= 1.0 - smoothstep(-0.14, 0.0, noise) * (0.11 + 0.05 * wave);
			base = mix(base, vec3(0.18, 0.44, 0.42) + ripple, water);
			float shine = smoothstep(0.93, 1.0, wave + ripple);
			if (detail) { shine += raindrop(vec2(pixel)); }
			base += vec3(0.13, 0.27, 0.24) * shine * water;
		}
	}
	float mask = smoothstep(-27.0, 9.0, shoulder) * (1.0 - smoothstep(-17.0, 66.0, d.b));
	if (detail && masonry && wetness > 0.0) { base = wet_stone(base, pixel, noise, true); }
	return mix(original, base, mask * 0.96);
}

// Mottled banks fill before the worn centre. Retain the dark joints between stones.
vec3 powder(vec3 base, ivec2 pixel, float noise, float bank) {
	float mound = relief(0, pixel / 4) * 1.6 + noise * 0.79;
	float fill = snow_cover + mound + (1.0 - smoothstep(0.0, 65.0, bank)) * 0.21;
	float depth = smoothstep(0.10, 0.84, fill) * min(1.0, snow_cover * 4.0);
	float light = dot(base, vec3(0.30,0.58,0.12));
	vec3 dust = vec3(0.63,0.74,0.83) + mound * 0.34 + (light - 0.35) * 0.72;
	if (fill > 0.95 && noise > 0.13) { dust += 0.09; }
	return mix(base, dust, depth * (fill > 0.84 ? 0.84 : 0.68));
}

void fragment() {
	// 2.5 world units at the exploration camera's 0.8 scale = 2 display pixels.
	ivec2 pixel = ivec2(floor(UV * extent / 2.5));
	float snow = texelFetch(brushes, ivec2(512, 272) + pixel % ivec2(256, 240), 0).r - 0.5;
	float edge;
	vec2 uv = (vec2(pixel) + 0.5) * 2.5 / extent;
	bool detail = fwidth(UV.x) * extent.x < 8.0;
	if (detail && !snowridge) { COLOR.rgb = windblown(COLOR.rgb, UV, vec2(pixel)); }
	int kind = terrain(uv, snowridge ? snow : 0.0, edge);
	float grain = relief(kind, pixel);
	if (snowridge) {
		vec3 base = vec3(0.58, 0.70, 0.76);
		if (kind == 1) { base = vec3(0.37, 0.52, 0.54); }
		if (kind == 2) { base = vec3(0.32, 0.57, 0.69); }
		if (kind == 3) { base = vec3(0.37, 0.42, 0.47); }
		if (kind == 4) { base = vec3(0.44, 0.47, 0.49); }
		// Hard thresholds leave individual snow caps, pebbles and a lip of exposed ice.
		float cap = edge - grain * 0.6 - snow * 0.32;
		if (kind > 0 && cap < 0.07) {
			base = vec3(0.74, 0.85, 0.88);
		} else if (kind == 2 && cap < 0.14) {
			base = vec3(0.24, 0.48, 0.62);
		}
		float light = grain + snow * 0.32 + relief(0, pixel / 3) * 0.65;
		COLOR = vec4(mix(texture(painting, uv).rgb, base + light * vec3(1.08, 1.0, 0.83), kind == 3 || kind == 4 ? 0.45 : 0.12), 1.0);
		if (detail && kind != 2 && snow_cover > 0.0) {
			COLOR.rgb = powder(COLOR.rgb, pixel, snow, 100.0);
		}
	} else if (kind != 0) {
		// Keep the original warm/cool lighting and patina underneath the stonework.
		vec3 tint = kind == 2 ? vec3(0.74, 1.0, 1.04) : vec3(1.08, 1.0, 0.87);
		float strength = kind == 4 ? 0.81 : (kind == 3 ? 0.64 : 0.6);
		COLOR.rgb += grain * strength * tint;
	}
	if (!snowridge) {
		// The WebP paintings contain partial alpha. The ground is a solid background.
		COLOR.a = 1.0;
		// The minimap shares the material, but needs only the static geography.
		if (detail) {
			COLOR.rgb = riverbed(COLOR.rgb, uv, vec2(pixel), snow);
			if (wetness > 0.0 && (kind == 4 || lantern_count > 0)) { COLOR.rgb = wet_stone(COLOR.rgb, pixel, snow, kind == 4); }
		}
		vec3 d = texture(paths, uv).rgb * 255.0 - 32.0;
		COLOR.rgb = lay_path(COLOR.rgb, pixel, snow, detail, d);
		if (detail) {
			vec2 local = uv * extent - terrace_area.xy;
			if (all(greaterThanEqual(local, vec2(0.0))) && all(lessThan(local, terrace_area.zw))) {
				vec4 rock = texture(terrace, local / terrace_area.zw);
				COLOR.rgb = mix(COLOR.rgb, rock.rgb, rock.a);
			}
			// Only permanent paths hold snow. Gated boardwalks and shallows stay exposed.
			float bank = max(d.r, d.b);
			if (snow_cover > 0.0 && bank > 0.0 && bank + 42.0 * snow > 4.0 && !(open_path && d.g > 0.0)) {
				COLOR.rgb = powder(COLOR.rgb, pixel, snow, bank);
			}
		}
	}
}
