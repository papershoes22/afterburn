// (trial) A jet's flame as light: it adds itself to what is behind it, in clean steps. A blue-white root, the bright knots of a fast jet on
// its axis, gold round them, red where it ends.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never;

#include "res://air.gdshaderinc"

uniform vec3 hot = vec3(1.0, 0.55, 0.12);
varying float along;
varying float side;
varying vec3 out_way;
varying vec3 eye_way;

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
}

void fragment() {
	float n = n2(vec2(side * 7.0, along * 4.0 - now_s * 24.0)) * 0.6 + n2(vec2(side * 15.0 + 4.0, along * 9.0 - now_s * 38.0)) * 0.4;
	vec3 ow = normalize(out_way), ew = normalize(eye_way);
	float core = clamp(1.0 - length(cross(ow, ew)) * 0.98, 0.0, 1.0);          // 1 on the axis as one sees it, 0 at the edge
	core = sqrt(core);
	float thin_out = 1.0 - along * along * 0.95;
	float body = core * thin_out * (0.62 + 0.76 * n) * mix(1.0, 0.80, along);
	float knots = pow(0.5 + 0.5 * cos(along * 40.0 - 0.8), 2.5) * smoothstep(0.50, 0.90, core) * smoothstep(0.80, 0.10, along);
	float x = rung(body, 9.0);
	vec3 c = mix(hot * vec3(0.95, 0.30, 0.20), hot, smoothstep(0.05, 0.30, x)) * smoothstep(0.02, 0.45, x) * 0.95;
	c += vec3(0.55, 0.66, 0.42) * smoothstep(0.30, 0.58, x) * 1.15;
	c += vec3(0.30, 0.42, 0.70) * smoothstep(0.52, 0.80, x) * 0.95;
	c += vec3(0.50, 0.66, 1.0) * rung(smoothstep(0.34, 0.0, along) * core, 5.0) * 0.60;
	c += vec3(1.0, 0.92, 0.74) * rung(knots, 4.0) * 0.95;
	if (max(c.r, max(c.g, c.b)) < 0.06) discard;
	ALPHA = clamp(smoothstep(0.06, 0.52, x) * 0.92 + rung(knots, 4.0) * 0.5, 0.0, 0.96);      // (its heart hides what is behind it: by day light alone is not enough)
	float start = smoothstep(0.0, 0.035, along + (core - 0.6) * 0.05);      // (no pale ring where it leaves the nozzle)
	ALPHA *= start;
	ALBEDO = pow(c, vec3(1.8)) * 1.55 * start;
}
