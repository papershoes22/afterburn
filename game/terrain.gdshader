// The whole world in one full-screen square. For every pixel a ray walks over the height map to the land or the sea, a second one
// through the clouds in front of that, and the sky fills the rest. Everything else in the scene (jets, ships, smoke) is ordinary
// geometry and sorts by depth.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://war.gdshaderinc"

uniform sampler2D world_map : filter_linear_mipmap, repeat_enable;    // height
uniform sampler2D cover_map : filter_linear_mipmap, repeat_enable;    // forest, rock, coast (see cover), ground of a kind of its own
uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;    // tall, far
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D cone_map : filter_linear, repeat_enable;            // how steeply land can rise from here
uniform sampler2D shade_map : filter_linear, repeat_enable;           // up to what height the mountains hide the sun
uniform float cloud_y = 430.0;
uniform float cloud_tall = 1.0;
uniform vec2 cloud_off = vec2(0.0);
uniform float px_ang = 0.004;            // how wide one pixel is, in radians
uniform float swell = 1.0;               // how rough the sea is
uniform vec2 home = vec2(0.0);           // Haven: around it the land is as the map says
uniform vec4 lake_at = vec4(0.0);        // the water behind the dam: its middle, how far it reaches, how many metres of it have run out

const float W = 32768.0;                 // the world repeats after so many metres (world.gd has the same)
const float CLOUDS_W = 16384.0;
const vec2 CORNER = vec2(1656.0, -3904.0);     // the islands' quarter begins here
const float VEIL_Y = 9500.0;             // the thin ice clouds

// ---- what costs time. All of it stands here, so that it can be turned up or down in one place. (A big graphics card gets other numbers:
// look.gd, LAND. It writes them over these before the shader is built.)
const int STEPS = 170;                   // the longest walk of one ray over the land
const float WALL_T = 350.0;              // nearer than this the walls of houses are met exactly, not by feeling the way
const float CARE = 1.0;                  // 1 = the game. Smaller = the slow, exact walk that tools/land_check.py compares with
const float NEAT = 1.0;                  // smaller = shorter steps close to the ground: smoother trees, dearer
const float HURRY = 90.0;                // after so many steps a ray begins to run, so that it gets there at all
const int PUFFS = 88;                    // ... and through the clouds
const float PUFF_HURRY = 48.0;
const float SKIP = 0.0;                  // just outside a cloud: so much of the way to its skin at once
const float PUFF_S = 1.3;                // ... and inside: steps of so many pixels
const int BUMPS = 3;                     // how many sizes of bumps its skin has
const float SEE_T = 24000.0;             // how far the land is drawn; beyond it there is only the round sea
const float TREE_T = 1500.0;             // every tree by itself up to here
const float HOUSE_T = 1700.0;            // ... and every house
const float SHADE_T = 1100.0;            // trees and houses shade their surroundings up to here
const int SHADE_STEPS = 4;
const int MIRROR_STEPS = 9;              // mountains in the water
const float MIRROR_T = 5200.0;
const float MIRROR_GROW = 1.62;
const float TREE_GAP = 8.0;              // metres from tree to tree where the forest is thick
const float FINE_W = 6.0;                // cracks, floes and ripples are drawn while a pixel is narrower than this (metres)
const float TRY_LIGHT = 0.0;               // 1 = the trial looks of dev/look_next.gd: light and air ...
const float TRY_GROUND = 0.0;               // ... ground and water
const int SHAFTS = 6;                    // (trial) so often the air along a ray is asked whether the sun reaches it

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float hash(vec2 c) {
	uvec2 q = uvec2(ivec2(c) & ivec2(4095));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) & 65535u) / 65535.0;
}

float bayer(vec2 f) {
	ivec2 p = ivec2(f) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[p.y * 4 + p.x]) + 0.5) / 16.0 - 0.5;
}

float steps(float x, float n, float dith) {
	if (TRY_LIGHT + TRY_GROUND > 0.5) return rung(clamp(x, 0.0, 1.0), n);
	if (lavish > 0.5) return clamp(x, 0.0, 1.0);
	return (floor(clamp(x, 0.0, 1.0) * n + 0.5 + dith * 0.8)) / n;
}

// ---- far from home every copy of the map is a little different: some islands lie deeper, some skies are clearer (world.gd has the same)
float far_k(vec2 p) {
	return smoothstep(36000.0, 56000.0, distance(p, home));
}

float sunk(vec2 p) {
	float k = far_k(p);
	if (k <= 0.0) return 0.0;
	return k * clamp(110.0 + 190.0 * sin(p.x / 9100.0 + 1.3) * sin(p.y / 7700.0 + 0.4) + 130.0 * sin(p.x / 23000.0 - p.y / 17000.0 + 2.0), 0.0, 420.0);
}

// ---- which land this is: x = the desert, y = the frozen north, z = the jungle, nothing at all = the islands (world.gd has the same)
vec3 climate(vec2 p) {
	vec2 q = mod(p - CORNER, W) - W * 0.5 + 260.0 * sin(p.yx * TAU / W * vec2(7.0, 6.0) + vec2(1.0, 2.0)) + 120.0 * sin(p.yx * TAU / W * vec2(23.0, 19.0));
	vec2 k = smoothstep(vec2(900.0), vec2(2300.0), min(q, W * 0.5 - q));
	return vec3(k.x * (1.0 - k.y), (1.0 - k.x) * k.y, k.x * k.y);
}

float thin(vec2 p) {
	vec3 c = climate(p);
	float most = 1.0 - 0.55 * c.x - 0.15 * c.y + 0.15 * c.z;
	float k = far_k(p);
	if (k <= 0.0) return most;
	return most * mix(1.0, clamp(0.75 + 1.1 * sin(p.x / 14000.0 + 2.0) * sin(p.y / 19000.0 + 1.0) + 0.6 * sin((p.x + p.y) / 31000.0), 0.0, 1.15), k);
}

// ---- things that stand on the land
// Round ones on the islands, firs in the north, a tall canopy in the jungle, palms in the desert.
float tree(vec2 p, float dens, vec3 cl) {
	vec2 b = floor(p / TREE_GAP - 0.5);
	float top = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 c = b + vec2(float(i & 1), float(i >> 1));
		float r1 = hash(c), r2 = hash(c + 911.0);
		if (r1 * 0.75 + 0.2 > dens) continue;
		vec2 m = (c + 0.25 + 0.5 * vec2(r2, fract(r1 * 7.7))) * TREE_GAP;
		float r = 3.6 + 1.9 * fract(r2 * 9.1);
		float q = r * r - dot(p - m, p - m);
		if (q <= 0.0) continue;
		float h = sqrt(q) * 1.15 + 1.5;
		if (cl.y > 0.5) h = (r - distance(p, m)) * 2.3 + 1.0;
		else if (cl.z > 0.5) h = h * 1.25 + 4.5 + (r2 > 0.86 ? 4.5 : 0.0);
		else if (cl.x > 0.5) h = q > r * r * 0.40 ? h * 0.6 + 4.6 : 0.0;
		top = max(top, h);
	}
	return top;
}

// how high the treetops can be there
float crown(vec3 cl) {
	return cl.y > 0.5 ? 13.7 : (cl.z > 0.5 ? 18.8 : (cl.x > 0.5 ? 9.3 : 7.5));
}

// how the villages build: the walls, and what the roof adds (world.gd: roof_form)
vec2 roof_form(vec3 cl) {
	return cl.x > 0.5 ? vec2(5.0, 0.0) : (cl.y > 0.5 ? vec2(4.0, 5.0) : (cl.z > 0.5 ? vec2(3.0, 4.6) : vec2(4.4, 3.4)));
}

// villages: x = roof height here (0 = no house), y = which house, z = across the ridge -1..1
vec3 house(vec2 p, vec3 cl) {
	vec2 c = floor(p / 30.0);
	float r = hash(c + 1200.0);
	if (r < 0.52) return vec3(0.0);
	vec2 q = p - (c + 0.5 + 0.2 * (vec2(fract(r * 31.0), fract(r * 77.0)) - 0.5)) * 30.0;
	if (fract(r * 13.0) > 0.5) q = q.yx;
	vec2 half_s = vec2(5.0 + 2.0 * fract(r * 19.0), 7.0 + 4.0 * fract(r * 53.0));
	if (abs(q.x) > half_s.x || abs(q.y) > half_s.y) return vec3(0.0);
	float z = q.x / half_s.x;
	if (texelFetch(gone_map, ivec2(c) & ivec2(1023), 0).r > 0.5) {      // bombed: stumps of walls round a heap (z = 9 says so)
		vec2 e = half_s - abs(q);
		float n = hash(floor(p / 1.6) + 77.0);
		return vec3(min(e.x, e.y) < 1.1 ? 0.7 + 3.0 * n * n : 0.5 + 0.9 * n, r, 9.0);
	}
	vec2 form = roof_form(cl);
	return vec3(form.x + form.y * (1.0 - abs(z)), r, z);
}

// where a house stands in its square of 30 m
vec2 middle(vec2 c, float r) { return (c + 0.5 + 0.2 * (vec2(fract(r * 31.0), fract(r * 77.0)) - 0.5)) * 30.0; }

// Beside a house, below its roof: how far a ray can go before it meets the wall, or the next square of 30 m. 0 = it is in the house already.
float free_way(vec2 p, vec2 to, out vec2 at) {
	vec2 c = floor(p / 30.0);
	to += vec2(1e-5);
	vec2 edge = ((c + step(vec2(0.0), to)) * 30.0 - p) / to;
	float next = min(edge.x, edge.y) + 0.05;
	float r = hash(c + 1200.0);
	if (r < 0.52) return next;
	at = middle(c, r);
	vec2 q = p - at;
	if (fract(r * 13.0) > 0.5) { q = q.yx; to = to.yx; }
	vec2 half_s = vec2(5.0 + 2.0 * fract(r * 19.0), 7.0 + 4.0 * fract(r * 53.0));
	vec2 mid = -q / to;
	vec2 wide = half_s / abs(to);
	float a = max(mid.x - wide.x, mid.y - wide.y);
	float b = min(mid.x + wide.x, mid.y + wide.y);
	if (a > b || b < 0.0) return next;
	return a > 0.0 ? a + 0.02 : 0.0;
}

// Does a house with its middle here stand? The same sums as World.village: a house at the edge of its village is drawn whole or not at all.
bool stands(vec2 at) {
	vec4 c = texelFetch(cover_map, ivec2(floor(mod(at, W) / 8.0)), 0);
	float h = textureLod(world_map, at / W, 0.0).r;
	return h > 7.0 && h < 62.0 && c.r < 0.2529 && c.g < 0.3 && texelFetch(noise_map, ivec2(floor(mod(at, 2048.0) / 8.0)), 0).g > 0.60;
}

// How much of the sun reaches a place among trees and houses: a few steps towards it, over what stands there.
float among(vec3 p, float base, float dens, bool in_woods, float dith, vec3 cl) {
	float k = 1.0;
	vec2 way = sun_dir.xz / max(sun_dir.y, 0.24);
	for (int i = 0; i < SHADE_STEPS; i++) {
		float up = (float(i) + 0.6 + dith * 0.5) * 1.9;
		vec2 q = p.xz + way * up;
		float h = in_woods ? tree(q, dens, cl) : house(q, cl).x;
		if (h > p.y - base + up + 0.4) k = min(k, 0.30);
	}
	return k;
}

