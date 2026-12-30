// Under water (kit_dipper.gd): the sea floor, the surface from below, the light that falls through it. A full-screen square like the land's (terrain.gdshader), drawn instead of that while the eye is under
// the sea (World.under). One sees a few hundred metres at most, so a short walk over the same height map is enough, and all of it costs less than the land from the air.
// TRENCH (World._deep_shader switches it on, near the Mariana Trench and in it): the floor has a crack eleven kilometres deep in it (trench.gdshaderinc), and down there there is no light but his own, the sonar's
// and what the living things make themselves.
// Whatever else swims there (hulls, torpedoes, himself) is ordinary geometry: World.under gives all of them the water's light and haze as well.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always, fog_disabled;

#include "res://air.gdshaderinc"

uniform sampler2D world_map : filter_linear_mipmap, repeat_enable;    // height; below zero it is the sea floor
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 above = vec3(0.6, 0.8, 1.0);      // the sky up there, as it comes through the surface
uniform vec3 glare = vec3(1.0);                // ... and its sun
uniform float lit = 1.0;                       // 1 = a clear day, near 0 = night
uniform vec3 land_is = vec3(0.0);              // desert, north, jungle: another floor in each
uniform float swell = 1.0;
uniform vec3 trench_at = vec3(0.0);            // the trench's middle, at sea level
global uniform vec4 fire_0;                    // lights down there (Fx.light, sea_light)
global uniform vec4 fire_1;
global uniform vec4 fire_2;
global uniform vec4 fire_3;
uniform float black = 0.0;                     // how dark it is: 1 = no light from up there at all

const float W = 32768.0;
#ifdef TRENCH
#include "res://trench.gdshaderinc"
const float FAR = 520.0;
const int WALK = 84;
#else
const float FAR = 340.0;
const int WALK = 46;
#endif
const int SHAFTS = 12;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// how rocky it is here: 0 sand .. 1 rock
float rocky(vec2 p) {
	return smoothstep(0.47, 0.60, textureLod(noise_map, p / 610.0, 0.0).r);
}

// The floor: the map's, with rocks on it and ripples in the sand. (No more than about three metres higher than the game itself knows of.)
float bed(vec2 p) {
	float h = textureLod(world_map, p / W, 0.0).r;
	float k = rocky(p);
	float a = textureLod(noise_map, p / 143.0, 0.0).g;
	float b = textureLod(noise_map, p / 47.0, 0.0).r;
	return h + k * (max(a - 0.42, 0.0) * 9.0 + (b - 0.5) * 3.0) + (1.0 - k) * (b - 0.5) * 0.7;
}

// So much free water there is round this place, at the most: over the ground, or in the trench.
float room(vec3 p) {
#ifdef TRENCH
	vec3 q = p - trench_at;
	float in_it = abs(q.x) < 900.0 && abs(q.z) < 2900.0 ? tr_gap(q) : -1.0;
	if (p.y < -110.0) return in_it;
	return max(p.y - bed(p.xz), in_it);
#else
	return p.y - bed(p.xz);
#endif
}

#ifdef TRENCH
// The rock from close by: cracks and lumps no deeper than a hand, so that the lamp has something to catch on. Only for its light.
float rough(vec2 q, float t) {
	return (textureLod(noise_map, q / 31.0, clamp(log2(t / 60.0), 0.0, 5.0)).r - 0.5) * 2.6 + (textureLod(noise_map, q / 9.0, clamp(log2(t / 20.0), 0.0, 5.0)).g - 0.5) * 0.8;
}

