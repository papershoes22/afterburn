// A jet's flame as light: it adds itself to what is behind it, in clean steps. A blue-white root, the bright knots of a fast jet on
// its axis, gold round them, red where it ends.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never;

#include "res://air.gdshaderinc"

uniform vec3 hot = vec3(1.0, 0.55, 0.12);
varying float along;
varying float side;
varying vec3 out_way;
varying vec3 eye_way;
varying vec3 axis;

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	along = COLOR.r;
	side = COLOR.g;
	out_way = (MODELVIEW_MATRIX * vec4(VERTEX.xy, 0.0, 0.0)).xyz;
	eye_way = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
}

void fragment() {
	float n = n2(vec2(side * 7.0, along * 4.0 - now_s * 24.0)) * 0.6 + n2(vec2(side * 15.0 + 4.0, along * 9.0 - now_s * 38.0)) * 0.4;
	vec3 ow = normalize(out_way), ew = normalize(eye_way), ax = normalize(axis);
	vec3 across = ew - ax * dot(ew, ax);                     // what is left of the way to the eye when one looks along the flame: from behind that is little
	float side_on = length(across);
	float core = clamp(1.0 - length(cross(ow, across / max(side_on, 0.001))) * 0.98, 0.0, 1.0);      // 1 on the axis as one sees it, 0 at the edge
	core = mix(1.0, sqrt(core), smoothstep(0.03, 0.22, side_on));
	core = mix(core, core * core, 0.55);
	float knots = pow(0.5 + 0.5 * cos(along * 40.0 - 0.8), 2.5) * smoothstep(0.45, 0.95, core) * smoothstep(0.75, 0.08, along);
	float x = rung(core * (0.50 + 0.62 * n) * (1.0 - 0.72 * smoothstep(0.02, 0.95, along)), 9.0);      // how hot: a white heart at the nozzle, then gold, orange, red
	vec3 c = mix(hot * vec3(0.95, 0.30, 0.20), hot, smoothstep(0.08, 0.34, x)) * smoothstep(0.03, 0.30, x);
	c = mix(c, vec3(1.0, 0.86, 0.46), smoothstep(0.34, 0.60, x));
	c = mix(c, vec3(1.0, 0.98, 0.93), smoothstep(0.60, 0.84, x));
	c += vec3(0.42, 0.60, 1.0) * rung(smoothstep(0.16, 0.0, along) * core, 5.0) * 0.45;
	c += vec3(1.0, 0.90, 0.70) * rung(knots, 4.0) * 0.55;
	if (x < 0.07) discard;
	ALPHA = clamp(smoothstep(0.10, 0.46, x) * 0.94, 0.16, 0.94);      // (its heart hides what is behind it, its skin is only light)
	float start = smoothstep(0.0, 0.035, along + (core - 0.6) * 0.05);      // (no pale ring where it leaves the nozzle)
	ALPHA *= start;
	ALBEDO = pow(c, vec3(2.0)) * mix(0.75, 1.45, smoothstep(0.40, 0.85, x)) * start;
}
