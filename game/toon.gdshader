// Machines and buildings: painted metal in bands of light, with camouflage, panel lines, a shine where the sun strikes, the sky in the
// glass, windows that are lit, dark, broken or on fire, the shadows of whatever stands in the sun's way, and the world's own haze.
// A face's alpha says what it is: 1 painted, .75 plain, .5 glass, .45 a turning propeller, 0 glowing; .62, .65, .68 fronts with windows.
// Many of the same building are drawn in one go (town.gd): then INSTANCE_CUSTOM says how burnt, which one, how much on fire, blinking.
// The sun's camera (layer 20 only) gets how far away things are instead of colours: that is the shadow map.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://war.gdshaderinc"
#include "res://walk.gdshaderinc"

uniform float hurt = 0.0;          // white blink when hit
uniform float burn = 0.0;          // soot, 0 to 1
uniform float glow = 1.0;          // how bright the engines are
uniform float camo = 1.0;
uniform float shade = 1.0;         // 0 when a cloud or a mountain stands before the sun
uniform vec3 tint = vec3(1.0);
uniform vec3 cut_size = vec3(0.62, 1.25, 0.95);      // half as wide, this far ahead, this far behind
uniform vec4 cut = vec4(0.0);      // seen from inside: leave out what is this close to the pilot's eye (x, y, z, on)
uniform float heat = 0.30;         // how warm it looks to the thermal camera
uniform float round_k = 0.0;       // a round building: its windows run round it
uniform float ground_k = 0.0;      // streets and yards: they show burns
uniform float seed = 0.0;

varying flat vec4 inst;            // burnt, seed, on fire, blink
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
	inst = INSTANCE_CUSTOM;
	inst.x = max(inst.x, burn);
	inst.y += seed;
	inst.w = max(inst.w, hurt);
	VERTEX = walked(VERTEX);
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

// The front of a building: rgb = what a window looks like here, a = 1 where there is one. Fires and lamps come out in `shine`.
vec4 windows(float a, vec3 v, vec3 n, float px, out vec3 shine) {
	shine = vec3(0.0);
	if (abs(on.y) > 0.5 || at.y < 0.4) return vec4(0.0);
	int style = int(round((a - 0.62) / 0.03));
	vec2 q = vec2(round_k > 0.5 ? atan(at.x, at.z) * length(at.xz) : dot(at.xz, normalize(vec2(-on.z, on.x) + 0.0001)), at.y);
	vec2 cell = style == 0 ? vec2(3.3, 3.0) : (style == 1 ? vec2(5.4, 3.6) : vec2(2.6, 3.4));
	float lod = exp2(clamp(ceil(log2(max(px, 0.01) / 1.15)), 0.0, 3.0));      // far away: fewer, bigger ones, so that nothing flickers
	cell *= lod;
	vec2 id = floor(q / cell), f = fract(q / cell);
	bool pane = style == 0 ? abs(f.x - 0.5) < 0.25 && f.y > 0.28 && f.y < 0.80 : (style == 1 ? f.y > 0.30 && f.y < 0.82 && abs(f.x - 0.5) < 0.47 : f.y > 0.12 && abs(f.x - 0.5) < 0.46);
	if (!pane) return vec4(0.0);
	float r = h3(vec3(id * 1.37 + 5.0, inst.y * 91.0 + floor(on.x * 2.0 + on.z * 4.0 + 7.0) * 3.1));
	vec3 c = mix(vec3(0.17, 0.225, 0.285), vec3(0.085, 0.115, 0.155), night);
	vec3 rf = reflect(-v, n);
	float edge = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	c = mix(c, heaven(rf), (style == 2 ? 0.50 : 0.26) + 0.40 * edge);
	if (r < inst.x * 1.2) {                                  // blown in
		c = vec3(0.030, 0.028, 0.032);
		if (fract(r * 7.7) < inst.z * 1.1) shine = vec3(2.3, 0.85, 0.20) * (0.55 + 0.45 * sin(now_s * (5.0 + 9.0 * r) + r * 60.0));
	} else if (fract(r * 17.3) < (0.05 + 0.20 * night) * step(0.3, glow)) {
		shine = (fract(r * 31.0) < 0.75 ? vec3(1.25, 0.88, 0.42) : vec3(0.75, 0.95, 1.10)) * mix(0.55, 1.15, night);
	}
	return vec4(c, 1.0);
}


