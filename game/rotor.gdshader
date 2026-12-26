// A rotor that turns too fast to see: a thin veil, denser right behind each blade, with a ring where the painted tips run.
// craft.gd (_show_rotors) shows the blades themselves while it is slow, and this instead of them when it is quick.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform vec3 hub = vec3(0.0);      // its middle, and two directions across it (in the model's own space)
uniform vec3 along = vec3(1.0, 0.0, 0.0);
uniform vec3 across = vec3(0.0, 0.0, 1.0);
uniform float wide = 7.0;          // how far the blades reach
uniform float blades = 2.0;
uniform float turned = 0.0;        // where the first blade is now
uniform float smear = 0.5;         // how far it has come since the last picture (radians)
uniform float k = 1.0;             // 0 = standing still, 1 = as fast as it goes
uniform float shade = 1.0;
uniform float hurt = 0.0;
global uniform float thermal;
varying vec3 at;
varying vec3 wp;
varying float far;                 // the air between it and us: for each corner, not for each pixel (it cost more than all the rest)
varying vec3 air_col;

void vertex() {
	at = VERTEX - hub;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 way = wp - CAMERA_POSITION_WORLD;
	far = haze(CAMERA_POSITION_WORLD, wp, length(way));
	air_col = haze_col(normalize(way), CAMERA_POSITION_WORLD.y);
}

void fragment() {
	float d;
	if (lavish > 0.5) {
		d = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)) + now_s * 0.618));
	} else {
		ivec2 p = ivec2(FRAGCOORD.xy) & ivec2(3);
		int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
		d = (float(m[p.y * 4 + p.x]) + 0.5) / 16.0;
	}
	vec2 q = vec2(dot(at, along), dot(at, across));
	float r = length(q) / wide;
	if (r > 1.0) discard;
	float gap = 6.2831853 / blades;
	float behind = mod(turned - atan(q.y, q.x), gap);          // how long ago a blade was here
	float a = 0.085 + 0.50 * exp(-behind / max(smear, 0.05) * 1.6);
	a *= mix(1.0, 0.72, r) * smoothstep(0.02, 0.10, r);
	float tip = smoothstep(0.945, 0.955, r) * (1.0 - smoothstep(0.990, 1.0, r));
	a = mix(a, max(a, 0.13) * 1.15, tip);
	a *= mix(0.42, 1.0, smoothstep(8.0, 24.0, length(CAMERA_POSITION_WORLD - wp)));      // (who sits under it looks through it)
	if (a * k < d) discard;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(cross(dFdx(wp), dFdy(wp)));
	if (dot(n, v) < 0.0) n = -n;
	vec3 c = mix(vec3(0.115, 0.120, 0.128), vec3(0.80, 0.42, 0.18), tip * 0.75);
	float glint = pow(max(dot(n, normalize(v + sun_dir)), 0.0), 24.0);
	vec3 col = c * (amb_col * 0.95 + sun_col * (0.35 + 0.65 * max(dot(n, sun_dir), 0.0)) * shade + flash * 0.7) + sun_col * glint * 0.30 * shade;
	col = mix(col, vec3(1.0), hurt * 0.7);
	col = thermal > 0.5 ? vec3(0.32) : mix(col, air_col, far);
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
