// The eyepiece of the bomb sight: black around it, a worn brass rim with marks, the glass a little darker towards the edge.
shader_type canvas_item;

uniform vec2 size = vec2(427.0, 267.0);
uniform float on = 1.0;              // 0 = shut, 1 = open: the iris

float bayer(vec2 f) {
	ivec2 p = ivec2(f) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[p.y * 4 + p.x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 q = floor(UV * size) + 0.5 - size * 0.5;
	float r = length(q);
	float big = size.y * 0.485 * mix(0.15, 1.0, on);
	float d = bayer(floor(UV * size));
	float a = atan(q.y, q.x) / TAU;
	if (r < big) {
		float edge = smoothstep(big * 0.80, big, r);
		COLOR = vec4(0.0, 0.02, 0.02, floor(edge * 0.75 * 5.0 + d) / 5.0);
	} else if (r < big + 5.0) {
		float light = 0.55 + 0.45 * dot(q / r, normalize(vec2(-0.6, -0.8)));
		vec3 c = mix(vec3(0.20, 0.15, 0.08), vec3(0.72, 0.56, 0.28), floor(light * 5.0 + d) / 5.0);
		float tick = abs(fract(a * 36.0 + 0.5) - 0.5);
		if (tick < 0.055 && r < big + 4.0) c = vec3(0.95, 0.90, 0.72);
		if (r > big + 4.0) c *= 0.45;
		COLOR = vec4(c, 1.0);
	} else {
		float n = fract(sin(dot(floor(q / 2.0), vec2(12.9898, 78.233))) * 43758.5453);
		COLOR = vec4(vec3(0.030, 0.034, 0.040) + 0.008 * n + 0.02 * smoothstep(40.0, 0.0, r - big - 5.0), 1.0);
	}
}
