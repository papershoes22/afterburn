// Damp air squeezed white around a jet near the speed of sound: a thin torn cone behind the wings.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform float k = 0.0;
varying float along;
varying float side;

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	along = COLOR.r;
	side = COLOR.g;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float dith = (float(m[p.y * 4 + p.x]) + 0.5) / 16.0;
	float n = n2(vec2(side * 22.0, along * 4.0 - now_s * 22.0)) * 0.6 + n2(vec2(side * 60.0, along * 9.0 - now_s * 34.0)) * 0.4;
	float a = k * smoothstep(0.0, 0.18, along) * (1.0 - smoothstep(0.62, 1.0, along)) * (0.30 + 0.85 * n);
	if (a < dith) discard;
	ALBEDO = pow((amb_col * 1.1 + sun_col * 0.55) * (0.85 + 0.25 * n), vec3(2.2));
}