// what grows and lies here: forest, rock, metres to the coast (the sea counts below zero), ground of a kind of its own
vec4 cover(vec2 p, float lod) {
	vec4 c = textureLod(cover_map, p / W, lod);
	c.b = 32.0 - c.b * 512.0;
	return c;
}

// cells like dried mud or broken ice: x = metres to the nearest crack, y = which cell (0 .. 1)
vec2 cells(vec2 p, float size) {
	vec2 b = floor(p / size), f = p / size - b;
	float d1 = 9.0, d2 = 9.0, id = 0.0;
	for (int i = 0; i < 9; i++) {
		vec2 c = vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		float h = hash(b + c + 77.0);
		vec2 r = c + 0.5 + 0.40 * (vec2(h, hash(b + c + 311.0)) * 2.0 - 1.0) - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = h; } else d2 = min(d2, d);
	}
	return vec2((sqrt(d2) - sqrt(d1)) * 0.5 * size, id);
}

// (the bases are a little rocky on the map, .32: no houses and no fields there)
bool village(vec4 m, vec2 p) {
	return m.r > 7.0 && m.r < 62.0 && m.g < 0.25 && m.b < 0.3 && textureLod(noise_map, p / 2048.0, 0.0).g > 0.60;
}

// ---- space: from far up the map must not repeat itself. Above GLOBE_LO a second, much wider world shows through: continents, coasts,
// weather. Only the islands round Haven stay what they are. (Only looked at up there: low down none of this costs anything.)
const float GLOBE_LO = 9000.0;           // from here ...
const float GLOBE_HI = 26000.0;          // ... to here the far ground turns into it
const float OURS_IN = 24000.0;           // so far round Haven the map itself is shown, once ...
const float OURS_OUT = 46000.0;          // ... and from here on only the wide world (a bigger map needs more)
const float SPACE_LO = 24000.0;          // the sky shrinks to a thin blue line between these two
const float SPACE_HI = 70000.0;

// How high the wide world is here (m, roughly). Five sizes of noise, each turned another way, so that no pattern comes back in sight.
float wide_land(vec2 p, float w) {
	vec2 a = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80);
	vec2 b = vec2(p.x * 0.28 + p.y * 0.96, p.y * 0.28 - p.x * 0.96);
	vec2 far = p / 2.30e6;
	float v = textureLod(noise_map, far + 0.31, 0.0).r * 0.34 + textureLod(noise_map, a / 9.10e5 + 0.17, 0.0).g * 0.24;
	v += textureLod(noise_map, b / 3.70e5, clamp(log2(w / 700.0), 0.0, 6.0)).r * 0.19 + textureLod(noise_map, a.yx / 1.33e5, clamp(log2(w / 260.0), 0.0, 6.0)).g * 0.13;
	v += textureLod(noise_map, b.yx / 4.10e4, clamp(log2(w / 80.0), 0.0, 6.0)).r * 0.10;
	float near = distance(p, home);
	v -= 0.13 * (1.0 - smoothstep(40000.0, 190000.0, near));              // an ocean round Haven, as its maps say
	return (v - 0.505) * 9000.0;
}

// The weather, seen from outside: bands and curls. 0 = clear, 1 = thick.
float wide_cloud(vec2 p, float w) {
	vec2 q = p + 60000.0 * (textureLod(noise_map, p / 7.7e5, 0.0).rg - 0.5) + 14000.0 * (textureLod(noise_map, p.yx / 1.9e5, 0.0).gr - 0.5);
	vec2 a = vec2(q.x * 0.94 - q.y * 0.34, q.x * 0.34 + q.y * 0.94);
	float v = textureLod(noise_map, a * vec2(0.55, 1.6) / 6.10e5, 0.0).r * 0.44 + textureLod(noise_map, a.yx / 1.70e5, clamp(log2(w / 330.0), 0.0, 6.0)).g * 0.28;
	v += textureLod(noise_map, q / 4.90e4, clamp(log2(w / 95.0), 0.0, 6.0)).r * 0.18 + textureLod(noise_map, a / 1.30e4, clamp(log2(w / 26.0), 0.0, 6.0)).b * 0.10;
	return smoothstep(0.52, 0.72, v);
}

// What the ground far below looks like. w = how wide one pixel is there. m = the island map's own values there.
vec3 globe(vec2 p, float w, float high, vec3 d, float dith) {
	vec4 m = textureLod(world_map, p / W, clamp(log2(w / 8.0), 0.0, 8.0));
	float mine = m.r - sunk(p) - (m.a < 0.0 ? 2.0 : 0.0);
	float wide = wide_land(p, w);
	float k = smoothstep(15000.0, 30000.0, high) * smoothstep(OURS_IN, OURS_OUT, distance(p, home));
	float h = mix(clamp(mine * 4.6, -900.0, 4000.0), wide, k);
	vec4 n = textureLod(noise_map, p / 2.6e4, clamp(log2(w / 50.0), 0.0, 6.0));
	vec4 n5 = textureLod(noise_map, p.yx / 6.3e5 + 0.4, 0.0);
	vec3 c;
	if (h < 0.0) {
		c = mix(vec3(0.035, 0.150, 0.40), vec3(0.020, 0.085, 0.27), smoothstep(200.0, 1100.0, -h + 300.0 * (n5.r - 0.5)));
		c = mix(c, vec3(0.10, 0.44, 0.62), smoothstep(-170.0, -10.0, h));
		vec3 r = reflect(d, vec3(0.0, 1.0, 0.0));     // the sun lies on the water as one broad shine
		c += sun_col * pow(max(dot(r, sun_dir), 0.0), 26.0) * 0.55 * (1.0 - night * 0.6);
	} else {
		float dry = smoothstep(0.44, 0.60, n5.g + (n.r - 0.5) * 0.18);
		c = mix(vec3(0.17, 0.36, 0.13), vec3(0.72, 0.58, 0.34), dry);
		c = mix(c, c * vec3(0.62, 0.74, 0.62), smoothstep(0.50, 0.66, n.g) * (1.0 - dry));
		c = mix(c, vec3(0.47, 0.40, 0.35), smoothstep(700.0, 1500.0, h + 700.0 * (n.b - 0.5)));
		c = mix(c, vec3(0.94, 0.96, 1.0), smoothstep(1500.0, 1900.0, h + 900.0 * (n.r - 0.5)));
		c = mix(vec3(0.86, 0.78, 0.56), c, smoothstep(0.0, 34.0, h));
	}
	vec2 to = normalize(sun_dir.xz) * max(w * 2.0, 2600.0);
	float rise = h > 0.0 ? clamp((h - mix(h, wide_land(p + to, w), k)) / 900.0, -0.35, 0.35) : 0.0;
	float shade = wide_cloud(p + to * 1.6, w);
	float cl = wide_cloud(p, w) * smoothstep(14000.0, GLOBE_HI, high);
	float lit_k = (0.80 + rise) * (1.0 - 0.38 * shade * smoothstep(14000.0, GLOBE_HI, high));
	c = c * (amb_col + sun_col * steps(lit_k, 12.0, dith));
	float thick = cl - wide_cloud(p + to, w) * 0.55;
	vec3 white = mix(vec3(0.70, 0.76, 0.86), vec3(1.0), clamp(0.55 + thick, 0.0, 1.0)) * (amb_col * 0.95 + sun_col * 0.72);
	return mix(c, white, steps(cl * 0.96, 16.0, dith));
}

// Out there the air is only a thin line of blue over the edge of the world, and above it is nothing.
vec3 limb(vec3 c, vec3 o, vec3 d) {
	float k = smoothstep(SPACE_LO, SPACE_HI, o.y);
	if (k <= 0.0) return c;
	float a = max(d.y / max(length(d.xz), 0.02) + sqrt(4.0 * BEND * o.y), 0.0);
	float warm = pow(max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z))), 0.0), 5.0) * (1.0 - smoothstep(0.15, 0.55, sun_dir.y));
	vec3 low = mix(vec3(0.74, 0.88, 1.0), sky_hor, 0.35 + 0.65 * warm);
	vec3 v = low * exp(-a * 85.0) * 1.05 + vec3(0.16, 0.42, 0.95) * exp(-a * 34.0) * 0.80 + vec3(0.04, 0.10, 0.30) * exp(-a * 11.0) * 0.45 + vec3(0.004, 0.006, 0.016);
	v *= 1.0 - 0.75 * night;
	return mix(c, v, k);
}

// ---- the sky, from the beach to the edge of space
vec3 sky(vec3 o, vec3 d, float dith) {
	float up = height_k(o.y);
	float dip = sqrt(4.0 * BEND * max(o.y, 0.0));
	float e = clamp((d.y + dip) * (1.0 + 2.2 * up), 0.0, 1.0);
	float g = pow(e, 0.62);
	if (TRY_LIGHT > 0.5) g = lavish > 0.5 ? g + dith / 255.0 : (floor(g * 90.0) + 0.5) / 90.0;
	else g = lavish > 0.5 ? g + dith / 255.0 : (floor(g * 44.0 + dith * 0.9) + 0.5) / 44.0;
	vec3 deep = vec3(0.008, 0.014, 0.045);
	vec3 top = mix(sky_top, deep, up);
	vec3 mid = mix(sky_mid, mix(sky_top * 0.75, deep, up * 0.5), min(up * 1.5, 1.0));
	vec3 hor = mix(sky_hor, mix(sky_hor, sky_mid, 0.55), up);
	vec3 c = mix(hor, mid, smoothstep(0.0, 0.42, g));
	c = mix(c, top, smoothstep(0.34, 0.92, g));
	if (d.y > 0.035 && o.y < VEIL_Y) {                // thin ice clouds, far above
		vec2 q = (o.xz + d.xz / d.y * (VEIL_Y - o.y)) * 4.9e-6 + now_s * 0.0004;
		float s = texture(noise_map, q * vec2(0.35, 1.5)).r * 0.62 + texture(noise_map, q * vec2(1.3, 4.1)).g * 0.26 + texture(noise_map, q * vec2(4.0, 14.0)).b * 0.12;
		s = steps(smoothstep(0.52, 0.92, s), 7.0, dith);
		c = mix(c, mix(sky_hor, vec3(1.0), 0.5) * mix(vec3(1.0), sun_col, 0.5), s * 0.5 * smoothstep(0.035, 0.22, d.y) * (1.0 - night * 0.7) * smoothstep(0.0, 900.0, VEIL_Y - o.y));
	}
	float sd = dot(d, sun_dir);
	float low = 1.0 - smoothstep(0.1, 0.5, sun_dir.y);
	float glow = steps(pow(max(sd, 0.0), 7.0), 14.0, dith);
	c += sun_col * glow * mix(0.20, 0.32, low) * (1.0 - night * 0.75) * (1.0 - up * 0.8);
	c += sun_col * pow(max(sd, 0.0), 90.0) * 0.35 * (1.0 - night * 0.85);
	if (TRY_LIGHT > 0.5) c += sun_col * vec3(1.0, 0.80, 0.55) * rung(exp((sd - 1.0) * 24.0), 10.0) * 0.34 * (1.0 - night * 0.8) * (1.0 - up);
	c = limb(c, o, d);
	float stars = max(night, smoothstep(0.35, 0.95, up));
	if (stars > 0.02 && d.y > -dip) {
		vec3 a = abs(d);
		vec2 q = a.y > max(a.x, a.z) ? d.xz / a.y : (a.x > a.z ? d.yz / a.x + 7.0 : d.xy / a.z + 13.0);
		vec2 cell = floor(q * 130.0);
		float h = hash(cell + 2048.0);
		vec2 f = fract(q * 130.0) - 0.5;
		if (h > 0.982 && dot(f, f) < 0.10) c += vec3(0.85, 0.9, 1.0) * stars * smoothstep(0.0, 0.12, d.y + dip) * (0.2 + 0.8 * fract(h * 777.0)) * (0.78 + 0.22 * sin(now_s * 3.0 + h * 900.0));
		c += vec3(0.10, 0.11, 0.18) * stars * smoothstep(0.5, 0.95, texture(noise_map, vec2(dot(d, vec3(0.6, 0.3, 0.74)) * 0.9, dot(d, vec3(-0.7, 0.2, 0.68)) * 0.22)).r) * smoothstep(0.1, 0.4, d.y);
	}
	if (night > 0.5) {
		if (sd > 0.9985) c = vec3(0.93, 0.95, 0.88) * 1.15 - 0.16 * step(0.5, texture(noise_map, d.xz * 9.0).r);
	} else {
		if (sd > 0.9976) c = mix(c, vec3(1.0, 0.98, 0.86), 0.55);
		if (sd > 0.9990) c = vec3(1.0, 0.985, 0.92) * 1.9;
	}
	return c + flash * vec3(0.55, 0.6, 0.75) * (1.0 - up);
}

