// Machines and buildings: painted metal in bands of light, with camouflage, panel lines, a shine where the sun strikes, the sky in the
// glass, windows that are lit, dark, broken or on fire, the shadows of whatever stands in the sun's way, and the world's own haze.
// A face's alpha says what it is: 1 painted, .75 plain, .5 glass, .45 a turning propeller, 0 glowing; .62, .65, .68 fronts with windows.
// Many of the same building are drawn in one go (town.gd): then INSTANCE_CUSTOM says how burnt, which one, how much on fire, blinking.
// The sun's camera (layer 20 only) gets how far away things are instead of colours: that is the shadow map.
// OPEN (Models.open_one switches it on, for buildings that have been hit): the building is cut into rooms (rooms.gd), and where rooms are
// missing the eye goes on through the hole until it meets a floor, a wall or the next room. Only then DEPTH is written.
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
uniform vec3 grid_lo = vec3(0.0);  // OPEN: where its rooms start, how big one is, how many each way (data/rooms.json)
uniform vec3 grid_cell = vec3(1.0);
uniform vec3 grid_n = vec3(0.0);
uniform float slot = 0.0;          // where its rooms are written down (town.gd says it with the blink of INSTANCE_CUSTOM instead)
uniform float hall = 0.0;          // 1 = one big space, not floors of rooms

varying flat vec4 inst;            // burnt, seed, on fire, blink
varying vec3 at;
varying vec3 wn;
varying vec3 wp0;
varying vec3 on;
#ifdef OPEN
global uniform sampler2DArray rooms_map : filter_nearest, repeat_disable;
varying flat vec3 axis_e;            // which way the building's own axes point, and how big it is drawn
varying flat vec3 axis_u;
varying flat vec3 axis_s;
varying flat float big;
#endif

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
	wp0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef OPEN
	big = length(MODEL_MATRIX[0].xyz);
	axis_e = MODEL_MATRIX[0].xyz / big;
	axis_u = MODEL_MATRIX[1].xyz / big;
	axis_s = MODEL_MATRIX[2].xyz / big;
#endif
}

#ifdef OPEN
// What is left of a room (0 .. 1; below .003 gone, .004 = there never was one) and how black it is.
vec2 room(ivec3 c, int s) {
	int k = (s & 65535) + c.x + int(grid_n.x) * (c.z + int(grid_n.z) * c.y);
	return texelFetch(rooms_map, ivec3(k & 255, k >> 8, s >> 16), 0).rg;
}

// Looks on through the hole. p: where the eye goes in, d: which way (both in rooms). Returns false when it comes out on the other side.
// t: how far (rooms), c: the room it meets, face: through which side it came (0 east-west, 1 up-down, 2 north-south; 3 = the ground).
bool look_in(vec3 p, vec3 d, int s, int first, out float t, out ivec3 c, out int face, out vec2 r) {
	ivec3 n = ivec3(grid_n);
	vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-5);
	t = 0.0;
	face = first;
	r = vec2(0.0);
	vec3 a = -p * inv, b = (grid_n - p) * inv;            // a ledge or an aerial outside the rooms: go up to them first
	vec3 lo = min(a, b), hi = max(a, b);
	float in_at = max(max(lo.x, lo.y), lo.z), out_at = min(min(hi.x, hi.y), hi.z);
	if (in_at > out_at || out_at < 0.0) return false;
	if (in_at > 0.0) {
		t = in_at;
		face = lo.x >= in_at ? 0 : (lo.y >= in_at ? 1 : 2);
	}
	vec3 q = p + d * (t + 0.002);
	c = clamp(ivec3(floor(q)), ivec3(0), n - 1);
	ivec3 go = ivec3(sign(d));
	vec3 each = abs(inv);
	vec3 next = (vec3(c) + max(vec3(go), 0.0) - p) * inv;
	float down = d.y < 0.0 ? (0.32 - p.y) * inv.y : 1e9;  // the ground floor's own slab, or the rubble on it
	for (int i = 0; i < 96; i++) {
		r = room(c, s);
		if (r.x > 0.0055) return true;
		if (c.y == 0 && r.x < 0.003 && down < min(min(next.x, next.z), next.y)) {
			t = max(down, t); face = 3;
			return true;
		}
		if (next.x < next.y && next.x < next.z) {
			t = next.x; next.x += each.x; c.x += go.x; face = 0;
			if (c.x < 0 || c.x >= n.x) return false;
		} else if (next.y < next.z) {
			t = next.y; next.y += each.y; c.y += go.y; face = 1;
			if (c.y < 0) { face = 3; c.y = 0; return true; }
			if (c.y >= n.y) return false;
		} else {
			t = next.z; next.z += each.z; c.z += go.z; face = 2;
			if (c.z < 0 || c.z >= n.z) return false;
		}
	}
	return false;
}

