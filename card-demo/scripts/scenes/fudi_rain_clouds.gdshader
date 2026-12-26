shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform bool storm;
uniform float flash;
varying vec2 pixel;

void vertex() {
	pixel = VERTEX;
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	// Scroll the two stacked strips at different rates, in whole art pixels.
	ivec2 x = ivec2(mod(floor(pixel.x) - floor(clock * vec2(5.0, 12.0)), float(size.x)));
	int y = int(pixel.y);
	vec4 back = texelFetch(TEXTURE, ivec2(x.x, y), 0);
	vec4 front = texelFetch(TEXTURE, ivec2(x.y, y + size.y/2), 0);
	vec4 cloud = mix(back, front, front.a);
	float glow = flash * (1.0 - smoothstep(0.0, 0.13, abs(UV.x - 0.72)));
	float rim = smoothstep(0.22, 0.65, cloud.b);
	cloud.rgb += vec3(0.54, 0.69, 1.0) * glow * (rim + 0.29);
	cloud.a *= (storm ? 0.73 : 0.42) + glow * 0.22;
	COLOR = cloud;
}
