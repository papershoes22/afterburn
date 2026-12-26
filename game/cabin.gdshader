// Inside the cockpit. Everything is in the pilot's own space (metres, the eye at 0, 0, 0), so nothing ever trembles, and the sun
// comes in through the real openings: the bow, the rails, the hood and the seat throw their shadows as the jet turns.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform vec3 sun = vec3(0.0, 1.0, 0.0);     // where it stands, seen from the seat
uniform vec3 up = vec3(0.0, 1.0, 0.0);      // where the sky is
uniform float shade = 1.0;                  // 0 in a cloud's shadow
uniform float mist = 0.0;
uniform float lamp = 0.0;                   // the cabin lights at night, the red of a warning
uniform vec3 lamp_col = vec3(0.35, 0.60, 0.50);
uniform vec4 frame_a = vec4(0.46, 0.62, 0.40, -0.235);     // half width, bow, top, rail
uniform vec4 frame_b = vec4(0.32, -0.185, 0.03, 0.0);      // rear arch, hood, thickness, a roof
uniform mat4 place = mat4(1.0);             // for the stick and the throttle: where they are in the cabin

varying vec3 at;
varying vec3 n0;

float bayer(vec2 f) {
	ivec2 p = ivec2(f) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[p.y * 4 + p.x]) + 0.5) / 16.0 - 0.5;
}

float grain2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.23)), dot(i + vec2(1, 0), vec2(12.99, 78.23)), dot(i + vec2(0, 1), vec2(12.99, 78.23)), dot(i + vec2(1, 1), vec2(12.99, 78.23)))) * 43758.55);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float ring(vec2 q, float wide, float top, float sill, float thick) {
	if (q.y < sill) return 0.0;
	float e = pow(pow(abs(q.x) / wide, 2.4) + pow((q.y - sill) / (top - sill), 2.4), 1.0 / 2.4);
	return smoothstep(0.985, 1.0, e) * (1.0 - smoothstep(1.0 + thick * 2.3, 1.02 + thick * 2.3, e));
}

float sunlight(vec3 p) {
	vec3 s = sun;
	if (s.y < -0.25) return 0.0;
	float k = 1.0;
	float wide = frame_a.x, sill = frame_a.w;
	if (abs(s.x) > 0.001) {                       // over the rail?
		float t = (sign(s.x) * wide - p.x) / s.x;
		vec3 q = p + s * t;
		if (q.z > -1.5 && q.z < 1.0) k *= smoothstep(sill - 0.012, sill + 0.012, q.y);
	}
	if (s.y > 0.001 && p.y < frame_b.y - 0.004) {       // under the hood?
		float t = (frame_b.y - p.y) / s.y;
		vec3 q = p + s * t;
		if (abs(q.x) < wide) k *= 1.0 - smoothstep(0.560, 0.575, -q.z) * (1.0 - smoothstep(1.40, 1.45, -q.z));
	}
	if (frame_b.w < 0.5) {
		if (frame_a.y > 0.0 && s.z < -0.001 && -p.z < frame_a.y - 0.03) {
			vec3 q = p + s * ((-frame_a.y - p.z) / s.z);
			k *= 1.0 - ring(q.xy, wide, frame_a.z, sill, frame_b.z);
		}
		if (s.z > 0.001) {
			vec3 q = p + s * ((frame_b.x - p.z) / s.z);
			k *= 1.0 - ring(q.xy, wide, 0.44, sill, 0.034);
			q = p + s * ((0.27 - p.z) / s.z);
			if (abs(q.x) < 0.23 && q.y < 0.10) k = 0.0;
		}
	} else {
		if (s.y > 0.001) {
			vec3 q = p + s * ((0.47 - p.y) / s.y);
			if (abs(q.x) < wide && q.z > -0.74) k = 0.0;
		}
		if (s.z > 0.2) k = 0.0;
	}
	return k;
}

void vertex() {
	at = (place * vec4(VERTEX, 1.0)).xyz;
	n0 = mat3(place) * NORMAL;
}

void fragment() {
	float dith = bayer(FRAGCOORD.xy);
	vec3 c = COLOR.rgb;
	vec3 v = normalize(-at);
	vec3 n = normalize(n0) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 col;
	if (COLOR.a < 0.2) {
		col = c;
	} else {
		float k = max(dot(n, sun), 0.0) * sunlight(at + n * 0.004) * shade;
		k = next_matter > 0.5 ? rung(k, 7.0) : band(k, 7.0, dith * 0.7);
		float open = 0.58 + 0.42 * clamp((at.y + 0.62) / 0.75, 0.0, 1.0);      // the floor sees little sky
		float sky = 0.5 + 0.5 * dot(n, up);
		vec3 amb = mix((amb_col + sun_col * 0.12) * vec3(0.80, 0.86, 0.90), amb_col * 1.55 + sun_col * 0.16, sky) * open;
		amb = mix(amb, vec3(dot(amb_col + sun_col * 0.35, vec3(0.33))) * open, mist * 0.6);
		col = c * (amb + sun_col * k * 1.15 + flash * 0.6 * open + lamp_col * lamp * (0.35 + 0.65 * smoothstep(0.6, 0.0, distance(at, vec3(0.0, -0.30, -0.50)))));
		vec3 h = normalize(v + sun);
		col += sun_col * pow(max(dot(n, h), 0.0), 26.0) * 0.22 * step(0.05, k);
		if (next_matter > 0.5) {                       // plastic, paint and worn metal: grain, scuffs where hands go, a cold edge from the sky and a warm one from the sun
			vec2 q = abs(n.y) > 0.6 ? at.xz : (abs(n.x) > 0.6 ? at.zy : at.xy);
			float g1 = grain2(q * 95.0), g2 = grain2(q * 21.0 + 7.0);
			float g3 = grain2(q * vec2(9.0, 60.0));                      // brushed one way, so that it reads as metal
			c *= 0.96 + 0.07 * step(0.55, g3) + 0.05 * (g2 - 0.5);
			float worn = step(0.86, g2 * 0.75 + g1 * 0.25) * step(0.25, dot(c, vec3(0.33)));
			c = mix(c, c * 1.35 + 0.05, worn * 0.5);
			col = painted_light(c, amb * 0.95, k * 1.10) + c * (flash * 0.6 * open + lamp_col * lamp * (0.35 + 0.65 * smoothstep(0.6, 0.0, distance(at, vec3(0.0, -0.30, -0.50)))));
			float edge = pow(1.0 - max(dot(n, v), 0.0), 3.0);
			col += mix(sky_mid, sky_top, 0.3) * rung(edge * (0.5 + 0.5 * dot(n, up)), 5.0) * 0.34 * open;
			col += sun_col * vec3(1.0, 0.82, 0.58) * rung(pow(max(dot(n, h), 0.0), mix(60.0, 18.0, g2)), 5.0) * 0.55 * step(0.05, k);
		}
		if (COLOR.a < 0.6) {                          // mirrors: a scrap of sky
			vec3 r = reflect(-v, n);
			col = mix(sky_hor, sky_top, clamp(dot(r, up) * 0.8 + 0.4, 0.0, 1.0)) * 0.85;
		}
	}
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