// The colour of what it meets there. q: the place inside that room in metres, d: the eye's way in metres, wall: the building's own colour.
// deeper: how much further in it really is (the back of the room). nn: the side it shows, in the building's axes.
vec3 cut_open(vec3 q, vec3 d, ivec3 c, int face, vec3 size, vec3 wall, float black, float fire, out float deeper, out vec3 nn, out vec3 shine) {
	shine = vec3(0.0);
	deeper = 0.0;
	vec3 at_all = q + vec3(c) * size;
	float grit = blotch(at_all * 1.7);
	vec3 slab = vec3(0.56, 0.545, 0.52) * (0.72 + 0.46 * grit);
	if (face == 1 || face == 3) {                         // from above: a floor full of rubble; from below: a ceiling
		nn = vec3(0.0, d.y < 0.0 ? 1.0 : -1.0, 0.0);
		vec3 f = slab * (d.y < 0.0 ? 0.80 : 0.34);
		vec2 g = abs(fract(at_all.xz / (size.xz * 2.0)) - 0.5) * size.xz * 2.0;       // the walls that stood on it
		if (hall < 0.5 && face == 1 && max(size.x - g.x, size.z - g.y) > max(size.x, size.z) - 0.16) f = mix(wall, slab, 0.5) * 1.1;
		f = mix(f, mix(wall, vec3(0.36, 0.30, 0.25), 0.55) * (0.5 + 0.7 * grit), step(0.60, blotch(at_all * 0.75 + 7.0)) * 0.85);
		return mix(f, vec3(0.05, 0.045, 0.045), clamp(black * 1.25 - 0.30 + (grit - 0.5) * 0.8, 0.0, 0.86));
	}
	nn = face == 0 ? vec3(-sign(d.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(d.z));
	float u = face == 0 ? at_all.z : at_all.x;
	float w = face == 0 ? size.z : size.x;
	vec3 o = slab;
	if (hall > 0.5) {                                     // the inside of a wall
		o = mix(wall * 0.55, slab, 0.35) * (0.75 + 0.4 * grit);
		if (abs(fract(u / 5.4) - 0.5) < 0.045) o = vec3(0.24, 0.22, 0.22);        // its steel
	} else if (q.y > 0.34 && q.y < size.y - 0.10 && abs(fract(u / (w * 2.0)) - 0.5) < 0.5 - 0.11 / w) {
		// into the room: on to whatever comes first of floor, ceiling, the walls beside it and the one at the back
		float back = (face == 0 ? size.x : size.z) * 1.0;
		float dn = max(abs(face == 0 ? d.x : d.z), 1e-3), du = face == 0 ? d.z : d.x;
		float t = back / dn;
		int what = 0;
		float tf = d.y < 0.0 ? (q.y - 0.32) / -d.y : (size.y - q.y) / max(d.y, 1e-3);
		if (tf < t) { t = tf; what = d.y < 0.0 ? 1 : 2; }
		float room_u = floor(u / (w * 2.0)) * w * 2.0, ls = du > 0.0 ? room_u + w * 2.0 - 0.1 - u : u - room_u - 0.1;
		float ts = ls / max(abs(du), 1e-3);
		if (ts < t) { t = ts; what = 3; }
		deeper = t;
		vec3 id = vec3(floor(u / (w * 2.0)), float(c.y), face == 0 ? float(c.x) : float(c.z) + 40.0);
		float pick = h3(id + 3.0 + inst.y * 17.0);
		vec3 paint = pick < 0.22 ? vec3(0.72, 0.62, 0.44) : (pick < 0.42 ? vec3(0.46, 0.60, 0.56) : (pick < 0.60 ? vec3(0.66, 0.44, 0.36) : (pick < 0.80 ? vec3(0.60, 0.62, 0.64) : vec3(0.50, 0.54, 0.40))));
		vec3 e = q + d * t;
		float eu = u + du * t;
		if (what == 0) {
			o = paint * 0.62;
			float door = fract(eu / (w * 2.0)) - 0.32 - 0.3 * h3(id + 9.0);
			if (abs(door) * w * 2.0 < 0.55 && e.y < 2.5) o = vec3(0.07, 0.06, 0.06);
			nn = -(face == 0 ? vec3(sign(d.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(d.z)));
		} else if (what == 1) {
			o = mix(vec3(0.42, 0.32, 0.22), vec3(0.40, 0.40, 0.40), step(0.5, h3(id + 21.0))) * 0.72;
			if (blotch(vec3(at_all.xz + d.xz * t, 3.0) * 1.3) > 0.62) o = paint * 0.42;      // furniture, or what is left of it
			nn = vec3(0.0, 1.0, 0.0);
		} else if (what == 2) {
			o = vec3(0.34);
			nn = vec3(0.0, -1.0, 0.0);
		} else {
			o = paint * 0.50;
		}
		o *= 1.0 - 0.38 * clamp(t * dn / back, 0.0, 1.0);
		float hot = fract(pick * 31.0);
		if (hot < fire * black * 0.55) shine = vec3(1.7, 0.55, 0.12) * (0.42 + 0.22 * sin(now_s * (6.0 + 8.0 * hot) + pick * 50.0)) * pow(1.0 - 0.75 * e.y / size.y, 1.5);
	} else if (q.y < 0.34 && h3(vec3(floor(u * 3.2), float(c.y), 5.0)) < 0.24) {
		o = vec3(0.30, 0.17, 0.11);                       // steel that sticks out of the floor's edge
	}
	return mix(o, vec3(0.045, 0.040, 0.042), clamp(black * 1.1 - 0.42 + (grit - 0.5) * 0.7, 0.0, 0.80));
}
#endif

vec3 heaven(vec3 r) {              // what a shiny thing sees up there
	vec3 c = mix(sky_hor, sky_mid, smoothstep(0.0, 0.35, r.y));
	c = mix(c, sky_top, smoothstep(0.3, 0.95, r.y));
	return mix(c, amb_col * vec3(0.35, 0.50, 0.62), smoothstep(0.02, -0.12, r.y));
}

// (trial) The same with clouds in it, a hard horizon and the sun: what metal and glass show in a clean picture.
vec3 heaven2(vec3 r, float rough) {
	vec3 c = mix(sky_hor * 1.06, sky_mid, smoothstep(0.0, 0.40, r.y));
	c = mix(c, sky_top, smoothstep(0.35, 0.95, r.y));
	vec2 q = r.xz / max(r.y + 0.18, 0.12);
	float puffy = blotch(vec3(q * 1.7, 3.0)) * 0.62 + blotch(vec3(q * 4.1, 9.0)) * 0.38;
	c = mix(c, mix(amb_col * 0.9 + sun_col * 0.25, amb_col * 0.7 + sun_col * 0.85, step(0.60, puffy)), step(0.52, puffy) * smoothstep(0.02, 0.16, r.y) * (1.0 - rough) * 0.85);
	vec3 low = mix(amb_col * vec3(0.30, 0.42, 0.55), sky_hor * 0.55, 0.35);
	c = mix(c, low, step(r.y, 0.015));
	return c + sun_col * vec3(1.0, 0.86, 0.62) * pow(max(dot(r, sun_dir), 0.0), mix(60.0, 9.0, rough)) * mix(1.1, 0.30, rough);
}

// (trial) Street lamps, one every 26 m: pools of warm light on the ground, and on the walls beside them.
vec3 lamps(vec3 p, vec3 n) {
	vec2 q = p.xz / 26.0;
	vec2 f = (fract(q) - 0.5) * 26.0;
	float r = h3(vec3(floor(q), 4.0));
	if (r < 0.22) return vec3(0.0);
	vec3 to = vec3(-f.x, 5.5 - max(at.y, 0.0), -f.y);
	float l2 = dot(to, to);
	float k = 60.0 / (60.0 + l2 * l2 * 0.014);
	k *= max(dot(n, to) / sqrt(l2 + 0.5) * 0.7 + 0.3, 0.0) * smoothstep(12.8, 6.0, length(f));
	return (r > 0.86 ? vec3(0.45, 0.80, 1.05) : vec3(1.30, 0.74, 0.30)) * rung(k, 10.0);
}

// The front of a building: rgb = what a window looks like here, a = 1 where there is one. Fires and lamps come out in `shine`.
vec4 windows(float a, vec3 v, vec3 n, float px, float blown, out vec3 shine) {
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
	if (next_matter > 0.5) {                                 // every pane hangs a little differently: some have the sky in them, some a cloud, some the sun
		vec3 tilt = vec3(fract(r * 91.7) - 0.5, (fract(r * 37.3) - 0.5) * 0.7, fract(r * 53.1) - 0.5) * (style == 2 ? 0.035 : 0.10);
		c = mix(c * 0.8, heaven2(normalize(rf + tilt), 0.12), (style == 2 ? 0.62 : 0.40) + 0.36 * edge);
		if (f.y > (style == 2 ? 0.93 : 0.74)) c *= 0.62;       // the frame's own shadow
	} else c = mix(c, heaven(rf), (style == 2 ? 0.50 : 0.26) + 0.40 * edge);
	if (r < blown * 1.2) {                                   // blown in
		c = vec3(0.030, 0.028, 0.032);
		if (fract(r * 7.7) < inst.z * 1.1) shine = vec3(2.3, 0.85, 0.20) * (0.55 + 0.45 * sin(now_s * (5.0 + 9.0 * r) + r * 60.0));
	} else if (fract(r * 17.3) < (0.05 + 0.20 * night) * step(0.3, glow)) {
		shine = (fract(r * 31.0) < 0.75 ? vec3(1.25, 0.88, 0.42) : vec3(0.75, 0.95, 1.10)) * mix(0.55, 1.15, night);
	}
	return vec4(c, 1.0);
}


void fragment() {
	float a = COLOR.a;
	float soot = inst.x;
	float blown = inst.x;
	float chips = 0.0;                                        // how much of its skin the front has lost here
	vec3 wp = wp0;
	vec3 inside = vec3(-1.0);
	vec3 inside_n = vec3(0.0);
	vec3 inside_shine = vec3(0.0);
#ifdef OPEN
	DEPTH = FRAGCOORD.z;
	float which = slot > 0.5 ? slot : inst.w;
	if (which > 0.5 && at.y > grid_lo.y + 0.25) {
		int s = int(which) - 1;
		vec3 me = (at - on * 0.30 / big - grid_lo) / grid_cell;
		vec3 shake = vec3(blotch(at * big * 0.95), blotch(at * big * 0.95 + 31.0), blotch(at * big * 0.95 + 57.0)) - 0.5;
		ivec3 c = ivec3(clamp(floor(me + shake * 1.15), vec3(0.0), grid_n - 1.0));
		vec2 r = room(c, s);
		bool never = r.x > 0.003 && r.x < 0.0055;
		if (!never && r.x < 0.463) {                          // the front is off here: look in
			vec3 dw = PROJECTION_MATRIX[3][3] > 0.5 ? -INV_VIEW_MATRIX[2].xyz : normalize(wp - CAMERA_POSITION_WORLD);
			vec3 d = vec3(dot(dw, axis_e), dot(dw, axis_u), dot(dw, axis_s));          // metres along the building's own axes
			vec3 size = grid_cell * big;
			vec3 p = (at - grid_lo) / grid_cell;
			vec3 turned = abs(on);
			float t;
			int face;
			ivec3 hit;
			if (!look_in(p, d / size, s, turned.y > max(turned.x, turned.z) ? 1 : (turned.x > turned.z ? 0 : 2), t, hit, face, r)) discard;
			vec3 q = (p + d / size * t - vec3(hit)) * size;
			q = clamp(q, vec3(0.0), size);
			float deeper;
			vec3 nn;
			inside = cut_open(q, d, hit, face, size, COLOR.rgb, r.y, inst.z, deeper, nn, inside_shine);
			inside_n = nn.x * axis_e + nn.y * axis_u + nn.z * axis_s;
			wp += dw * (t + deeper);
			vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.0));
			DEPTH = clip.z / clip.w;
			a = 0.75;
		} else if (!never) {
			chips = 1.0 - r.x;
			soot = max(soot, r.y * 0.95);
			blown = max(blown, min(chips * 2.2, 1.0));
		}
	}
#endif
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
	if (next_light + next_matter > 0.5) dith = 0.0;           // clean steps
	vec3 c = COLOR.rgb * tint;
	vec3 n = normalize(wn);
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 v = (CAMERA_POSITION_WORLD - wp) / t;
	float sooty = soot;
	bool cut_in = inside.r >= 0.0;
	if (cut_in) {
		c = inside;
		n = inside_n;
		sooty = 0.0;
	}
	float warm = heat;
	if (inst.y > 0.0 && !cut_in) {                            // no two houses in a street are quite the same colour
		float own = fract(inst.y * 7.31), hue = fract(inst.y * 13.7) - 0.5;
		c *= (0.84 + 0.30 * own) * vec3(1.0 + 0.16 * hue, 1.0, 1.0 - 0.20 * hue);
	}
	vec3 col;
	if (a < 0.2) {
		col = c * (0.7 + 1.0 * glow);
		if (next_matter > 0.5 && c.r > 0.8 && c.b < 0.6) {            // an engine from behind: a dark ring of vanes, hot in its depth (the flame does the rest)
			float face = max(dot(normalize(wn), (CAMERA_POSITION_WORLD - wp) / max(distance(CAMERA_POSITION_WORLD, wp), 0.01)), 0.0);
			col = mix(vec3(0.30, 0.07, 0.04), vec3(0.92, 0.30, 0.07), clamp(glow * 0.55, 0.0, 1.0)) * (0.6 + 0.4 * face);
		}
		warm = max(warm, 0.35 + 0.65 * glow);
	} else {
		float px = max(length(dFdx(at)), length(dFdy(at)));      // metres of paint under one pixel
		vec3 shine = vec3(0.0);
		if (a > 0.6 && a < 0.7) {
			vec4 w = windows(a, v, n, px, blown, shine);
			c *= 0.93 + 0.12 * blotch(vec3(at.x * 0.13, at.y * 0.05, at.z * 0.13) + inst.y * 40.0);      // weather
			if (px < 1.2 && abs(on.y) < 0.5 && fract(at.y / 3.0) < 0.07) c *= 0.86;
			c = mix(c, w.rgb, w.a);
			warm += (shine.r > 1.5 ? 0.5 : dot(shine, vec3(0.035))) + 0.03 * w.a;      // a fire is hot, a lamp behind glass is not
		}
#ifdef OPEN
		if (chips > 0.0) {                                       // plaster off: holes from bullets and splinters, cracks, bare brick
			float s = blotch(at * big * 1.9) * 0.6 + blotch(at * big * 4.6) * 0.4;
			float hole = smoothstep(chips * 1.05 + 0.02, chips * 1.05 - 0.10, s);
			c = mix(c, mix(vec3(0.44, 0.34, 0.28), vec3(0.10, 0.09, 0.09), smoothstep(chips * 0.85, chips * 0.55, s)), hole * 0.92);
			shine *= 1.0 - hole;
		}
#endif
		if (cut_in) shine = inside_shine;
		if (ground_k > 0.0) {                                    // burnt streets
			float b = painted(wp.xz).r;
			c = mix(c, vec3(0.055, 0.050, 0.050), smoothstep(0.12, 0.75, b + (blotch(wp * 0.22) - 0.5) * 0.45) * 0.86);
			if (n.y > 0.7) c *= 0.94 + 0.10 * blotch(wp * vec3(0.5, 0.0, 0.5));
		}
		if (a > 0.9 && camo > 0.0) {
			float b = blotch(at * camo * 0.62 + 3.0) * 0.7 + blotch(at * camo * 1.5) * 0.3;
			c = mix(c, b > 0.56 ? c * 1.35 + 0.03 : (b < 0.36 ? c * 0.70 : c), 0.85);
		}
		if (a > 0.7 && px < 0.13 && !cut_in) {                   // panel lines, and streaks behind them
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
		k = next_light + next_matter > 0.5 ? rung(k, 8.0) : band(k, 7.0, dith * 0.7);
		float up = n.y * 0.5 + 0.5;
		vec3 below = vec3(0.30, 0.38, 0.40) * dot(amb_col, vec3(0.4));
		vec3 fl = fire_glow(wp, n);
		fl = band3(fl, 7.0, dith * 0.8);
		vec3 around = mix(below + amb_col * 0.42, amb_col * 1.12, next_light > 0.5 ? rung(up, 6.0) : band(up, 6.0, dith * 0.5));
		if (next_light > 0.5) {
			if (inst.y > 0.0) around *= mix(0.62, 1.0, smoothstep(0.0, 16.0, at.y));                    // the streets lie in the shade of their houses ...
			vec3 bounce = sun_col * vec3(1.0, 0.72, 0.46) * 0.16 * (1.0 - up) * shade + vec3(0.62, 0.30, 0.12) * night * (1.0 - up) * 0.85;      // (at night the burning city from below)                    // ... and the lit ground shines back up
			col = painted_light(c, around + bounce, k * shade) + c * (flash * 0.7 + fl) + shine;
			if (night > 0.5 && (ground_k > 0.0 && c.g < c.r * 1.10 || inst.y > 0.0) && at.y < 26.0) col += (c + 0.05) * lamps(wp, n) * (1.0 - smoothstep(9.0, 26.0, at.y)) * 2.1;
		} else
		col = c * (around + sun_col * k * 1.02 * shade + flash * 0.7 + fl) + shine;
		warm += 0.05 * k + 0.05 * (up - 0.5) + 0.10 * inst.z;
		vec3 r = reflect(-v, n);
		float edge = pow(1.0 - max(dot(n, v), 0.0), 4.0);
		vec3 h = normalize(v + sun_dir);
		float nh = max(dot(n, h), 0.0);
		if (a < 0.6) {                                           // glass
			if (next_matter > 0.5) col = mix(col * 0.55, heaven2(r, 0.05), 0.40 + 0.50 * edge); else
			col = mix(col * 0.65, heaven(r), 0.32 + 0.55 * edge);
			col += sun_col * (pow(nh, 260.0) * 5.0 + pow(nh, 30.0) * 0.30) * shade * dark;
			if (night > 0.5) col += c * 0.35;
		} else if (ground_k < 0.5) {
			float gloss = a > 0.9 ? 0.55 : (a > 0.7 ? 0.85 : 0.40);
			if (next_matter > 0.5 && inst.y <= 0.0 && a > 0.7) {      // metal: worn on its edges, sky in it, a hard light where the sun strikes
				float worn = blotch(at * 1.7 + 3.0);
				float rough = clamp(0.30 + 0.45 * worn, 0.0, 1.0);
				vec3 sky2 = heaven2(r, rough);
				col = mix(col, sky2 * (0.42 + 0.72 * dot(c, vec3(0.33))), (0.16 + 0.50 * edge) * mix(1.0, 0.55, worn) * smoothstep(0.0, 0.25, dot(c, vec3(0.33)) + 0.12));
				float hard = rung(pow(nh, mix(120.0, 26.0, worn)), 5.0);
				col = min(col, max(vec3(0.96), shine)) + sun_col * vec3(1.05, 0.95, 0.78) * hard * 0.75 * shade * dark * step(0.02, nl);
				if (night > 0.3) col += vec3(1.0, 0.46, 0.20) * rung(pow(1.0 - max(dot(n, v), 0.0), 2.2) * (1.15 - up), 5.0) * 0.62 * night;      // fires below draw its belly's outline
				col += mix(sky_mid, vec3(0.55, 0.68, 1.0), 0.4) * rung(pow(1.0 - max(dot(n, v), 0.0), 2.6) * up, 5.0) * mix(0.10, 0.42, night);      // the sky its back's
				col += sun_col * vec3(1.0, 0.78, 0.50) * rung(edge * max(1.0 - abs(nl), 0.0) * max(dot(-v, sun_dir) * 0.5 + 0.5, 0.0), 5.0) * 0.55 * shade;      // the sun behind it draws its outline
			} else {
			col = mix(col, heaven(r) * (0.35 + 0.65 * dot(c, vec3(0.33))), (0.05 + 0.40 * edge) * gloss);
			vec3 most = max(vec3(0.96), shine);
			float spot = lavish > 0.5 ? pow(nh, mix(70.0, 24.0, blotch(at * 1.7 + 3.0))) * smoothstep(0.0, 0.2, nl) : step(0.5 + dith * 0.3, pow(nh, 90.0));
			col = min(col, most) + sun_col * (spot * 0.45 + pow(nh, 14.0) * 0.08) * gloss * shade * dark;
			}
		}
	}
#ifdef OPEN
	float blink = slot > 0.5 ? hurt : 0.0;
#else
	float blink = inst.w;
#endif
	col = mix(col, vec3(1.0), blink);
	float far = haze(CAMERA_POSITION_WORLD, wp, t);
	if (thermal > 0.5) {
		if (cut_in) warm += 0.05 + dot(inside_shine, vec3(0.22));
		col = vec3(mix(clamp(warm + blink * 0.5, 0.0, 1.25), 0.20, far * 0.6));
	} else {
		if (next_light > 0.5) col = mix(col, mist_col(-v), rung(clamp(low_mist(CAMERA_POSITION_WORLD, wp, t) * 0.9, 0.0, 0.85), 18.0));
		col = mix(col, haze_col(-v, CAMERA_POSITION_WORLD.y), far);
	}
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
	}
}
