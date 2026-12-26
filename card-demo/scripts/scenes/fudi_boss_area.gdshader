shader_type canvas_item;
render_mode unshaded;

// World units relative to the locked target, independent of camera zoom.
uniform vec2 extent;
uniform vec2 aim;
uniform vec2 zone_b;
uniform vec2 zone_c;
uniform float radius;
uniform float inner_radius;
uniform float run;
uniform float half_angle;
uniform vec4 element : source_color;
uniform float progress;
uniform bool released;
uniform int shape;
const int LINE = 1;
const int CROSS = 2;
const int SECTOR = 3;
const int RING = 4;
const int MULTI = 5;

float stroke(float d, float width) {
	return 1.0 - smoothstep(width - 0.65, width + 0.65, abs(d));
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 p = (UV - 0.5) * extent;
	if (shape == MULTI) {
		// Union of the three discs. Overlap never doubles the warning or adds a false rim.
		vec2 b = p - zone_b;
		vec2 c = p - zone_c;
		if (dot(b,b) < dot(p,p)) { p = b; }
		if (dot(c,c) < dot(p,p)) { p = c; }
	}
	vec2 q = vec2(dot(p,aim), dot(p,vec2(-aim.y, aim.x)));
	float r = length(q);
	float a = atan(q.y, q.x + 0.0001);
	float edge = radius - r;
	float travel = r / radius;
	float phase = fract(a / TAU + 0.25);
	float span = radius;
	bool lane = shape == LINE || shape == CROSS;
	if (lane) {
		if (shape == CROSS) {
			q = abs(q);
			q = vec2(max(q.x,q.y), min(q.x,q.y));
		} else {
			q.x += run * 0.5;
		}
		edge = radius - length(q - vec2(clamp(q.x, 0.0, run), 0.0));
		travel = clamp(q.x / run, 0.0, 1.0);
		phase = travel;
		span = run;
	} else if (shape == SECTOR) {
		edge = min(edge, dot(vec2(q.x, -abs(q.y)), vec2(sin(half_angle), cos(half_angle))));
		phase = 0.5 + 0.5 * a / half_angle;
	} else if (shape == RING) {
		edge = min(edge, r - inner_radius);
		span = radius - inner_radius;
		travel = (r - inner_radius) / span;
	}
	if (edge < (released ? -38.0 : -3.0)) { discard; }

	float t = progress;
	float rim = stroke(edge - 1.6, 1.9);
	float tick = lane ? q.x / 19.0 : a * (radius > 140.0 ? 52.0 : 28.0) / TAU;
	float teeth = step(0.82, fract(tick)) * stroke(edge - 8.0, 3.0);
	float chase = cos((phase * 3.0 - t * 1.35) * TAU);
	vec2 pixel = floor(p / 2.5);
	float sparks = hash(pixel);
	// A few four-point embers rise inside the footprint. The simulation clock also freezes them.
	vec2 dust = pixel + vec2(0.0, floor(t * 19.0));
	float seed = hash(floor(dust/12.0));
	vec2 star = abs(mod(dust, 12.0) - floor(vec2(3.0+6.0*seed, 3.0+6.0*fract(seed*31.0))));
	float glints = (1.0-smoothstep(0.0, 2.5, star.x+star.y+5.0*min(star.x,star.y))) *
		smoothstep(.55,.97, sin(t*18.0 + seed*130.0));
	vec3 light = element.rgb;
	vec3 hot = mix(light, vec3(1.0), .68);
	if (!released) {
		// The red boundary stays fixed. A second rail fills towards the instant of damage.
		float finish = smoothstep(.78,1.0,t);
		float charged = 1.0 - smoothstep(t - .01, t + .01, phase);
		float rail = stroke(edge - 13.0, 1.05);
		float etch;
		if (lane) {
			float y = abs(q.y);
			float arrow = abs(fract((q.x + y*.85 - t*105.0)/53.0)-.5)*53.0;
			etch = stroke(arrow, 3.25) * (1.0 - smoothstep(radius*.43, radius*.59, y));
			etch += .5 * stroke(arrow-7.0, .95) * (1.0 - smoothstep(9.0, 17.0, y));
		} else if (shape == SECTOR) {
			float spoke = abs(fract((phase-.5)*8.0+.5)-.5)*r*.28;
			etch = stroke(spoke, 1.3) * smoothstep(.15,.62,travel);
			etch += .85*stroke(r - radius*.65,1.1);
			etch += stroke(abs(r - radius*.65) + spoke - 7.0, 1.2);
		} else {
			// Two counter-rotating squares within the seal. Leave the annulus core vacant.
			float angle = a + .52*t;
			float dial = abs(fract(angle * 8.0/TAU+.5)-.5) * r*TAU/8.0;
			float diamond = dial*.65 + abs(travel-.55)*span;
			if (shape == RING) {
				etch = stroke(diamond - 20.0, 1.65) + .75*stroke(diamond - 9.0,1.5);
				etch += .45 * stroke((travel-.55)*span,1.15);
			} else {
				float s1 = abs(fract(angle*4.0/TAU + .5)-.5)*PI*.5;
				float s2 = abs(fract((a-.37*t)*4.0/TAU)-.5)*PI*.5;
				etch = max(stroke(r*cos(s1) - radius*.51,1.0),stroke(r*cos(s2) - radius*.51,1.0));
				etch += stroke(r - radius*.34,1.15);
			}
		}
		float front = (travel - t) * span;
		float trail = exp(-abs(front)*.074);
		float near_edge = exp(-max(0.0,edge)*.085);
		vec3 color = mix(vec3(.39,.018,.091),vec3(1.0,.115,.045),.24 + .45*near_edge + .18*t);
		color += vec3(.33,.18,.04) * (trail + finish*.62);
		float alpha = .39 + .13*t + near_edge*.4 + trail*.13;
		float design = min(1.0,etch)*smoothstep(12.0,18.0,edge) * (.64 + .34*trail);
		color = mix(color,mix(vec3(1.0,.64,.26),hot, .52*charged),design);
		color = mix(color,mix(vec3(1.0,.43,.19),hot,charged),max(rail,teeth)*(.62 + .38*charged));
		color = mix(color, vec3(1.0,.79,.49),stroke(front,1.65)*.78);
		alpha += design*.42 + max(rail,teeth)*.33 + stroke(front,1.65)*.18;
		float shine = smoothstep(.62,1.0,chase);
		color = mix(color, mix(vec3(1.0,.49,.17),vec3(1.0,.99,.80),max(shine,finish)),rim);
		alpha = max(alpha,rim);
		color += hot*glints + light*(shine*near_edge*.37 + rail*.24);
		alpha += glints;
		color = mix(vec3(.20,.018,.078),color,smoothstep(-1.15,.0,edge));
		COLOR = vec4(color,clamp(alpha,0.0,1.0));
	} else if (edge < 0.0) {
		// Only a resolved hit spills light onto the surrounding terrain.
		float glow = 1.0 - smoothstep(0.0, .64, t);
		COLOR = vec4(light, glow * .42 * pow(1.0 + edge/38.0, 3.0));
	} else {
		// The whole footprint lights on impact. The wave travelling through it is an afterimage.
		float fade = 1.0 - smoothstep(.23, .94, t);
		float burst = 1.0 - smoothstep(0.0,.24,t);
		float wave = 1.0 - pow(1.0 - min(t*1.65,1.0),2.5);
		float d = (travel - wave)*span;
		float wake = exp(-abs(d)*.045);
		float shards = step(.38*t, sparks) * stroke(d+4.0*sin(tick*1.8+t*9.0),4.0);
		float trace = max(stroke(d+19.0,1.55),stroke(d+32.0,1.0))*.6;
		float flare = max(shards, max(trace, rim*(.7+.3*chase)));
		// Jagged channels branch along each stroke, then cool into a dark footprint.
		float course = lane ? q.y / radius * 2.2 : a * 1.91;
		float flow = floor(travel*74.0) * .085;
		float vein = abs(fract(course + sin(flow*3.1)*.13 + sin(flow*7.0 + course)*.045)-.5);
		float crack = (1.0-smoothstep(.012,.05,vein))*step(travel,wave)*(1.0-t);
		flare = max(flare,crack);
		vec3 color = mix(light*.17, light, .22 + wake*.76);
		color += light*(.64*burst + teeth*.5 + .4*exp(-vein*9.0)) + hot*(flare*.86+glints+burst*.21);
		float alpha = (.32 + .26*burst + .41*wake + .58*flare + glints)*fade;
		COLOR = vec4(color, clamp(alpha,0.0,1.0));
	}
}
