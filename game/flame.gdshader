// A jet's flame: a cone eaten away by noise, white to yellow to orange.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform vec3 hot = vec3(1.0, 0.55, 0.12);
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
	float n = n2(vec2(side * 9.0, along * 5.0 - now_s * 26.0)) * 0.65 + n2(vec2(side * 17.0 + 4.0, along * 9.0 - now_s * 40.0)) * 0.35;
	float k = along + (n - 0.5) * 0.75;
	if (k > 0.86) discard;
	vec3 c = k < 0.20 ? vec3(1.0, 0.98, 0.86) : (k < 0.42 ? mix(hot, vec3(1.0, 0.95, 0.55), 0.62) : (k < 0.66 ? hot : hot * vec3(0.86, 0.45, 0.45)));
	ALBEDO = pow(c, vec3(2.2)) * (k < 0.42 ? 2.4 : 1.5);
	if (lavish > 0.5) {                          // glowing gas: thin at its end, blue-white at the nozzle, with the knots of a fast jet in it
		float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float s = along + (n - 0.5) * 0.30;
		if (smoothstep(0.98, 0.30, s) * 0.92 < j) discard;
		float knots = 0.5 + 0.5 * cos(along * 34.0);
		vec3 e = mix(vec3(0.86, 0.92, 1.0), mix(hot, vec3(1.0, 0.82, 0.52), 0.45), smoothstep(0.02, 0.24, s));
		e = mix(e, hot * vec3(0.92, 0.55, 0.42), smoothstep(0.30, 0.85, s));
		ALBEDO = pow(e, vec3(2.2)) * mix(2.3, 0.75, smoothstep(0.05, 0.75, s)) * (1.0 + 0.55 * knots * smoothstep(0.7, 0.1, along));
	}
}