// What grows on the walls down there and shines by itself: patches of small lights, other colours further down. They answer when the sonar goes over them.
vec3 alive(vec2 q, float d, float t, float called) {
	float patchy = textureLod(noise_map, q / 420.0 + 0.3, 0.0).g * 0.6 + textureLod(noise_map, q / 133.0, 0.0).r * 0.4;
	float k = smoothstep(0.38, 0.54, patchy) * smoothstep(160.0, 700.0, d);
	float lod = clamp(floor(log2(max(t, 1.0) / 45.0)), 0.0, 3.0);
	float cell = 2.6 * exp2(lod);
	vec2 id = floor(q / cell), f = fract(q / cell) - 0.5;
	float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5);
	float g = fract(h * 91.3);
	k *= step(h, 0.30 + 0.35 * k);
	f -= (vec2(fract(h * 17.0), fract(h * 53.0)) - 0.5) * 0.5;
	float dot_k = 1.0 - smoothstep(0.10, 0.10 + 0.12 * g + 0.08, length(f));
	float beat = 0.55 + 0.45 * sin(now_s * (0.5 + g) + h * 60.0);
	vec3 up = vec3(0.16, 0.80, 0.95), mid = vec3(0.20, 0.95, 0.55), low = vec3(0.72, 0.30, 1.00), hot = vec3(1.00, 0.42, 0.22);
	vec3 c = mix(up, mid, smoothstep(1100.0, 2600.0, d));
	c = mix(c, low, smoothstep(3600.0, 5200.0, d));
	c = mix(c, g > 0.6 ? hot : vec3(0.95, 0.75, 0.40), smoothstep(8200.0, 10200.0, d));
	// ... and bigger ones between them, few, with a glow round each: one sees them from far away
	vec2 far_id = floor(q / 31.0), far_f = (fract(q / 31.0) - 0.5) * 31.0;
	float fh = fract(sin(dot(far_id, vec2(269.5, 183.3))) * 43758.5);
	vec3 big = vec3(0.0);
	if (fh < 0.30) {
		far_f -= (vec2(fract(fh * 37.0), fract(fh * 91.0)) - 0.5) * 17.0;
		float l = length(far_f);
		big = c * (1.4 * (1.0 - smoothstep(1.1, 1.7, l)) + 0.42 * exp(-l * 0.33)) * (0.65 + 0.35 * sin(now_s * 0.7 + fh * 90.0));
	}
	return c * dot_k * k * (1.25 * beat + 1.5 * called) + big * smoothstep(300.0, 900.0, d) * (1.0 + called);
}
#endif

