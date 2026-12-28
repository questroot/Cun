shader_type canvas_item;
render_mode unshaded;

uniform sampler2D faces : filter_nearest, repeat_disable;
uniform sampler2D drifts : filter_linear, repeat_enable;
uniform sampler2D room : source_color, filter_nearest, repeat_disable;
uniform vec2 cell;
uniform vec3 sun;
uniform float daylight;
uniform float snow;
uniform float lift;
uniform float fade;
uniform vec4 opening;

void vertex() {
	// Add a little headroom as the eaves rise. Ground and doorway remain fixed.
	VERTEX.y -= (1.0 - UV.y) * lift * 0.045 / TEXTURE_PIXEL_SIZE.y;
}

vec4 lit_wall(vec4 wall, vec2 uv) {
	vec3 data = texture(faces, (cell + uv) / vec2(5.,2.)).rgb;
	vec2 n = data.rg * 2.0 - 1.0;
	vec3 normal = vec3(n,sqrt(max(0.,1.0-dot(n,n))));
	float kind = round(data.b * 3.);
	float roof = step(1.5,kind);
	float glass = mod(kind,2.);
	float beam = max(0.,dot(sun,normal));
	if (snow > 0.0 && kind == 2.0 && wall.a > 0.9) {
		// Anchor drifts to the roof tiles, even as the eaves open.
		vec2 p = floor(uv * vec2(240.,168.));
		p.y -= abs(p.x-120.)*0.28;
		vec2 noise = texture(drifts,(p*vec2(0.93,1.85) + cell*53.0)/256.).rg;
		float drift = min(0.24,dot(noise - vec2(0.55,0.5),vec2(0.62,0.23)));
		float slope = smoothstep(0.24,0.56,-n.y);
		float shade = dot(wall.rgb,vec3(0.3,0.6,0.1));
		float warm = smoothstep(0.0,0.12,wall.r - max(wall.g,wall.b));
		float depth = snow * 0.40 + drift + slope*0.19 + min(0.45,shade)*0.23 - 0.55 - warm*0.23;
		if (depth > 0.0) {
			vec3 ice = vec3(0.45,0.60,0.74);
			vec3 crust = mix(ice,vec3(0.69,0.82,0.94),step(0.045,depth));
			vec3 powder = mix(crust,vec3(0.92,0.96,1.0),step(0.11,depth));
			wall.rgb = mix(wall.rgb,powder,0.62 + min(depth,0.16));
		}
	}
	float skylight = mix(0.87,0.98,roof);
	wall.rgb *= skylight + daylight * (beam * 0.47 - 0.13);
	wall.rgb *= 1.0 + glass * (0.56 - daylight * 0.46);
	wall.rgb *= 1.0 - smoothstep(0.80,0.99,uv.y) * 0.32;
	return wall;
}

void fragment() {
	vec2 p = vec2(UV.x,UV.y - (1.0-UV.y) * lift * 0.045);
	if (lift > 0.0) {
		vec2 q = (p - opening.xy) / opening.zw;
		q.x = 0.5 + (q.x - 0.5) / mix(0.92,1.,clamp(q.y,0.,1.));
		float edge = 1.0 - smoothstep(0.39,0.52,abs(q.x-0.5));
		float travel = q.y < 1. ? lift * edge : 0.;
		vec2 uv = p;
		uv.y += travel * (0.045 + 0.15 * smoothstep(0.,0.42,p.y));
		vec2 coord = clamp(uv,vec2(0.),vec2(1.));
		vec4 wall = lit_wall(texture(TEXTURE,coord),coord);
		if (uv.y < 0.) {wall.a = 0.;}
		if (q.x >= 0. && q.x < 1. && q.y >= 0. && q.y < 1.) {
			vec2 gap = min(q,1.-q)*vec2(320.,144.);
			float frame = min(gap.x,gap.y);
			vec3 inside = texture(room,q).rgb;
			inside *= 0.68 + 0.44*smoothstep(0.,19.,frame);
			if (frame < 3. || gap.x < 6.) {
				float gold = step(1.5,frame) - step(2.5,frame);
				inside = mix(vec3(0.18,0.09,0.10),vec3(0.80,0.52,0.25),gold);
				if (gap.y < 12. && gap.x < 7.) { inside += vec3(0.3,0.17,0.08); }
			}
			float reveal = smoothstep(0.0,0.04,q.y - 1.0 + lift*1.05);
			inside *= 0.7 + 0.3*smoothstep(0.0,0.12,q.y - 1.0 + lift*1.05);
			wall = mix(wall,vec4(inside,1.),reveal);
		}
		COLOR = wall;
	} else {
		COLOR = lit_wall(texture(TEXTURE,p),p);
		COLOR.a *= 1.0 - fade * 0.65 * (1.0 - smoothstep(0.4, 0.72, p.y));
	}
}
