// The air in front of a plane that comes back from space, squeezed until it glows.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;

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
	float n = n2(vec2(side * 34.0, along * 2.2 - now_s * 17.0)) * 0.55 + n2(vec2(side * 90.0, along * 5.0 - now_s * 29.0)) * 0.45;      // long streaks
	float a = k * (1.0 - smoothstep(0.05, 1.0, along)) * smoothstep(0.22, 0.80, n) * 1.35;
	a = floor(a * 6.0 + 0.5) / 6.0;
	if (a <= 0.01) discard;
	vec3 c = mix(vec3(1.0, 0.28, 0.08), vec3(1.0, 0.80, 0.45), clamp(a * 1.1 - 0.2, 0.0, 1.0));
	ALBEDO = c * a * 2.4;
	ALPHA = 1.0;
}