// (trial) Five colours from the shade to the light, each its own hue. x: 0..1
vec3 five(float x, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e) {
	float i = floor(clamp(x, 0.0, 0.999) * 5.0);
	vec3 low = i < 0.5 ? a : (i < 1.5 ? b : (i < 2.5 ? c : (i < 3.5 ? d : e)));
	if (lavish < 0.5) return low;
	float f = fract(clamp(x, 0.0, 0.999) * 5.0);                      // HEAVY: one more colour between each two
	vec3 up = i < 0.5 ? b : (i < 1.5 ? c : (i < 2.5 ? d : e));
	return f > 0.5 ? mix(low, up, 0.5) : low;
}

vec3 lit(vec3 a, float k, float ao) {
	if (TRY_LIGHT > 0.5) return painted_light(a, amb_col * ao, k) + a * flash * vec3(0.5, 0.55, 0.7);
	return a * (amb_col * ao + sun_col * k + flash * vec3(0.5, 0.55, 0.7));
}

float cloud_top_k(vec2 p, float lod, float how_thin) {
	return textureLod(cloud_map, (p + cloud_off) / CLOUDS_W, lod).r * 127.5 * cloud_tall * how_thin;
}

// (trial) The same clouds two and a half times as wide and nearly twice as tall: fewer of them, with a shape.
const float BIG = 2.5;
const float TALL = 1.9;

float big_top(vec2 p, float lod, float how_thin) {
	return textureLod(cloud_map, (p + cloud_off) / CLOUDS_W / BIG, lod).r * 127.5 * cloud_tall * how_thin * TALL;
}

float cloud_top(vec2 p, float lod) {
	if (TRY_LIGHT > 0.5) return big_top(p, max(lod - 1.3, 0.0), thin(p)) * 0.55;
	return cloud_top_k(p, lod, thin(p));
}

float n_mist(vec2 p) {
	return textureLod(noise_map, p / 3100.0 + now_s * 0.0004, 1.0).r;
}

// How much sun gets through the clouds down to p.
float under_cloud(vec3 p, float w) {
	if (p.y > cloud_y) return 1.0;
	vec2 sh = p.xz + sun_dir.xz * (cloud_y - p.y) / max(sun_dir.y, 0.22);
	return 1.0 - 0.62 * smoothstep(1.5, 11.0, cloud_top(sh, clamp(log2(w / 4.0), 0.0, 5.0)));
}

// How much of the sun clears the mountains at p.
float clear_sun(vec3 p, float sink) {
	float s = texture(shade_map, p.xz / W).r * 510.0;
	return smoothstep(-7.0, 9.0, p.y + sink - s + 2.0);
}

vec3 cloud_light(float k, float up, vec3 d) {
	vec3 a = mix(vec3(0.50, 0.58, 0.72), vec3(1.0), k);
	vec3 c = a * (amb_col * (0.74 + 0.30 * up) + sun_col * (0.10 + 0.52 * k) + flash);
	float back = pow(max(dot(d, sun_dir), 0.0), 5.0);
	return c + sun_col * back * (0.10 + 0.30 * k) * (1.0 - night * 0.5);
}

// (trial) Towers with a flat belly: gold where the sun is, violet underneath, a burning edge against it. In clean steps.
vec4 towers(vec3 o, vec3 d, float hl, float t_end, float dith, out float at) {
	at = t_end;
	float hi = cloud_y + 84.0 * cloud_tall * TALL, lo = cloud_y - 14.0 * cloud_tall;
	float t0 = 0.5, t1 = t_end;
	if (o.y > hi) {
		if (d.y > -0.0002) return vec4(0.0);
		t0 = (o.y - hi) / -d.y;
	} else if (o.y < lo) {
		if (d.y < 0.0002) return vec4(0.0);
		t0 = (lo - o.y) / d.y;
	}
	t1 = min(t1, fog_len * 2.6 * exp(min(o.y, cloud_y) / HAZE_H));
	if (d.y > 0.0002) t1 = min(t1, (hi - o.y) / d.y);
	else if (d.y < -0.0002) t1 = min(t1, (o.y - lo) / -d.y);
	if (t0 >= t1 || o.y > 14000.0) return vec4(0.0);
	float t = t0 + (dith + 0.5) * min(6.0, 0.4 + t0 * 0.012);
	float left = 1.0, lum = 0.0, rim = 0.0, ups = 0.0;
	float some = thin(o.xz + d.xz * t), next = t + 300.0 + t * 0.04;
	for (int i = 0; i < PUFFS; i++) {
		if (t > t1 || left < 0.06) break;
		vec3 p = o + d * t;
		if (t > next) {
			some = thin(p.xz);
			next = t + 300.0 + t * 0.04;
		}
		float w = t * px_ang;
		float lod = clamp(log2(w / 4.0) - 1.6, 0.0, 5.0);
		vec2 c = textureLod(cloud_map, (p.xz + cloud_off) / CLOUDS_W / BIG, lod).rg;
		float tall = c.r * 127.5 * cloud_tall * some * TALL;
		float least = min(9.0, 0.8 + t * 0.026) + max(float(i) - PUFF_HURRY, 0.0) * 0.8;
		float s;
		if (tall < 2.0) {
			s = c.g * 510.0 * BIG / hl + least;
		} else {
			float top = cloud_y + tall, bot = cloud_y - 0.07 * tall;
			float off = max(p.y - top, (bot - p.y) * 2.4);
			if (off > 32.0) {
				s = max(least, (off - 27.0) * 0.6);
			} else {
				vec2 q = p.xz + cloud_off;
				float n = textureLod(noise_map, q / 640.0 + p.y * vec2(0.0019, -0.0013), max(lod - 1.5, 0.0)).r * 0.50
					+ textureLod(noise_map, q.yx / 233.0 + p.y * vec2(-0.0041, 0.0046), max(lod - 0.5, 0.0)).g * 0.30
					+ (BUMPS > 2 ? textureLod(noise_map, q / 91.0 + p.y * vec2(0.0105, 0.0069), lod).r : 0.5) * 0.20;
				float into = (n - 0.45) * 92.0 * smoothstep(0.0, 34.0, tall) - off;
				float bare = into;
				into = min(into, 15.0) * smoothstep(20.0, 130.0, t) + min(into, 15.0) * 0.06;
				s = max(max(5.0, w * 1.5), -bare * 0.7);
				if (into > 0.0) {
					vec3 p1 = p + sun_dir * 26.0, p2 = p + sun_dir * 80.0;
					float t2 = big_top(p1.xz, lod, some), t3 = big_top(p2.xz, lod + 0.5, some);
					float deep = clamp((min(cloud_y + t2 - p1.y, p1.y - bot) + (n - 0.45) * 80.0) / 52.0, 0.0, 1.0) * 0.62
						+ clamp((min(cloud_y + t3 - p2.y, p2.y - bot)) / 70.0, 0.0, 1.0) * 0.50;
					float up = clamp((p.y - bot) / max(top - bot, 1.0), 0.0, 1.0);
					float k = clamp(exp(-deep * 1.75) * (0.42 + 0.58 * up) + 0.36 * (n - 0.5), 0.0, 1.0);
					float a = left * (1.0 - exp(-min(into / 15.0, 1.0) * s * 0.10));
					lum += k * a;
					ups += up * a;
					rim += a * (1.0 - min(deep, 1.0)) * left;
					if (left > 0.5 && left - a <= 0.5) at = t;
					left -= a;
					s = max(5.0, w * 1.2);
				}
			}
		}
		t += s;
	}
	float a = 1.0 - left;
	if (a < 0.02) return vec4(0.0);
	float k = rung(lum / a, 7.0), up = ups / a;
	float day = 1.0 - night * 0.55;
	vec3 deep_c = amb_col * mix(vec3(0.62, 0.62, 0.92), vec3(0.74, 0.80, 1.06), up) + sun_col * 0.05;
	vec3 half_c = amb_col * vec3(0.92, 0.92, 1.04) + sun_col * vec3(0.44, 0.32, 0.26);
	vec3 top_c = amb_col * 0.72 + sun_col * vec3(0.92, 0.84, 0.70) + 0.02;
	vec3 c = k < 0.42 ? mix(deep_c, half_c, k / 0.42) : mix(half_c, top_c, (k - 0.42) / 0.58);
	float to_sun = max(dot(d, sun_dir), 0.0);
	c += sun_col * vec3(1.25, 0.92, 0.60) * rung(pow(to_sun, 9.0) * clamp(rim / a, 0.0, 1.0) * (1.1 - 0.5 * a), 6.0) * 0.95 * day;
	c = mix(c, amb_col * 0.60 + sun_col * vec3(1.12, 0.92, 0.62), step(a, 0.72) * smoothstep(0.22, 0.42, up) * (0.35 + 0.45 * k) * day);      // a thin gold line along its lit edge
	c += flash;
	a = smoothstep(0.10, 0.60, a);
	return vec4(c * a, a);
}

// (trial) How much of the air along this ray the sun reaches between the clouds: the beams that stand over the land.
float beams(vec3 o, vec3 d, float t, float dith) {
	float sum = 0.0;
	float far = min(t, fog_len * 1.6);
	for (int i = 0; i < SHAFTS; i++) {
		float k = (float(i) + 0.5 + dith) / float(SHAFTS);
		vec3 p = o + d * far * k * (0.35 + 0.65 * k);
		if (p.y < cloud_y) {
			vec2 sh = p.xz + sun_dir.xz * (cloud_y - p.y) / max(sun_dir.y, 0.22);
			sum += 1.0 - smoothstep(2.0, 26.0, textureLod(cloud_map, (sh + cloud_off) / CLOUDS_W / BIG, 2.0).r * 127.5 * cloud_tall * TALL);
		} else sum += 1.0;
	}
	return sum / float(SHAFTS);
}