void fragment() {
	float a = COLOR.a;
	if (CAMERA_VISIBLE_LAYERS == 524288u) {                   // the sun's camera
		float it = dot(wp, sun_w.xyz) + sun_w.w;
		if (a > 0.42 && a < 0.48) discard;
		ALBEDO = vec3(floor(it * 0.5) / 2048.0, fract(it * 0.5), 0.0);
	} else {
	if (cut.w > 0.5) {
		vec3 q = at - cut.xyz;
		if (a < 0.6 && a > 0.2 && length(q) < 4.4) discard;
		if (abs(q.x) < cut_size.x && q.z > -cut_size.y && q.z < cut_size.z && q.y > -1.6) discard;
	}
	float dith = bayer(FRAGCOORD.xy);
	if (a > 0.42 && a < 0.48 && dith < 0.22) discard;         // a propeller's disc: one pixel in four
	vec3 c = COLOR.rgb * tint;
	vec3 n = normalize(wn);
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 v = (CAMERA_POSITION_WORLD - wp) / t;
	float sooty = inst.x;
	float warm = heat;
	if (inst.y > 0.0) {                                       // no two houses in a street are quite the same colour
		float own = fract(inst.y * 7.31), hue = fract(inst.y * 13.7) - 0.5;
		c *= (0.84 + 0.30 * own) * vec3(1.0 + 0.16 * hue, 1.0, 1.0 - 0.20 * hue);
	}
	vec3 col;
	if (a < 0.2) {
		col = c * (0.7 + 1.0 * glow);
		warm = max(warm, 0.35 + 0.65 * glow);
	} else {
		float px = max(length(dFdx(at)), length(dFdy(at)));      // metres of paint under one pixel
		vec3 shine = vec3(0.0);
		if (a > 0.6 && a < 0.7) {
			vec4 w = windows(a, v, n, px, shine);
			c *= 0.93 + 0.12 * blotch(vec3(at.x * 0.13, at.y * 0.05, at.z * 0.13) + inst.y * 40.0);      // weather
			if (px < 1.2 && abs(on.y) < 0.5 && fract(at.y / 3.0) < 0.07) c *= 0.86;
			c = mix(c, w.rgb, w.a);
			warm += (shine.r > 1.5 ? 0.5 : dot(shine, vec3(0.035))) + 0.03 * w.a;      // a fire is hot, a lamp behind glass is not
		}
		if (ground_k > 0.0) {                                    // burnt streets
			float b = painted(wp.xz).r;
			c = mix(c, vec3(0.055, 0.050, 0.050), smoothstep(0.12, 0.75, b + (blotch(wp * 0.22) - 0.5) * 0.45) * 0.86);
			if (n.y > 0.7) c *= 0.94 + 0.10 * blotch(wp * vec3(0.5, 0.0, 0.5));
		}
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
		if (sooty > 0.0 && a > 0.9) {
			c = mix(c, vec3(0.05, 0.045, 0.05), step(blotch(at * 0.9 + 9.0), sooty * 0.8) * 0.85);
		} else if (sooty > 0.0) {                                 // bare walls: soot in streaks, not spots
			float s = blotch(at * vec3(0.42, 0.10, 0.42) + 9.0) * 0.72 + blotch(at * vec3(1.3, 0.35, 1.3)) * 0.28;
			c = mix(c, vec3(0.05, 0.045, 0.05), smoothstep(sooty * 0.75 + 0.20, sooty * 0.75 - 0.12, s) * 0.82);
		}
		float nl = dot(n, sun_dir);
		float dark = nl > -0.05 ? cast_sun(wp + n * 0.9, dith) : 1.0;
		float k = smoothstep(-0.10, 0.95, nl) * dark;
		k = floor(k * 7.0 + 0.5 + dith * 0.7) / 7.0;
		float up = n.y * 0.5 + 0.5;
		vec3 below = vec3(0.30, 0.38, 0.40) * dot(amb_col, vec3(0.4));
		vec3 fl = fire_glow(wp, n);
		fl = floor(fl * 7.0 + 0.5 + dith * 0.8) / 7.0;
		col = c * (mix(below + amb_col * 0.42, amb_col * 1.12, floor(up * 6.0 + 0.5 + dith * 0.5) / 6.0) + sun_col * k * 1.02 * shade + flash * 0.7 + fl) + shine;
		warm += 0.05 * k + 0.05 * (up - 0.5) + 0.10 * inst.z;
		vec3 r = reflect(-v, n);
		float edge = pow(1.0 - max(dot(n, v), 0.0), 4.0);
		vec3 h = normalize(v + sun_dir);
		float nh = max(dot(n, h), 0.0);
		if (a < 0.6) {                                           // glass
			col = mix(col * 0.65, heaven(r), 0.32 + 0.55 * edge);
			col += sun_col * (pow(nh, 260.0) * 5.0 + pow(nh, 30.0) * 0.30) * shade * dark;
			if (night > 0.5) col += c * 0.35;
		} else if (ground_k < 0.5) {
			float gloss = a > 0.9 ? 0.55 : (a > 0.7 ? 0.85 : 0.40);
			col = mix(col, heaven(r) * (0.35 + 0.65 * dot(c, vec3(0.33))), (0.05 + 0.40 * edge) * gloss);
			vec3 most = max(vec3(0.96), shine);
			col = min(col, most) + sun_col * (step(0.5 + dith * 0.3, pow(nh, 90.0)) * 0.45 + pow(nh, 14.0) * 0.08) * gloss * shade * dark;
		}
	}
	col = mix(col, vec3(1.0), inst.w);
	float far = haze(CAMERA_POSITION_WORLD, wp, t);
	if (thermal > 0.5) {
		col = vec3(mix(clamp(warm + inst.w * 0.5, 0.0, 1.25), 0.20, far * 0.6));
	} else {
		col = mix(col, haze_col(-v, CAMERA_POSITION_WORLD.y), far);
	}
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
	}
}
