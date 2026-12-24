// Machines: painted metal in bands of light, with camouflage, panel lines, a shine where the sun strikes, the sky in the glass,
// and the world's own haze.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform float hurt = 0.0;          // white blink when hit
uniform float burn = 0.0;          // soot, 0 to 1
uniform float glow = 1.0;          // how bright the engines are
uniform float camo = 1.0;
uniform float shade = 1.0;         // 0 when a cloud or a mountain stands before the sun
uniform vec3 tint = vec3(1.0);
uniform vec3 cut_size = vec3(0.62, 1.25, 0.95);      // half as wide, this far ahead, this far behind
uniform vec4 cut = vec4(0.0);      // seen from inside: leave out what is this close to the pilot's eye (x, y, z, on)

varying vec3 at;
varying vec3 wn;
varying vec3 wp;
varying vec3 on;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float blotch(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float bayer(vec2 f) {
	ivec2 p = ivec2(f) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[p.y * 4 + p.x]) + 0.5) / 16.0 - 0.5;
}

void vertex() {
	at = VERTEX;
	on = NORMAL;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 heaven(vec3 r) {              // what a shiny thing sees up there
	vec3 c = mix(sky_hor, sky_mid, smoothstep(0.0, 0.35, r.y));
	c = mix(c, sky_top, smoothstep(0.3, 0.95, r.y));
	return mix(c, amb_col * vec3(0.35, 0.50, 0.62), smoothstep(0.02, -0.12, r.y));
}

void fragment() {
	float a = COLOR.a;
	if (cut.w > 0.5) {
		vec3 q = at - cut.xyz;
		if (a < 0.6 && a > 0.2 && length(q) < 4.4) discard;
		if (abs(q.x) < cut_size.x && q.z > -cut_size.y && q.z < cut_size.z && q.y > -1.6) discard;
	}
	float dith = bayer(FRAGCOORD.xy);
	vec3 c = COLOR.rgb * tint;
	vec3 n = normalize(wn);
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 v = (CAMERA_POSITION_WORLD - wp) / t;
	vec3 col;
	if (a < 0.2) {
		col = c * (0.7 + 1.0 * glow);
	} else {
		float px = max(length(dFdx(at)), length(dFdy(at)));      // metres of paint under one pixel
		if (a > 0.9 && camo > 0.0) {
			float b = blotch(at * camo * 0.62 + 3.0) * 0.7 + blotch(at * camo * 1.5) * 0.3;
			c = mix(c, b > 0.56 ? c * 1.35 + 0.03 : (b < 0.36 ? c * 0.70 : c), 0.85);
		}
		if (a > 0.7 && px < 0.13) {                              // panel lines, and streaks behind them
			vec3 an = abs(on);
			vec2 s = an.y > max(an.x, an.z) ? at.xz : (an.x > an.z ? at.yz : at.xy);
			vec2 g = abs(fract(s / vec2(1.15, 1.45) + vec2(0.13, 0.31)) - 0.5) * vec2(1.15, 1.45);
			float wide = max(0.018, px * 0.55);
			if (min(0.575 - g.x, 0.725 - g.y) < wide && an.z < 0.75) c *= mix(0.72, 1.0, smoothstep(0.05, 0.13, px));
			c *= 0.94 + 0.12 * blotch(vec3(s.x * 3.0, s.y * 0.6, 4.0));
		}
		if (burn > 0.0 && a > 0.9) {
			c = mix(c, vec3(0.05, 0.045, 0.05), step(blotch(at * 0.9 + 9.0), burn * 0.8) * 0.85);
		} else if (burn > 0.0) {                                 // bare walls: soot in streaks, not spots
			float s = blotch(at * vec3(0.42, 0.10, 0.42) + 9.0) * 0.72 + blotch(at * vec3(1.3, 0.35, 1.3)) * 0.28;
			c = mix(c, vec3(0.05, 0.045, 0.05), smoothstep(burn * 0.75 + 0.20, burn * 0.75 - 0.12, s) * 0.82);
		}
		float nl = dot(n, sun_dir);
		float k = smoothstep(-0.10, 0.95, nl);
		k = floor(k * 7.0 + 0.5 + dith * 0.7) / 7.0;
		float up = n.y * 0.5 + 0.5;
		vec3 below = vec3(0.30, 0.38, 0.40) * dot(amb_col, vec3(0.4));
		col = c * (mix(below + amb_col * 0.42, amb_col * 1.12, floor(up * 6.0 + 0.5 + dith * 0.5) / 6.0) + sun_col * k * 1.02 * shade + flash * 0.7);
		vec3 r = reflect(-v, n);
		float edge = pow(1.0 - max(dot(n, v), 0.0), 4.0);
		vec3 h = normalize(v + sun_dir);
		float nh = max(dot(n, h), 0.0);
		if (a < 0.6) {                                           // glass
			col = mix(col * 0.65, heaven(r), 0.32 + 0.55 * edge);
			col += sun_col * (pow(nh, 260.0) * 5.0 + pow(nh, 30.0) * 0.30) * shade;
			if (night > 0.5) col += c * 0.35;
		} else {
			float shine = a > 0.9 ? 0.55 : 0.85;
			col = mix(col, heaven(r) * (0.35 + 0.65 * dot(c, vec3(0.33))), (0.05 + 0.40 * edge) * shine);
			col = min(col, 0.96) + sun_col * (step(0.5 + dith * 0.3, pow(nh, 90.0)) * 0.45 + pow(nh, 14.0) * 0.08) * shine * shade;
		}
	}
	col = mix(col, vec3(1.0), hurt);
	col = mix(col, haze_col(-v, CAMERA_POSITION_WORLD.y), haze(CAMERA_POSITION_WORLD, wp, t));
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