// the web of light that the waves throw down
float web(vec2 p) {
	float a = texture(noise_map, p / 29.0 + vec2(now_s * 0.021, now_s * 0.013)).g;
	float b = texture(noise_map, p.yx / 25.0 - vec2(now_s * 0.017, -now_s * 0.022)).r;
	float c = texture(noise_map, p / 41.0 + vec2(-now_s * 0.012, now_s * 0.016)).b;
	return max(smoothstep(0.80, 0.97, 1.0 - abs(a - b) * 2.6), 0.7 * smoothstep(0.82, 0.97, 1.0 - abs(b - c) * 2.6));
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
	vec3 d = normalize(mat3(INV_VIEW_MATRIX) * (v.xyz / v.w));
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 sea = sky_hor;                            // the water's own colour at this depth
	vec3 fog = sea * (1.0 + 0.75 * rung(max(d.y, 0.0), 14.0) - 0.45 * rung(max(-d.y, 0.0), 10.0));
	float top = d.y > 0.001 ? -o.y / d.y : 1e9;      // the surface
	float end = min(top, FAR);
	float t = 0.4;
	bool floor_hit = false;
	float was = t;
	for (int i = 0; i < WALK; i++) {
		if (t > end) break;
		vec3 p = o + d * t;
		float g = room(p);
		if (g < 0.03 + t * 0.002) {
			floor_hit = true;
			break;
		}
		was = t;
#ifdef TRENCH
		t += max(g * (p.y < -90.0 ? 0.50 : 0.62), 0.30 + t * 0.010);
#else
		t += max(g * 0.62, 0.30 + t * 0.012);
#endif
	}
	vec3 col = fog;
	float solid = FAR;
	if (floor_hit) {
		float a = was, b = t;
		for (int i = 0; i < 5; i++) {
			float m = 0.5 * (a + b);
			vec3 p = o + d * m;
			if (room(p) < 0.0) b = m; else a = m;
		}
		t = b;
		solid = t;
		vec3 p = o + d * t;
		float e = max(0.7, t * 0.012);
#ifdef TRENCH
		if (p.y < -74.0) {
			// ---- the walls
			float deep = -p.y;
			vec2 k = vec2(1.0, -1.0);
			vec3 n = normalize(k.xyy * room(p + k.xyy * e) + k.yyx * room(p + k.yyx * e) + k.yxy * room(p + k.yxy * e) + k.xxx * room(p + k.xxx * e));
			vec2 q = abs(n.y) > 0.70 ? p.xz : (abs(n.x) > abs(n.z) ? p.zy : p.xy);
			float r0 = rough(q, t);
			vec3 along = abs(n.y) > 0.70 ? vec3(1, 0, 0) : (abs(n.x) > abs(n.z) ? vec3(0, 0, 1) : vec3(1, 0, 0));
			vec3 across = abs(n.y) > 0.70 ? vec3(0, 0, 1) : vec3(0, 1, 0);
			float s = max(0.5, t * 0.010);
			n = normalize(n - (along * (rough(q + vec2(s, 0.0), t) - r0) + across * (rough(q + vec2(0.0, s), t) - r0)) / s * 0.55);
			float strata = textureLod(noise_map, vec2(p.y / 37.0, 0.31 + p.z / 2100.0), 0.0).b;
			vec3 stone = mix(vec3(0.27, 0.29, 0.33), vec3(0.17, 0.19, 0.24), rung(strata, 4.0));
			stone = mix(stone, vec3(0.34, 0.27, 0.24), smoothstep(0.62, 0.70, strata) * 0.7);
			stone = mix(stone, vec3(0.13, 0.12, 0.15), smoothstep(5600.0, 9500.0, deep) * 0.6);
			vec3 mud = mix(vec3(0.52, 0.49, 0.42), vec3(0.40, 0.36, 0.33), smoothstep(2000.0, 9000.0, deep));
			vec3 c = mix(stone * (0.80 + 0.40 * rung(clamp(r0 * 0.35 + 0.5, 0.0, 1.0), 4.0)), mud, smoothstep(0.42, 0.62, n.y));
			float light = rung(max(n.y * 0.6 + 0.4, 0.0), 5.0) * exp(-(deep - 60.0) * 0.012);
			col = c * (amb_col * (0.75 + 0.35 * n.y) + sun_col * light);
			col += c * band3(sea_light(fire_0, p, n) + sea_light(fire_1, p, n) + sea_light(fire_2, p, n) + sea_light(fire_3, p, n), 9.0, 0.0) * 1.5;
			float called = ping_w.w > 0.0 ? ping_on(p) : 0.0;
			if (lamp_p.w > 0.0) col += c * vec3(1.0, 0.98, 0.86) * rung(lamp_on(p, n), 9.0) * 1.9;
			if (called > 0.0) {
				float rings = 1.0 - smoothstep(0.0, 0.10 + t * 0.0012, abs(fract(p.y / 14.0) - 0.5) * 2.0);
				col += vec3(0.10, 0.56, 0.50) * rung(called * (0.30 + 0.90 * max(dot(n, -d), 0.0)), 9.0) * 1.25 + vec3(0.25, 0.95, 0.80) * rings * called * 0.75;
			}
			col = mix(col, fog, haze(o, p, t));
			col += alive(q, deep, t, called) * exp(-t * 0.0022);
		} else {
#endif
		float h = bed(p.xz);
		vec3 n = normalize(vec3(h - bed(p.xz + vec2(e, 0.0)), e, h - bed(p.xz + vec2(0.0, e))));
		float deep = max(-p.y, 0.0);
		float k = rocky(p.xz);
		float grain = textureLod(noise_map, p.xz / 19.0, clamp(log2(t / 40.0), 0.0, 5.0)).b;
		float patchy = textureLod(noise_map, p.xz / 233.0, 0.0).g;
		vec3 sand = mix(vec3(0.80, 0.73, 0.52), vec3(0.62, 0.55, 0.40), rung(grain, 4.0));
		sand = mix(sand, vec3(0.78, 0.80, 0.82), land_is.y * 0.7);
		vec3 rock = mix(vec3(0.33, 0.35, 0.38), vec3(0.20, 0.23, 0.28), rung(grain, 3.0));
		vec3 weed = mix(vec3(0.16, 0.42, 0.22), vec3(0.09, 0.27, 0.19), rung(grain, 3.0));
		vec3 coral = grain > 0.56 ? vec3(0.86, 0.36, 0.42) : (grain > 0.48 ? vec3(0.92, 0.66, 0.26) : vec3(0.48, 0.30, 0.58));
		vec3 c = mix(sand, rock, smoothstep(0.48, 0.52, k));
		float grows = smoothstep(0.535, 0.545, patchy) * (1.0 - smoothstep(26.0, 48.0, deep)) * (1.0 - land_is.y);
		c = mix(c, k > 0.5 ? mix(weed, coral, step(0.5, max(land_is.x, land_is.z) + 0.55 * (1.0 - land_is.y) * step(0.60, patchy))) : weed, grows * step(0.40, n.y));
		vec3 l = normalize(vec3(sun_dir.x * 0.55, max(sun_dir.y, 0.15) + 0.55, sun_dir.z * 0.55));
		float falls = exp(-deep * 0.020);
		float light = rung(max(dot(n, l), 0.0), 5.0) * falls;
		light += rung(web(p.xz + l.xz / l.y * deep), 3.0) * falls * exp(-deep * 0.026) * exp(-t * 0.012) * 0.75 * max(n.y, 0.0);
		col = c * (amb_col * 1.1 + sun_col * light * 1.35);
		if (lamp_p.w > 0.0) col += c * vec3(1.0, 0.98, 0.86) * rung(lamp_on(p, n), 7.0) * 1.5;
		if (ping_w.w > 0.0) col += vec3(0.12, 0.60, 0.52) * rung(ping_on(p), 9.0);
		col = mix(col, fog, haze(o, p, t));
#ifdef TRENCH
		}
#endif
	} else if (top < FAR) {
		// ---- the surface from below: straight up a round window to the sky, everywhere else a mirror
		solid = top;
		vec3 p = o + d * top;
		vec2 q = p.xz;
		vec2 s = vec2(texture(noise_map, q / 74.0 + now_s * vec2(0.011, 0.004)).r, texture(noise_map, q / 74.0 + 0.37 - now_s * vec2(0.006, 0.010)).g) - 0.5;
		s += 0.6 * (vec2(texture(noise_map, q / 23.0 - now_s * vec2(0.021, 0.013)).g, texture(noise_map, q / 23.0 + 0.61 + now_s * vec2(0.012, 0.019)).r) - 0.5);
		float up = d.y + dot(s, d.xz) * (0.75 + 0.35 * swell) + (s.x + s.y) * 0.10 * swell;
		float window = smoothstep(0.60, 0.72, up);
		vec3 out_d = normalize(vec3(d.x + s.x * 0.5, max(up - 0.42, 0.05), d.z + s.y * 0.5));
		float sun = pow(max(dot(out_d, sun_dir), 0.0), 26.0) + 0.35 * pow(max(dot(out_d, sun_dir), 0.0), 4.0);
		vec3 sky = above * (0.80 + 0.35 * rung(up, 7.0)) + glare * rung(sun, 9.0) * 1.1;
		float glints = smoothstep(0.13, 0.22, s.x * s.y + 0.10 + s.x * 0.45);
		vec3 mirror = fog * (0.92 + 0.35 * rung(clamp(up, 0.0, 1.0), 9.0)) + above * glints * 0.22;
		col = mix(mirror, sky, rung(window, 7.0));
		col = mix(col, fog * 1.25, haze(o, p, top) * (0.9 - 0.55 * window));
	}
	// ---- shafts of light
	if (black < 0.98) {
	float far = min(solid, 150.0);
	vec2 lean = sun_dir.xz / max(sun_dir.y, 0.25) * 0.62;
	float beams = 0.0;
	for (int i = 0; i < SHAFTS; i++) {
		float s = far * (float(i) + 0.5) / float(SHAFTS);
		vec3 p = o + d * s;
		vec2 q = p.xz - lean * p.y;                // where this light came in
		float a = textureLod(noise_map, q / 97.0 + now_s * vec2(0.0065, 0.0040), 0.0).r;
		float b = textureLod(noise_map, q / 43.0 - now_s * vec2(0.0080, 0.0060), 0.0).g;
		beams += smoothstep(0.30, 0.44, a * b) * exp(p.y * 0.024) * exp(-s * 0.007) * smoothstep(2.0, 14.0, s);
	}
	col += (sea * 1.6 + glare * 0.16 * lit) * rung(beams / float(SHAFTS), 18.0) * 1.9 * lit * (1.0 - black);
	}
	if (lamp_p.w > 0.01) {                         // ... and of his own lamps
		float glow = 0.0;
		for (int i = 0; i < 6; i++) {
			vec3 q = o + d * min(solid, 120.0) * (float(i) + 0.5) / 6.0 - lamp_p.xyz;
			float l = length(q);
			float c = dot(q / max(l, 0.1), lamp_w.xyz);
			glow += smoothstep(0.80, 1.00, c) * smoothstep(0.80, 1.00, c) * exp(-l * lamp_w.w * 2.2) * smoothstep(3.0, 30.0, l);
		}
		col += (vec3(0.40, 0.60, 0.60) + sea) * rung(glow / 6.0, 40.0) * min(lamp_p.w, 1.2) * 0.55;
	}
	if (solid >= FAR) {
		DEPTH = 0.0;
	} else {
		vec4 cp = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + d * solid, 1.0);
		DEPTH = clamp(cp.z / cp.w, 0.0, 1.0);
	}
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