// The clouds along a ray up to t_end. rgb = their light, a = how much they cover; at = where they turn solid.
vec4 clouds(vec3 o, vec3 d, float hl, float t_end, float dith, out float at) {
	at = t_end;
	float hi = cloud_y + 82.0 * cloud_tall, lo = cloud_y - 30.0 * cloud_tall;
	float t0 = 0.5, t1 = t_end;
	if (o.y > hi) {
		if (d.y > -0.0002) return vec4(0.0);
		t0 = (o.y - hi) / -d.y;
	} else if (o.y < lo) {
		if (d.y < 0.0002) return vec4(0.0);
		t0 = (lo - o.y) / d.y;
	}
	t1 = min(t1, fog_len * 2.3 * exp(min(o.y, cloud_y) / HAZE_H));      // further out the haze has swallowed them
	if (d.y > 0.0002) t1 = min(t1, (hi - o.y) / d.y);
	else if (d.y < -0.0002) t1 = min(t1, (o.y - lo) / -d.y);
	if (t0 >= t1) return vec4(0.0);
	float flat_k = smoothstep(11.0, 19.0, t0 * px_ang);
	float gone = smoothstep(14000.0, GLOBE_HI, o.y);     // higher up globe() draws the weather
	if (gone >= 1.0) return vec4(0.0);
	vec4 sum = vec4(0.0);
	if (flat_k < 1.0) {
		float t = t0 + (dith + 0.5) * min(5.0, 0.3 + t0 * 0.01);
		float left = 1.0;
		vec3 c_sum = vec3(0.0);
		float some = thin(o.xz + d.xz * t), next = t + 200.0 + t * 0.03;      // (it changes over kilometres, and it is a long sum: not at every step)
		for (int i = 0; i < PUFFS; i++) {
			if (t > t1 || left < 0.05) break;
			vec3 p = o + d * t;
			if (t > next) {
				some = thin(p.xz);
				next = t + 200.0 + t * 0.03;
			}
			float w = t * px_ang;
			float lod = clamp(log2(w / 4.0) - 0.5, 0.0, 5.0);
			vec2 c = textureLod(cloud_map, (p.xz + cloud_off) / CLOUDS_W, lod).rg;
			float tall = c.r * 127.5 * cloud_tall * some;
			float least = min(5.0, 0.6 + t * 0.022) + max(float(i) - PUFF_HURRY, 0.0) * 0.5;
			float s;
			if (tall < 0.8) {
				s = c.g * 510.0 / hl + least;
			} else {
				float top = cloud_y + tall, bot = cloud_y - 0.30 * tall;
				float off = max(p.y - top, bot - p.y);
				if (off > 13.0) {
					s = max(least, (off - 11.0) * 0.55);
				} else {
					vec2 q = (p.xz + cloud_off);
					float n = textureLod(noise_map, q / 300.0 + p.y * vec2(0.0036, -0.0021), max(lod - 1.0, 0.0)).r * 0.46
						+ (BUMPS > 1 ? textureLod(noise_map, q.yx / 118.0 + p.y * vec2(-0.0062, 0.0071), max(lod - 0.5, 0.0)).g : 0.5) * 0.32
						+ (BUMPS > 2 ? textureLod(noise_map, q / 61.0 + p.y * vec2(0.0150, 0.0090), max(lod, 0.0)).r : 0.5) * 0.22;
					float into = (n - 0.44) * 30.0 * smoothstep(0.0, 14.0, tall) - off;
					float bare = into;
					into = min(into, 7.0) * smoothstep(20.0, 110.0, t) + min(into, 7.0) * 0.10;      // never quite hides our own jet
					s = max(max(3.2, w * PUFF_S), -bare * SKIP);
					if (into > 0.0) {
						vec3 ps = p + sun_dir * 20.0;
						float t2 = cloud_top_k(ps.xz, lod, some);
						float deep = clamp((min(cloud_y + t2 - ps.y, ps.y - cloud_y + 0.30 * t2) + (n - 0.44) * 26.0) / 26.0, 0.0, 1.0);
						float up = clamp((p.y - bot) / max(top - bot, 1.0), 0.0, 1.0);
						float k = (1.0 - 0.80 * deep) * (0.40 + 0.60 * up) + 0.10 * (n - 0.5);
						float a = left * (1.0 - exp(-min(into / 7.0, 1.0) * s * 0.105));
						c_sum += cloud_light(steps(k, 9.0, dith), up, d) * a;
						if (left > 0.5 && left - a <= 0.5) at = t;
						left -= a;
						s = max(3.0, w);
					}
				}
			}
			t += s;
		}
		sum = vec4(c_sum, 1.0 - left);
		if (left < 0.05) sum /= 1.0 - left;
	}
	if (flat_k > 0.0) {                               // from high above: a flat, broken deck
		vec3 p = o + d * (o.y > hi ? (o.y - cloud_y - 18.0) / -d.y : (cloud_y - o.y) / d.y);
		float tt = distance(o, p);
		if (tt < t_end) {
			float w = tt * px_ang;
			float lod = clamp(log2(w / 4.0) + 0.3, 0.0, 6.0);
			float n = texture(noise_map, (p.xz + cloud_off) / 900.0).g;
			float h = cloud_top(p.xz, lod) * (0.65 + 0.8 * n);
			float a = 1.0 - exp(-h * 0.20);
			float h2 = cloud_top(p.xz + normalize(sun_dir.xz) * max(w * 1.5, 50.0), lod);
			float k = clamp(0.80 + (h - h2) * 0.05, 0.25, 1.0);
			vec4 f = vec4(cloud_light(steps(k, 9.0, dith), 0.9, d) * a, a) * (1.0 - gone);
			sum = mix(sum, f, flat_k);
			if (flat_k > 0.5) at = f.a > 0.5 ? tt : t_end;
		}
	}
	return sum;
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
	vec3 d = normalize(mat3(INV_VIEW_MATRIX) * (v.xyz / v.w));
	vec3 o = CAMERA_POSITION_WORLD;
	float dith = bayer(FRAGCOORD.xy);
	float hl = max(length(d.xz), 0.0001);
	float bend = BEND * hl * hl;
	const float ROOF = 614.0;
	float t_max = SEE_T;
	int hit = 0;                                 // 1 land or sea, 3 the far sea
	float t = 0.6;
	if (o.y > ROOF) {                            // down to where the land can begin
		float q = d.y * d.y - 4.0 * bend * (o.y - ROOF);
		t = d.y < 0.0 && q > 0.0 ? 2.0 * (o.y - ROOF) / (-d.y + sqrt(q)) : 1e9;
	}
	float last = t;
	bool woods = false;
	bool town = false;
	vec3 cl = vec3(0.0);
	float tree_t = TREE_T * (0.72 + 0.28 * hash(FRAGCOORD.xy + 40.0));
	for (int i = 0; i < STEPS; i++) {
		if (t > t_max) break;
		// a long walk speeds up: a ray that ran out of steps would show sky through whatever stood behind
		float late = CARE < 1.0 ? 0.0 : max(float(i) - HURRY, 0.0);
		float rush = 1.0 + late * (0.03 + late * 0.002);
		vec3 p = o + d * t;
		p.y += bend * t * t;
		float dy = d.y + 2.0 * bend * t;
		if (dy > 0.0 && p.y > ROOF) { t = t_max + 1.0; break; }
		float w = t * px_ang;
		float lod = clamp(log2(w / 8.0), 0.0, 6.0);
		float raw = textureLod(world_map, p.xz / W, lod).r;
		float h = max(raw - sunk(p.xz), 0.0);
		float gap = p.y - h;
		woods = false;
		town = false;
		float most_s = 1e9;
		if (t < HOUSE_T && h > 5.0) {              // what stands on the land only counts near by, and low down
			if (gap > 60.0) {
				gap -= 20.0;
			} else {
				vec4 c = cover(p.xz, lod);
				woods = c.r > 0.42 && t < tree_t;
				if (woods) {
					cl = climate(p.xz);
					float most = crown(cl);
					if (gap < most + 1.5) gap -= tree(p.xz, c.r, cl); else gap -= most;
				} else {
					town = village(vec4(raw, c.rgb), p.xz);
				}
				if (!woods && (town || t < WALL_T)) {   // (a step over the grass beside a village may not end behind its first house)
					cl = climate(p.xz);
					if (gap > 9.7) {
						gap -= 9.2;
						most_s = 2.5 + gap;
					} else {
						vec2 at;
						most_s = t < WALL_T ? free_way(p.xz, d.xz, at) : 2.5 + gap;
						if (most_s == 0.0) town = stands(at);
						if (town && (t > WALL_T || most_s == 0.0)) {
							vec3 hs = house(p.xz, cl);
							if (t < WALL_T || hs.x < gap || stands(middle(floor(p.xz / 30.0), hs.y))) gap -= hs.x;
						}
						if (most_s == 0.0) most_s = town ? 0.4 + gap * 0.4 : 3.0;
					}
				}
			}
		}
		if (gap < 0.0) { hit = 1; break; }
		float cn = texelFetch(cone_map, ivec2(floor(mod(p.xz, W) / 16.0)), 0).r;
		if (CARE < 1.0) cn = 1.0;
		float s = gap / max(cn * cn * 6.0 * hl - dy, 0.004);
		s = min(s, most_s);
		last = t;
		t += max(s, (0.35 + t * (woods || town ? 0.0022 : 0.0040)) * CARE * NEAT * rush);
	}
	if (hit == 0 && (d.y < 0.0 || o.y < 30.0)) {      // out of range: the round sea
		float q = d.y * d.y - 4.0 * bend * o.y;
		if (d.y < 0.0 && q > 0.0) {
			float ts = 2.0 * o.y / (-d.y + sqrt(q));
			if (ts > last) { t = ts; hit = 3; }
		}
	}
	vec3 col;
	vec3 p = o;
	float solid_t = 1e9;
	if (hit == 0) {
		col = sky(o, d, dith);
	} else {
		if (hit == 1) {                               // close in on the surface
			float a = last, b = t;
			for (int i = 0; i < 6; i++) {
				float q = (a + b) * 0.5;
				vec3 pp = o + d * q;
				float h = max(textureLod(world_map, pp.xz / W, 0.0).r - sunk(pp.xz), 0.0);
				float dens = woods ? textureLod(cover_map, pp.xz / W, 0.0).r : 0.0;
				if (woods && dens > 0.42) h += tree(pp.xz, dens, cl);
				else if (town) h += house(pp.xz, cl).x;
				if (pp.y + bend * q * q < h) b = q; else a = q;
			}
			t = b;
		}
		float w = t * px_ang;
		solid_t = t;
		p = o + d * t;
		float py = hit == 1 ? p.y + bend * t * t : 0.0;
		vec3 pw = vec3(p.x, py, p.z);
		float lod = clamp(log2(w / 8.0), 0.0, 6.0);
		vec4 cov = cover(p.xz, lod);
		vec4 m = vec4(textureLod(world_map, p.xz / W, lod).r, cov.rgb);
		cl = climate(p.xz);
		float sink = sunk(p.xz);
		m.r -= sink;
		vec4 n1 = texture(noise_map, p.xz / 512.0);
		vec4 n2 = texture(noise_map, p.xz / 128.0);
		vec4 n3 = texture(noise_map, p.xz / 2048.0);
		float sun = under_cloud(pw, w) * clear_sun(pw, sink) * cast_sun(pw + vec3(0.0, 0.3, 0.0), dith);
		float warm = 0.10;
		vec3 fires = vec3(0.0);
		// which land's ground is drawn here: the borders are frayed, not blurred
		float fray = (n1.r - 0.5) * 0.65 + dith * 0.2;
		int kind = cl.x + fray > 0.5 ? 1 : (cl.y + fray > 0.5 ? 2 : (cl.z + fray > 0.5 ? 3 : 0));
		bool odd = cov.a > 0.5 && m.r > 0.05;
		bool pool = odd && kind == 3 && distance(p.xz, lake_at.xy) < lake_at.z;            // the water behind the dam
		bool mud = pool && n1.g * 0.6 + n3.r * 0.4 > 1.0 - lake_at.w / 34.0;                  // ... has run out
		if (pool && !mud) m.a = -400.0;
		if (m.r <= 0.05 || (pool && !mud)) {
			// ---- the sea
			float off = (sink > 0.5 ? min(-m.r * 3.0, 900.0) : -m.a) + (n1.r - 0.5) * 46.0;
			vec3 deep = mix(vec3(0.050, 0.215, 0.52), vec3(0.030, 0.150, 0.43), smoothstep(0.40, 0.62, n3.r));
			col = deep;
			float shoal = 1.0 - smoothstep(20.0, 420.0, off + dith * 60.0);
			col = mix(col, vec3(0.09, 0.40, 0.72), smoothstep(0.0, 0.55, shoal));
			col = mix(col, vec3(0.20, 0.62, 0.80), smoothstep(0.55, 0.86, shoal));
			col = mix(col, vec3(0.50, 0.83, 0.86), smoothstep(0.88, 1.0, shoal) * step(off, 44.0));
			// each land's own water: green over desert sand, black and cold in the north, brown and green out of the jungle's rivers
			vec3 bright = mix(vec3(0.030, 0.200, 0.420), vec3(0.23, 0.70, 0.66), smoothstep(0.0, 0.9, shoal));
			vec3 cold = mix(vec3(0.022, 0.095, 0.205), vec3(0.090, 0.270, 0.360), smoothstep(0.35, 1.0, shoal));
			vec3 murk = mix(vec3(0.030, 0.165, 0.330), vec3(0.130, 0.345, 0.260), smoothstep(0.0, 0.8, shoal));
			if (pool) murk = mix(vec3(0.030, 0.150, 0.170), vec3(0.060, 0.230, 0.200), n3.r);
			if (TRY_GROUND > 0.5) {                          // shelves of clear water, one behind the other
				float sh = clamp(1.0 - (off + (n2.r - 0.5) * 34.0 + (n3.b - 0.5) * 60.0) / 470.0, 0.0, 1.0);
				col = five(sh * sh * 0.92 + 0.04, mix(vec3(0.018, 0.120, 0.360), vec3(0.030, 0.170, 0.430), step(0.5, n3.r)), vec3(0.025, 0.225, 0.520), vec3(0.040, 0.365, 0.625), vec3(0.110, 0.560, 0.700), vec3(0.360, 0.780, 0.760));
			}
			col = mix(mix(mix(col, bright, cl.x), cold, cl.y), murk, cl.z);
			// waves: two swells that cross
			float calm = 1.0 / (1.0 + w * w * 0.02);
			vec4 a1 = texture(noise_map, p.xz / 210.0 + vec2(now_s * 0.011, now_s * 0.017));
			vec4 a2 = texture(noise_map, p.xz.yx / 71.0 + vec2(-now_s * 0.031, now_s * 0.019));
			if (TRY_GROUND > 0.5) {                          // pushed about by a much bigger noise, and turned: far off nothing repeats
				vec2 pq = p.xz + (vec2(n3.r, n3.b) - 0.5) * 420.0;
				a1 = texture(noise_map, vec2(pq.x * 0.88 - pq.y * 0.47, pq.x * 0.47 + pq.y * 0.88) / 263.0 + vec2(now_s * 0.009, now_s * 0.014));
				a2 = mix(a2, texture(noise_map, vec2(pq.x * 0.34 + pq.y * 0.94, pq.y * 0.34 - pq.x * 0.94) / 157.0 + vec2(-now_s * 0.015, now_s * 0.010)), smoothstep(1.5, 5.0, w));
			}
			vec2 sl = (vec2(a1.r - 0.5, a1.b - 0.5) * 0.30 + vec2(a2.g - 0.5, a2.r - 0.5) * 0.24) * (0.55 + 0.45 * swell) * calm;
			vec4 a3 = vec4(0.5), a4 = vec4(0.5);
			if (TRY_GROUND > 0.5) {                          // smaller waves ride on the big ones
				float near = 1.0 / (1.0 + w * w * 2.2);
				a3 = texture(noise_map, p.xz / 29.0 + vec2(now_s * 0.045, -now_s * 0.032));
				a4 = texture(noise_map, p.zx / 11.0 + vec2(-now_s * 0.09, now_s * 0.07));
				sl *= (1.0 / (1.0 + w * w * 0.05)) * (0.55 + 0.9 * texture(noise_map, p.xz / 1370.0 + 0.2).g);      // (far off it lies calm, in broad patches: no pattern that repeats)
				sl = sl * 1.05 + (vec2(a3.r - 0.5, a3.b - 0.5) * 0.30 + vec2(a4.g - 0.5, a4.r - 0.5) * 0.12) * near;
			}
			vec3 n = normalize(vec3(sl.x, 1.0, sl.y));
			float tone = dot(n, normalize(sun_dir + vec3(0.0, 0.6, 0.0)));
			if (TRY_GROUND > 0.5) tone = 0.86 + rung(tone - 0.52, 8.0) * 1.05 - 0.35;
			col *= 0.90 + 0.65 * (tone - 0.86) * calm;
			col = lit(col, 0.72 * sun, 1.0);
			// the sky, and the mountains, in the water
			vec3 rf = reflect(d, normalize(vec3(n.x * 0.55, 1.0, n.z * 0.55)));
			rf.y = abs(rf.y) + 0.004;
			float fr = 0.03 + 0.80 * pow(1.0 - clamp(dot(-d, n), 0.0, 1.0), 4.0);
			fr *= mix(1.0, 0.45, smoothstep(3000.0, 9000.0, o.y));
			vec3 up_there = mix(mix(sky_hor, sky_mid, smoothstep(0.0, 0.30, rf.y)), sky_top, smoothstep(0.25, 0.9, rf.y));
			if (TRY_GROUND > 0.5) {                          // more sky the flatter one looks, and the clouds are in it
				fr = 0.025 + 0.92 * pow(1.0 - clamp(dot(-d, normalize(vec3(n.x, 1.5, n.z))), 0.0, 1.0), 4.6);
				fr *= mix(1.0, 0.45, smoothstep(3000.0, 9000.0, o.y));
				vec2 cq = p.xz + rf.xz / max(rf.y, 0.07) * (cloud_y - py);
				float puffy = TRY_LIGHT > 0.5 ? textureLod(cloud_map, (cq + cloud_off) / CLOUDS_W / BIG, 1.5).r * 127.5 * cloud_tall * TALL : textureLod(cloud_map, (cq + cloud_off) / CLOUDS_W, 2.5).r * 127.5 * cloud_tall * 1.4;
				up_there = mix(up_there, mix(amb_col * 0.8, amb_col * 0.65 + sun_col * 0.80, step(22.0, puffy)), step(9.0, puffy) * 0.80);
			}
			if (fr > 0.12 && t < MIRROR_T && CARE >= 1.0) {
				float rt = 24.0 + t * 0.01;
				for (int i = 0; i < MIRROR_STEPS; i++) {
					vec2 q = p.xz + rf.xz * rt;
					float rh = textureLod(world_map, q / W, 2.0).r - sink - py;
					if (rh > rf.y * rt) {
						vec3 bank = rh > 185.0 ? vec3(0.40, 0.36, 0.35) : vec3(0.16, 0.34, 0.13);
						up_there = lit(kind == 1 ? vec3(0.66, 0.44, 0.27) : (kind == 2 ? vec3(0.62, 0.67, 0.74) : bank), 0.45, 1.0);
						up_there = mix(up_there, sky_hor, haze(o, p, t + rt));
						break;
					}
					rt *= MIRROR_GROW;
				}
			}
			col = mix(col, up_there * 0.92, steps(fr, 14.0, dith));
			// whitecaps, all lying with the wind
			if (TRY_GROUND > 0.5) {                          // foam where a wave breaks: thin torn lines along its crest, not blots
				float ridge = 1.0 - abs(a2.g * 2.0 - 1.0) - (a3.r - 0.5) * 0.22;
				float where = a1.r * 0.5 + n1.b * 0.3 + n3.g * 0.2;
				float on = step(0.925 - 0.03 * swell, ridge) * step(0.600 - 0.045 * swell, where) * (1.0 - smoothstep(1.2, 2.6, w));
				col = mix(col, lit(vec3(0.90, 0.97, 1.0), sun, 1.0), on * 0.80);
			} else
			if (w < 1.1) {
				float crest = a1.r * 0.55 + a2.g * 0.45 + (n2.b - 0.5) * 0.22;
				col = mix(col, lit(vec3(0.92, 0.97, 1.0), sun, 1.0), 0.75 * smoothstep(0.80 - 0.07 * swell, 0.86 - 0.07 * swell, crest) * (1.0 - smoothstep(0.7, 1.1, w)));
			}
			if (w > 0.7 && w < 9.0 && TRY_GROUND < 0.5) {
				vec2 cell = vec2(7.0, 15.0);
				vec2 ci = floor(p.xz / cell);
				float r = hash(ci + floor(now_s * 0.55 + hash(ci + 77.0) * 5.0) * 31.0);
				vec2 f = fract(p.xz / cell);
				float at = fract(r * 57.0) * 0.6;
				if (r > 1.0 - 0.055 * swell * (0.4 + 1.2 * a1.g) && f.y > at && f.y < at + 0.34 && abs(f.x - 0.5) < 0.10 + w * 0.05)
					col = mix(col, lit(vec3(0.92, 0.97, 1.0), sun, 1.0), 0.85 * (1.0 - smoothstep(4.0, 9.0, w)));
			}
			// surf: rings that roll in and break
			if (hit != 3 && sink < 0.5 && m.a > -70.0) {
				float wave = -m.a + (n2.g - 0.5) * 9.0;
				float roll = fract(wave / 26.0 + now_s * 0.11 + n1.g);
				bool foam = wave < 5.5 + 2.0 * sin(now_s * 0.9 + n1.r * 20.0);
				foam = foam || (wave < 46.0 && roll > 0.86 && n2.b > 0.40 + wave * 0.007);
				if (TRY_GROUND > 0.5) {                      // three lines that roll in one behind the other, with lace between them
					float lace = 1.0 - abs(a3.g * 2.0 - 1.0);
					float line = fract(wave / 21.0 + now_s * 0.10 + (n1.g - 0.5) * 0.9);
					foam = wave < 3.5 + 2.5 * sin(now_s * 0.9 + n1.r * 20.0) || (wave < 50.0 && line > 0.90 - 0.05 * (1.0 - wave / 50.0) && a3.b > 0.28 + wave * 0.006);
					if (!foam && wave < 26.0 && lace > 0.955 && w < 1.6) col = mix(col, lit(vec3(0.80, 0.95, 0.96), sun, 1.0), 0.62);
					if (!foam && wave < 50.0 && line > 0.78 && w < 2.0) col = mix(col, col * vec3(0.80, 0.93, 0.98), 0.8);      // the shade under it
				}
				if (foam) col = lit(vec3(0.94, 0.98, 1.0), 0.8 * sun, 1.0);
			}
			// ---- ice on the northern sea: a solid edge along the shore, floes further out
			if (cl.y > 0.03 && !pool) {
				float pack = texture(noise_map, p.xz / 4096.0 + now_s * 0.00004).r;
				float much = cl.y * clamp(0.10 + 0.75 * (1.0 - smoothstep(20.0, 330.0, off)) + (pack - 0.52) * 2.3, 0.0, 1.0);
				vec3 floe = mix(vec3(0.70, 0.81, 0.90), vec3(0.92, 0.95, 0.98), n2.g);
				vec3 above = lit(floe, 0.9 * sun, 1.0);
				if (w < FINE_W) {
					vec2 slow = p.xz + vec2(now_s * 0.35, sin(now_s * 0.05) * 6.0);
					vec2 big = cells(slow, 54.0), small = cells(slow, 15.0);
					bool on = big.y < much && big.x > 1.2 + 3.0 * n2.r;
					bool bit = !on && small.y < much * 0.55 && small.x > 0.7;
					if (on || bit) {
						float rim = on ? smoothstep(1.2, 5.5, big.x) : smoothstep(0.7, 2.4, small.x);
						vec3 at_rim = lit(vec3(0.36, 0.66, 0.78), 0.7 * sun, 1.0);
						col = mix(col, mix(at_rim, above, steps(rim, 3.0, dith)), 1.0 - smoothstep(FINE_W * 0.6, FINE_W, w));
						m.a = -900.0;                                                       // no surf on it
						fr = 0.0;
					}
				}
				if (w > FINE_W * 0.6) col = mix(col, above, steps(much * 0.85, 6.0, dith) * smoothstep(FINE_W * 0.6, FINE_W, w));
			}
			fires = fire_glow(pw, vec3(0.0, 0.7, 0.0)) * (0.25 + 0.5 * fr);
			col += band3(fires, 6.0, dith * 0.8) * 0.6;
			warm = 0.06 + 0.10 * (a1.r - 0.5) * calm;
			// the sun on the water
			vec3 rs = reflect(d, normalize(vec3((a1.b - 0.5) * 0.16 + (a2.b - 0.5) * 0.10, 1.0, (a1.g - 0.5) * 0.16 + (a2.a - 0.5) * 0.10)));
			float gl = pow(max(dot(rs, sun_dir), 0.0), 130.0);
			float broad = pow(max(dot(reflect(d, vec3(0.0, 1.0, 0.0)), sun_dir), 0.0), 18.0);
			float tw = hash(floor(p.xz / max(4.0, w * 1.3)) + floor(now_s * 6.0) * 13.0);
			if (TRY_GROUND > 0.5) {                          // a road of light to the sun, broken into short bright strokes by the waves
				vec3 rm = reflect(d, normalize(vec3(sl.x * 1.35, 1.0, sl.y * 1.35)));
				float s1 = max(dot(rm, sun_dir), 0.0), s0 = max(dot(reflect(d, vec3(0.0, 1.0, 0.0)), sun_dir), 0.0);
				float away = smoothstep(1.2, 12.0, w);
				float strokes = step(0.62 - 0.40 * pow(s0, 26.0), texture(noise_map, vec2(p.x, p.z) / max(38.0, w * 34.0) + now_s * vec2(0.013, 0.021)).g);
				float k = mix(step(0.55, pow(s1, 210.0)), strokes * step(0.10, pow(s0, 30.0)), away);
				col += sun_col * vec3(1.05, 0.90, 0.66) * sun * (1.0 - 0.45 * night) * (k * 0.95 + rung(pow(s0, 11.0), 8.0) * 0.26);
			} else
			col += sun_col * sun * (1.0 - 0.45 * night) * (broad * 0.16 + (gl > 0.08 + tw * 0.85 ? 1.15 : 0.0));
		} else {
			// ---- the land
			float e = max(8.0, w);
			vec2 g = vec2(textureLod(world_map, (p.xz + vec2(e, 0.0)) / W, 0.0).r - textureLod(world_map, (p.xz - vec2(e, 0.0)) / W, 0.0).r,
				textureLod(world_map, (p.xz + vec2(0.0, e)) / W, 0.0).r - textureLod(world_map, (p.xz - vec2(0.0, e)) / W, 0.0).r) / (2.0 * e);
			float slope = length(g);
			float rk = m.b + (n2.g - 0.5) * 0.34;
			bool stone = rk > 0.5;
			vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
			float fine = 1.0 - smoothstep(2.0, 9.0, w);
			if (stone) n = normalize(n + vec3(n2.r - 0.5, n2.b - 0.5, texture(noise_map, p.xz / 47.0 + py * 0.013).g - 0.5) * (0.65 * fine + 0.25));
			float ao = clamp(0.80 + (m.r + sink - textureLod(world_map, p.xz / W, 4.5).r) / 170.0, 0.52, 1.12);
			vec3 glow = vec3(0.0);
			float grit2 = 0.5, crest2 = 0.0;
			if (TRY_GROUND > 0.5) {
				crest2 = clamp((m.r + sink - textureLod(world_map, p.xz / W, clamp(log2(w / 8.0) + 2.6, 2.6, 6.0)).r) / (10.0 + w * 3.0), -1.0, 1.0);      // ridges and gullies
				if (stone) {                                 // rock seen from its side, so that nothing is stretched: gullies run down it, beds lie across
					vec3 b = normalize(vec3(-g.x, 1.0, -g.y));
					vec2 face = abs(b.x) > abs(b.z) ? vec2(p.z, py) : vec2(p.x, py);
					float r1 = textureLod(noise_map, face * vec2(1.0, 0.26) / 190.0, max(log2(w * 256.0 / 190.0), 0.0)).r;
					float r2 = textureLod(noise_map, face * vec2(1.0, 0.45) / 54.0, max(log2(w * 256.0 / 54.0), 0.0)).g;
					float r3 = textureLod(noise_map, face / 15.0, max(log2(w * 256.0 / 15.0), 0.0)).b;
					vec2 along = abs(b.x) > abs(b.z) ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
					n = normalize(vec3(-g.x, 1.0, -g.y) + vec3(along.x, 0.0, along.y) * ((r1 - 0.5) * 1.7 + (r2 - 0.5) * 1.1 * fine) + vec3(0.0, (r3 - 0.5) * 0.6 * fine, 0.0));
					grit2 = r1 * 0.42 + r2 * 0.36 + r3 * 0.22;
				} else {
					float l1 = max(log2(w * 256.0 / 23.0), 0.0);
					grit2 = mix(0.5, textureLod(noise_map, p.xz / 23.0, l1).g * 0.6 + textureLod(noise_map, p.zx / 9.0, l1 + 1.3).r * 0.4, 1.0 - smoothstep(0.8, 5.0, w));
				}
			}
			float k = max(dot(n, sun_dir), 0.0) * 1.12 + 0.04;
			float d2 = (n2.a - 0.5) * 0.10;
			if (kind == 1) {                                                                    // ---- the desert
				float rise = py + (n1.r - 0.5) * 9.0;
				if (odd) {                                                                      // salt, dried into plates
					col = mix(vec3(0.86, 0.83, 0.76), vec3(0.97, 0.96, 0.93), n2.g);
					if (w < FINE_W * 0.5 && cells(p.xz, 9.0).x < 0.34 + w * 0.3) col *= 0.84;
					stone = false;
				} else if (stone && slope > 0.20) {                                             // the walls: beds of red, ochre and cream
					float bed = rise / 7.5;
					float r = hash(vec2(floor(bed), 5.0));
					float under = hash(vec2(floor(rise / 31.0), 9.0));
					col = r > 0.80 ? vec3(0.83, 0.66, 0.45) : (r > 0.52 ? vec3(0.74, 0.41, 0.24) : (r > 0.22 ? vec3(0.62, 0.30, 0.19) : vec3(0.50, 0.24, 0.18)));
					col = mix(col, under > 0.6 ? vec3(0.80, 0.55, 0.33) : vec3(0.56, 0.27, 0.18), 0.40);
					if (fract(bed) < 0.18 && w < 5.0) col *= 0.80;
					col *= 0.88 + 0.26 * steps(n2.b, 4.0, dith);
				} else if (m.r < 4.5 + n1.r * 3.0) {
					col = mix(vec3(0.86, 0.72, 0.48), vec3(0.96, 0.87, 0.64), n2.r);
				} else {
					float grit = steps(n1.g * 0.55 + n2.r * 0.25 + n3.b * 0.30, 6.0, dith);
					col = mix(vec3(0.79, 0.58, 0.36), vec3(0.92, 0.75, 0.49), grit);
					col = mix(col, vec3(0.70, 0.40, 0.24), steps(smoothstep(0.26, 0.52, m.b + (n2.g - 0.5) * 0.3), 4.0, dith) * 0.85);      // bare red ground
					col = mix(col, vec3(0.90, 0.80, 0.60), smoothstep(0.58, 0.82, n3.a) * 0.5);
					if (w < 1.6) {                                                                 // ripples, blown by the wind
						float rip = fract((p.x * 0.91 + p.z * 0.41 + (n2.r - 0.5) * 9.0) / 1.9);
						col *= 1.0 + (abs(rip - 0.5) - 0.25) * 0.26 * (1.0 - smoothstep(0.7, 1.6, w));
					}
					if (w < 3.4 && slope < 0.5) {                                                  // thorn bushes
						vec2 ci = floor(p.xz / 5.0);
						float r = hash(ci + 41.0);
						if (r > 0.985 - 0.07 * smoothstep(0.45, 0.75, n3.r) && length(fract(p.xz / 5.0) - 0.5) < 0.20 + 0.10 * fract(r * 91.0)) { col = vec3(0.34, 0.36, 0.17); k *= 0.8; }
					}
					col = mix(col, vec3(0.38, 0.50, 0.18), smoothstep(0.12, 0.42, m.g) * 0.9);     // the oasis
				}
			} else if (kind == 2) {                                                             // ---- the frozen north
				bool cliff = rk > 0.52 || slope > 1.25;
				if (odd) {                                                                      // glaciers, and lakes under ice
					float flow = m.r / 7.0 + (n1.r - 0.5) * 2.4 + (n2.g - 0.5) * 0.8;
					col = mix(vec3(0.58, 0.78, 0.89), vec3(0.88, 0.94, 0.98), steps(n1.g * 0.6 + n2.r * 0.4, 5.0, dith));
					if (slope > 0.05) {                                                             // it breaks where it bends
						float gape = abs(fract(flow) - 0.5) * 2.0;
						if (w < 9.0 && gape < 0.13 + 0.12 * n2.b) col = mix(vec3(0.17, 0.42, 0.60), vec3(0.36, 0.64, 0.78), n2.r);
					} else if (w < FINE_W) {
						col = mix(vec3(0.42, 0.62, 0.76), vec3(0.70, 0.83, 0.90), n1.g);
						if (cells(p.xz, 33.0).x < 0.30 + w * 0.25) col = vec3(0.90, 0.95, 0.99);
					}
					stone = false;
					n = normalize(vec3(-g.x, 1.0, -g.y));
				} else if (m.r < 0.9 + n1.r * 1.5) {
					col = mix(vec3(0.34, 0.36, 0.40), vec3(0.52, 0.54, 0.58), n2.r);               // shingle
				} else if (cliff && n.y < 0.90) {
					float bed = py + (n1.r - 0.5) * 30.0 + (p.x + p.z) * 0.12;
					col = mix(vec3(0.235, 0.245, 0.285), vec3(0.42, 0.43, 0.475), steps(n1.g * 0.6 + 0.4 * fract(floor(bed / 23.0) * 0.41), 5.0, dith));
					if (fract(bed / 23.0) < 0.02 + 0.08 * n2.r && n1.b + 0.4 * n2.g > 0.80 && w < 4.0) col = mix(col, vec3(0.80, 0.85, 0.92), 0.75);      // snow on some ledges
					col = mix(col, vec3(0.86, 0.90, 0.96), smoothstep(0.62, 0.86, n.y + (n2.b - 0.5) * 0.30));
				} else {
					col = mix(vec3(0.80, 0.86, 0.95), vec3(0.97, 0.98, 1.0), steps(n1.g * 0.5 + n2.g * 0.5, 5.0, dith));
					if (m.r < 46.0 && slope < 0.35) col = mix(col, vec3(0.56, 0.53, 0.45), steps(smoothstep(0.70, 0.86, n3.a + (n2.r - 0.5) * 0.25), 4.0, dith) * 0.55);      // the ground looks through
					k = mix(k, 0.62, 0.55);                                                             // snow is bright wherever it lies
					ao *= 1.16;
					if (w < 1.8) col *= 0.97 + 0.05 * step(0.5, fract((p.x * 0.35 + p.z + (n2.r - 0.5) * 16.0) / 4.2));                       // drifts
					stone = false;
				}
			} else if (kind == 3) {                                                             // ---- the jungle
				if (mud) {
					col = mix(vec3(0.25, 0.19, 0.13), vec3(0.40, 0.32, 0.22), n2.g);
					if (w < FINE_W && cells(p.xz, 12.0).x < 0.4 + w * 0.3) col *= 0.7;
				} else if (odd) {                                                               // lava: black skin, and the fire under it
					col = mix(vec3(0.045, 0.040, 0.045), vec3(0.11, 0.09, 0.09), n2.g);
					float gape = w < FINE_W ? cells(p.xz + vec2(0.0, now_s * 0.25), 13.0).x : 1.6 * n2.b;
					float heat = 1.0 - smoothstep(0.35, 1.9 + 1.5 * n1.g, gape);
					heat = max(heat, smoothstep(470.0, 500.0, m.r) * (0.55 + 0.45 * n2.r));        // the crater is open
					glow = mix(vec3(0.75, 0.10, 0.02), vec3(2.3, 0.95, 0.20), heat) * heat * (0.85 + 0.15 * sin(now_s * 0.7 + n1.r * 20.0));
					warm += 0.75 * heat + 0.15;
					stone = false;
				} else if (m.b > 0.30 && m.r > 170.0) {                                         // the volcano: ash and basalt
					col = mix(vec3(0.115, 0.105, 0.110), vec3(0.27, 0.235, 0.225), steps(n1.g * 0.6 + n2.r * 0.4, 5.0, dith));
					col = mix(col, vec3(0.40, 0.22, 0.15), smoothstep(0.58, 0.85, n3.g) * 0.6);
				} else if (m.r < 3.2 + n1.r * 2.6 && sink < 0.5) {
					col = mix(vec3(0.72, 0.62, 0.42), vec3(0.92, 0.85, 0.64), steps(smoothstep(0.4, 4.0, m.r + n2.r * 2.0), 4.0, dith));
				} else if (stone) {                                                             // limestone, streaked black and green
					float run = hash(floor(vec2((p.x + p.z) / 2.6, 3.0)));
					col = mix(vec3(0.50, 0.49, 0.45), vec3(0.74, 0.72, 0.66), steps(n1.g * 0.5 + n2.b * 0.5, 5.0, dith));
					if (run > 0.66 && w < 4.0) col *= 0.70;
					col = mix(col, vec3(0.15, 0.36, 0.13), smoothstep(0.52, 0.72, n.y + (n2.r - 0.5) * 0.5));
				} else {
					float lush = steps(n1.g * 0.55 + n2.r * 0.25 + n3.b * 0.30, 6.0, dith);
					col = mix(vec3(0.105, 0.33, 0.10), vec3(0.32, 0.58, 0.16), lush);
					col = mix(col, vec3(0.56, 0.29, 0.16), steps(smoothstep(0.66, 0.84, n3.a + 0.25 * smoothstep(0.3, 0.8, slope)), 3.0, dith) * 0.75);      // red earth
					if (TRY_GROUND > 0.5) {
						float x = 0.42 + (n1.g * 0.55 + n3.b * 0.45 - 0.5) * 1.0 + (grit2 - 0.5) * 0.95 + crest2 * 0.18 - 0.30 * smoothstep(0.20, 0.42, m.g);
						col = five(x, vec3(0.045, 0.210, 0.130), vec3(0.085, 0.325, 0.110), vec3(0.170, 0.450, 0.115), vec3(0.330, 0.580, 0.150), vec3(0.560, 0.710, 0.230));
						if (n3.a + (n1.b - 0.5) * 0.22 + (grit2 - 0.5) * 0.10 > 0.80) col = grit2 > 0.5 ? vec3(0.66, 0.37, 0.20) : vec3(0.50, 0.26, 0.16);
					} else
					if (w < 2.6) col *= 0.86 + 0.28 * hash(floor(p.xz / 1.7));
					bool there = m.r > 7.0 && m.r < 62.0 && m.g < 0.25 && m.b < 0.31 && n3.g > 0.50;
					if (there && slope < 0.34) {                                                    // rice, in steps
						float shelf = (m.r + (n1.r - 0.5) * 3.0) / 1.7;
						float r = hash(vec2(floor(shelf), floor(p.x / 61.0) + 3.0 * floor(p.z / 83.0)));
						vec3 crop = r > 0.72 ? mix(vec3(0.20, 0.36, 0.34), sky_mid, 0.35) : (r > 0.35 ? vec3(0.42, 0.66, 0.18) : vec3(0.62, 0.68, 0.24));
						col = fract(shelf) < 0.16 ? vec3(0.15, 0.31, 0.10) : mix(col, crop, 0.88);
					}
				}
			} else if (m.r < 3.6 + n1.r * 3.0 && sink < 0.5) {
				col = mix(vec3(0.80, 0.68, 0.43), vec3(0.95, 0.86, 0.60), steps(smoothstep(0.4, 4.0, m.r + n2.r * 2.0), 4.0, dith));
				if (TRY_GROUND > 0.5) {                                                        // wet where the last wave was: dark, and the sky in it
					float dry = clamp((m.r - 0.5 + (n2.g - 0.5) * 1.1) / 2.6, 0.0, 1.0);
					col = five(dry * 0.86 + (grit2 - 0.5) * 0.30, vec3(0.46, 0.38, 0.29), vec3(0.66, 0.53, 0.36), vec3(0.82, 0.69, 0.45), vec3(0.93, 0.82, 0.57), vec3(0.98, 0.91, 0.70));
					if (dry < 0.16) col = mix(col, sky_mid * 0.8, 0.30);
				}
			} else if (m.r > 322.0 + (n1.r - 0.5) * 110.0 + slope * 24.0 && slope < 1.45) {
				col = mix(vec3(0.80, 0.86, 0.95), vec3(0.98, 0.99, 1.0), n2.g);
				stone = false;
			} else if (stone) {
				// layers of rock, tilted, with darker seams
				float bed = py + (n1.r - 0.5) * 46.0 + (p.x - p.z) * 0.09;
				float seam = fract(bed / 19.0);
				col = mix(vec3(0.41, 0.375, 0.36), vec3(0.60, 0.555, 0.52), steps(n1.g * 0.6 + 0.4 * fract(floor(bed / 19.0) * 0.37), 5.0, dith));
				if (seam < 0.16 && w < 7.0) col *= 0.80;
				col *= 0.90 + 0.22 * n2.b;
				if (TRY_GROUND > 0.5) {
					float x = 0.44 + (grit2 - 0.5) * 1.05 + crest2 * 0.20 + (fract(floor(bed / 19.0) * 0.37) - 0.5) * 0.22;
					col = five(x, vec3(0.330, 0.310, 0.370), vec3(0.445, 0.415, 0.430), vec3(0.560, 0.515, 0.480), vec3(0.690, 0.625, 0.540), vec3(0.830, 0.760, 0.630));
					if (seam < 0.10 && w < 9.0) col *= vec3(0.78, 0.78, 0.86);
				}
				if (n.y > 0.86 && n1.b > 0.45) col = mix(col, vec3(0.33, 0.47, 0.20), 0.7);      // moss where it is flat
			} else {
				float mix1 = steps(n1.g * 0.55 + n2.r * 0.25 + n3.b * 0.30, 6.0, dith);
				col = mix(vec3(0.20, 0.43, 0.13), vec3(0.50, 0.71, 0.22), mix1);
				col = mix(col, vec3(0.62, 0.66, 0.27), smoothstep(0.55, 0.80, n3.a) * 0.55);       // dry grass
				if (TRY_GROUND > 0.5) {                                                        // meadow in clumps: teal in the hollows, gold on the rises
					float x = 0.46 + (n1.g * 0.55 + n3.b * 0.45 - 0.5) * 0.95 + (grit2 - 0.5) * 0.85 + crest2 * 0.16 + smoothstep(0.55, 0.80, n3.a) * 0.18;
					x -= 0.30 * smoothstep(0.20, 0.42, m.g);                                    // (the edge of the wood lies in its shade)
					col = five(x, vec3(0.105, 0.300, 0.190), vec3(0.165, 0.415, 0.160), vec3(0.290, 0.545, 0.170), vec3(0.460, 0.665, 0.215), vec3(0.680, 0.765, 0.310));
				} else
				if (w < 2.6) col *= 0.90 + 0.22 * hash(floor(p.xz / 1.7));
				bool there = m.r > 7.0 && m.r < 62.0 && m.g < 0.25 && m.b < 0.31 && n3.g > 0.50;
				if (there && slope < 0.30) {                                                    // fields around the villages
					vec2 q = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * p.xz;
					vec2 cell = floor(q / vec2(96.0, 62.0));
					float r = hash(cell + 500.0);
					vec2 f = fract(q / vec2(96.0, 62.0));
					if (r > 0.30) {
						vec3 crop = r > 0.80 ? vec3(0.86, 0.72, 0.30) : (r > 0.62 ? vec3(0.52, 0.40, 0.24) : (r > 0.46 ? vec3(0.34, 0.60, 0.18) : vec3(0.66, 0.70, 0.30)));
						if (w < 5.0) crop *= 0.88 + 0.18 * step(0.5, fract((fract(r * 9.0) > 0.5 ? q.x : q.y) / 6.0));
						col = mix(col, crop, 0.85);
						if (min(min(f.x, 1.0 - f.x) * 96.0, min(f.y, 1.0 - f.y) * 62.0) < max(2.2, w * 0.7)) col = vec3(0.20, 0.38, 0.14);
					}
				}
			}
			vec2 marks = painted(p.xz);
			if (marks.g > 0.02) {                                                               // a dirt road, with ruts
				float road = smoothstep(0.25, 0.60, marks.g + (n2.g - 0.5) * 0.30);
				col = mix(col, vec3(0.50, 0.42, 0.29) * (0.86 + 0.28 * hash(floor(p.xz / 2.0))), road);
				warm += 0.10 * road;
			}
			warm += 0.12 + 0.10 * (n2.r - 0.5);
			if (m.g > 0.42 && m.r > 5.0) {                                                      // woods
				vec3 dark = vec3(0.040, 0.165, 0.095), mid = vec3(0.075, 0.300, 0.130), lite = vec3(0.185, 0.460, 0.160);
				if (kind == 2) { dark = vec3(0.040, 0.105, 0.100); mid = vec3(0.095, 0.205, 0.180); lite = vec3(0.70, 0.78, 0.86); }
				else if (kind == 3) { dark = vec3(0.022, 0.130, 0.060); mid = vec3(0.055, 0.275, 0.090); lite = vec3(0.225, 0.480, 0.110); }
				else if (kind == 1) { dark = vec3(0.140, 0.180, 0.070); mid = vec3(0.180, 0.340, 0.110); lite = vec3(0.400, 0.540, 0.200); }
				if (woods) {
					float t0 = tree(p.xz, m.g, cl);
					if (t0 > 0.0) {
						vec2 tg = vec2(tree(p.xz + vec2(0.9, 0.0), m.g, cl), tree(p.xz + vec2(0.0, 0.9), m.g, cl)) - t0;
						float tk = dot(normalize(vec3(-tg.x, 0.9, -tg.y)), sun_dir) + (n2.a - 0.5) * 0.3;
						col = t0 < 2.6 ? dark : mix(mid, lite, steps(tk, 4.0, dith));
						if (kind == 1 && t0 < 6.6) col = vec3(0.36, 0.27, 0.17);                      // a palm's stem
						if (kind != 2) col = mix(col, col * vec3(1.35, 1.12, 0.75), step(0.62, n1.b));
						k = 0.35 + 0.45 * tk;
						if (TRY_GROUND > 0.5 && kind != 1) {                                         // leaves in lumps, five greens, the top edge catches the sun
							float leaf = textureLod(noise_map, p.xz / 6.2 + t0 * 0.05, max(log2(w * 256.0 / 6.2) - 0.7, 0.0)).r;
							float tone2 = 0.10 + 0.52 * clamp(tk, 0.0, 1.0) + 0.30 * clamp(t0 / crown(cl), 0.0, 1.0) + (leaf - 0.5) * 0.60;
							float sort = n1.b * 0.5 + n3.g * 0.5;
							if (kind == 2) col = five(tone2, vec3(0.045, 0.110, 0.140), vec3(0.075, 0.180, 0.185), vec3(0.130, 0.270, 0.235), vec3(0.560, 0.660, 0.760), vec3(0.930, 0.960, 1.0));
							else if (kind == 3) col = five(tone2, vec3(0.020, 0.105, 0.085), vec3(0.040, 0.200, 0.095), vec3(0.090, 0.320, 0.100), vec3(0.220, 0.470, 0.120), vec3(0.500, 0.660, 0.210));
							else col = five(tone2, vec3(0.040, 0.130, 0.125), vec3(0.070, 0.225, 0.130), vec3(0.135, 0.345, 0.130), vec3(0.295, 0.510, 0.155), vec3(0.560, 0.690, 0.235));
							if (kind != 2) col *= sort > 0.58 ? vec3(1.28, 1.05, 0.72) : (sort < 0.40 ? vec3(0.82, 0.98, 1.10) : vec3(1.0));
							k = 0.30 + 0.55 * smoothstep(0.0, 0.7, tk);
						}
						ao *= 0.75 + 0.25 * clamp(t0 / (crown(cl) * 0.8), 0.0, 1.0);
					} else {
						col *= 0.62;
					}
				} else if (m.g > 0.46) {
					float r = hash(floor(p.xz / clamp(w * 1.1, 4.0, 48.0)));
					vec3 a = mix(mid, r > 0.70 ? lite : (r > 0.25 ? mid : dark), 1.0 - smoothstep(5.0, 22.0, w));
					if (TRY_GROUND > 0.5) {                                                        // far off: clumps, not single dots
						float far_leaf = textureLod(noise_map, p.xz / clamp(w * 44.0, 90.0, 900.0), 1.0).g;
						a = five(0.30 + (far_leaf - 0.5) * 1.5 + 0.22 * k, dark * 0.9, mix(dark, mid, 0.6), mid, mix(mid, lite, 0.5), lite);
					}
					col = mix(col, kind == 2 ? a : mix(a, a * vec3(1.35, 1.12, 0.75), step(0.62, n1.b)), kind == 2 ? 0.80 : 0.92);
				}
				warm += 0.05;
			}
			if (marks.r > 0.02) {                                                               // burnt ground
				float b = smoothstep(0.10, 0.70, marks.r + (n2.r - 0.5) * 0.50 + (n1.b - 0.5) * 0.25);
				col = mix(col, mix(vec3(0.105, 0.085, 0.070), vec3(0.045, 0.042, 0.045), step(0.45, n2.g)), b * 0.92);
				warm += 0.14 * b;
			}
			if ((woods || town) && t < SHADE_T) sun *= mix(among(vec3(p.x, py, p.z), m.r, m.g, woods, dith, cl), 1.0, smoothstep(SHADE_T * 0.64, SHADE_T, t));
			if (town) {
				vec3 hs = house(p.xz, cl);
				if (hs.z > 8.0) {                                                                // rubble
					col = mix(vec3(0.115, 0.10, 0.095), vec3(0.42, 0.35, 0.30), step(0.55, hash(floor(p.xz / 1.6) + 77.0)));
					ao = 0.85;
				} else if (hs.x > 0.0 && py > m.r + 0.5) {
					warm += 0.12;
					float over = py - m.r;
					bool one = fract(hs.y * 41.0) > 0.5;
					if (over < roof_form(cl).x - 0.2) {
						col = one ? vec3(0.93, 0.90, 0.82) : vec3(0.86, 0.80, 0.70);
						if (kind == 1) col = one ? vec3(0.84, 0.64, 0.42) : vec3(0.93, 0.80, 0.60);
						else if (kind == 2) col = one ? vec3(0.62, 0.17, 0.14) : vec3(0.80, 0.66, 0.34);
						else if (kind == 3) col = one ? vec3(0.50, 0.38, 0.24) : vec3(0.66, 0.54, 0.36);
						k = 0.55;
						if (w < 1.4 && fract((p.x + p.z) / 3.2) > 0.62 && over > 1.4 && over < 3.0) col = night > 0.5 ? vec3(3.0, 2.0, 0.9) : vec3(0.22, 0.28, 0.36);
					} else {
						col = fract(hs.y * 23.0) > 0.4 ? vec3(0.78, 0.33, 0.20) : vec3(0.55, 0.27, 0.22);
						if (kind == 1) col = one ? vec3(0.78, 0.60, 0.40) : vec3(0.88, 0.74, 0.54);
						else if (kind == 2) col = fract(hs.y * 23.0) > 0.25 ? vec3(0.93, 0.96, 1.0) : vec3(0.36, 0.38, 0.43);
						else if (kind == 3) col = one ? vec3(0.56, 0.46, 0.27) : vec3(0.42, 0.35, 0.22);
						k = hs.z > 0.0 ? 0.95 : 0.55;
						if (TRY_GROUND > 0.5 && kind != 2) {                                          // rows of tiles, a pale ridge, a dark gutter
							float row = fract(py * 1.5), tile = hash(floor(vec2(p.x + p.z, py * 1.5) * vec2(1.1, 1.0)));
							if (w < 1.0) col *= (row < 0.30 ? 0.80 : 1.0) * (0.92 + 0.18 * tile);
							if (abs(hs.z) < 0.10) col = mix(col, vec3(1.0, 0.86, 0.66), 0.45);
							if (abs(hs.z) > 0.90) col *= 0.70;
						} else
						if (w < 1.2) col *= 0.88 + 0.16 * step(0.5, fract(py * 1.6));
					}
					ao = 1.0;
				}
			}
			fires = fire_glow(pw, n);
			col = lit(col, steps((k + d2) * sun, 9.0, dith), ao) + col * band3(fires, 7.0, dith * 0.8) * 1.2 + glow;
			warm += 0.05 * k;
			// lamps along the coast at night
			if (night > 0.5 && m.r > 4.0 && m.r < 62.0 && n3.g > 0.60) {
				vec2 ci = floor(p.xz / 32.0);
				vec2 f = (fract(p.xz / 32.0) - 0.5) * 32.0;
				if (hash(ci + 333.0) > 0.80 && max(abs(f.x), abs(f.y)) < max(1.6, w * 0.6)) col = vec3(1.9, 1.25, 0.55);
			}
		}
		if (o.y > GLOBE_LO) {                         // from high up: the wide world
			float k = hit == 3 ? smoothstep(GLOBE_LO, 13000.0, o.y) : smoothstep(GLOBE_LO, GLOBE_HI, o.y) * smoothstep(9000.0, 21000.0, t);
			if (k > 0.0) col = mix(col, globe(p.xz, w / max(-d.y, 0.05), o.y, d, dith), k);
		}
		float veil = haze(o, pw, t);
		if (TRY_LIGHT > 0.5 && thermal < 0.5) {              // mist over the water and in the valleys, and the sun's beams in it
			float open = beams(o, d, t, 0.0);
			float lay = low_mist(o, pw, t) * (0.55 + 0.75 * n_mist(p.xz));
			vec3 mc = mist_col(d) * mix(0.80, 1.10, open);
			col = mix(col, mc, rung(clamp(lay, 0.0, 0.85), 18.0));
			float g = pow(max(dot(d, normalize(vec3(sun_dir.x, 0.10, sun_dir.z))), 0.0), 2.0);
			float air_k = (1.0 - exp(-t / (fog_len * 0.70))) * (1.0 - night * 0.8);
			col = col * (1.0 - 0.16 * air_k * (1.0 - open)) + sun_col * vec3(1.0, 0.80, 0.55) * rung(open * air_k * (0.10 + 0.42 * g), 24.0) * 0.55;
		}
		if (thermal > 0.5) col = vec3(mix(warm + dot(fires, vec3(0.10)), 0.20, veil * 0.6)); else
		col = mix(col, mix(haze_col(d, o.y), vec3(0.42, 0.62, 0.92) * (0.35 + 0.9 * dot(amb_col, vec3(0.33)) + 0.2 * dot(sun_col, vec3(0.33))), 0.85 * smoothstep(SPACE_LO, SPACE_HI, o.y)) + flash * 0.4, veil);
	}
	if (thermal > 0.5 && hit == 0) col = vec3(0.05);
	// ---- clouds in front of all that
	float at;
	vec4 c = TRY_LIGHT > 0.5 && o.y < GLOBE_LO ? towers(o, d, hl, min(solid_t, 60000.0), dith, at) : clouds(o, d, hl, min(solid_t, 60000.0), dith, at);
	if (c.a > 0.0) {
		float ct = min(at, solid_t);
		if (ct > 59000.0) ct = o.y > cloud_y ? (o.y - cloud_y) / max(-d.y, 0.001) : (cloud_y - o.y) / max(d.y, 0.001);
		vec3 cp = o + d * ct;
		float f = haze(o, cp, ct);
		if (thermal > 0.5) c = vec4(vec3(0.17 * c.a * 0.4), c.a * 0.4);
		col = col * (1.0 - c.a) + (thermal > 0.5 ? c.rgb : mix(c.rgb, haze_col(d, o.y) * c.a, f));
		if (c.a > 0.5 + dith * 0.8) solid_t = ct;
	}
	if (o.y > VEIL_Y && d.y < -0.02) {                    // the ice clouds from above
		vec2 q = (o.xz + d.xz / -d.y * (o.y - VEIL_Y)) * 4.9e-6 * 9.0 + now_s * 0.0004;
		float s = texture(noise_map, q * vec2(0.35, 1.5)).r * 0.65 + texture(noise_map, q * vec2(1.3, 4.1)).g * 0.35;
		col = mix(col, mix(sky_hor, vec3(1.0), 0.5) * (amb_col + sun_col * 0.7), smoothstep(0.58, 0.95, s) * 0.28 * smoothstep(0.02, 0.2, -d.y) * smoothstep(0.0, 1500.0, o.y - VEIL_Y) * (1.0 - smoothstep(14000.0, 22000.0, o.y)));
	}
	if (solid_t > 58000.0) {
		DEPTH = 0.0;
	} else {
		vec4 cp = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + d * solid_t, 1.0);
		DEPTH = clamp(cp.z / cp.w, 0.0, 1.0);
	}
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
