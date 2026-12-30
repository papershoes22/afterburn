// The air between us and everything: thick near the sea, gone high up. Shared by every shader, so jets fade like the land behind them.
global uniform vec3 sun_dir;
global uniform vec3 sun_col;
global uniform vec3 amb_col;
global uniform vec3 sky_top;
global uniform vec3 sky_mid;
global uniform vec3 sky_hor;
global uniform float fog_len;
global uniform float night;
global uniform float now_s;
global uniform float flash;
global uniform float lavish;             // 1 = a big graphics card (HEAVY)

global uniform vec4 lamp_p;              // under water: his headlights, where they are and how strong (0 = off) ...
global uniform vec4 lamp_w;              // ... which way they shine, and how fast that gets weaker
global uniform vec4 ping_w;              // the sonar: where it called from, and how far its wave has come (0 = there is none)

const float HAZE_H = 2400.0;             // the haze thins out over this height
const float BEND = 1.0 / 5200000.0;      // the world curves away: metres down = distance squared times this

float haze(vec3 o, vec3 p, float t) {
	float a = max(o.y, 0.0), b = max(p.y, 0.0);
	float e = abs(a - b) < 60.0 ? exp(-0.5 * (a + b) / HAZE_H) : HAZE_H * abs(exp(-a / HAZE_H) - exp(-b / HAZE_H)) / abs(a - b);
	return clamp(1.0 - exp(-pow(t * e * 1.12 / fog_len, 1.7)), 0.0, 1.0);
}

// Light in steps, as this game is drawn; on HEAVY it runs smoothly from one to the other.
float band(float x, float n, float d) {
	return lavish > 0.5 ? x : floor(x * n + 0.5 + d) / n;
}

vec3 band3(vec3 x, float n, float d) {
	return lavish > 0.5 ? x : floor(x * n + 0.5 + d) / n;
}

// Refined pixels: clean steps, no dots between them (HEAVY has twice as many). For whatever is lit.
float rung(float x, float n) {
	n *= 1.0 + lavish;
	return floor(clamp(x, 0.0, 1.5) * n + 0.5) / n;
}

// Light on a colour the way it is painted: the shade turns towards blue and violet, the light towards gold, and neither loses its colour.
vec3 painted_light(vec3 a, vec3 around, float k) {
	vec3 cool = around * mix(vec3(0.80, 0.86, 1.08), vec3(0.94, 0.98, 1.04), clamp(k * 1.4, 0.0, 1.0));
	vec3 warm = sun_col * mix(vec3(1.30, 0.86, 0.60), vec3(1.14, 1.05, 0.88), clamp(k * 1.5, 0.0, 1.0)) * k * 1.10;
	vec3 c = a * (cool + warm);
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	c = max(mix(vec3(l), c, mix(1.0, 1.12, clamp(k * 2.0, 0.0, 1.0))), 0.0);
	float most = max(c.r, max(c.g, c.b));                  // the brightest keep their colour: they come close to white, never burn out
	return most > 0.84 ? c * ((0.84 + 0.30 * (1.0 - exp((0.84 - most) * 1.6))) / most) : c;
}

// His headlights on whatever is down there.
float lamp_on(vec3 p, vec3 n) {
	vec3 to = p - lamp_p.xyz;
	float l = length(to);
	float k = smoothstep(0.78, 0.95, dot(to / max(l, 0.1), lamp_w.xyz)) * exp(-l * lamp_w.w) * smoothstep(3.0, 14.0, l) * max(dot(n, -lamp_w.xyz) + 0.30, 0.0) * lamp_p.w;
	float flood = smoothstep(-0.10, 0.85, dot(to / max(l, 0.1), lamp_w.xyz)) * exp(-l * lamp_w.w * 2.6) * smoothstep(2.0, 10.0, l) * (dot(n, -to / max(l, 0.1)) * 0.5 + 0.5) * lamp_p.w * 0.34;
	return 1.0 - exp(-(k + flood) * 1.5);                  // (close by it is bright, never blinding)
}

// The light of something down there: a lure, a vent, the shock (Fx.light: the part of w behind the point says which colour).
vec3 sea_light(vec4 f, vec3 p, vec3 n) {
	float r = floor(f.w);
	if (r <= 0.0) return vec3(0.0);
	float h = fract(f.w);
	vec3 c = h < 0.2 ? vec3(1.20, 0.48, 0.16) : (h < 0.45 ? vec3(0.34, 1.05, 0.74) : (h < 0.7 ? vec3(0.36, 0.66, 1.30) : vec3(1.0, 0.96, 0.80)));
	vec3 d = f.xyz - p;
	float l2 = dot(d, d), k = r * r / (r * r + l2 * 3.0);
	return c * k * k * max(dot(n, d) / sqrt(l2 + 1.0) * 0.6 + 0.4, 0.0) * 1.7;
}

// The sonar's wave: a bright line where it is now, and behind it everything it has touched glows for a while.
float ping_on(vec3 p) {
	float back = ping_w.w - distance(p, ping_w.xyz);
	return back < 0.0 ? 0.0 : (exp(-back / 170.0) * 0.55 + 0.95 * exp(-back / 8.0)) * exp(-ping_w.w / 700.0);
}

// The thin mist that lies over water and in valleys: how much of it is between here and there.
float low_mist(vec3 o, vec3 p, float t) {
	const float H = 85.0;
	float a = max(o.y, 0.0), b = max(p.y, 0.0);
	float e = abs(a - b) < 6.0 ? exp(-0.5 * (a + b) / H) : H * abs(exp(-a / H) - exp(-b / H)) / abs(a - b);
	return 1.0 - exp(-max(t - 260.0, 0.0) * e / (fog_len * (0.52 - 0.22 * night)));
}

vec3 mist_col(vec3 d) {
	float g = pow(max(dot(normalize(vec3(d.x, 0.05, d.z)), sun_dir), 0.0), 3.0);
	return mix(mix(sky_mid, sky_hor, 0.70) * 0.98, sky_hor * 0.62 + sun_col * vec3(0.72, 0.58, 0.40), g * (1.0 - night * 0.8));
}

// A burning city lights the night from below (World.DAYS: its horizon is red). 0 on any other night.
float city_burns() {
	return night * clamp((sky_hor.r - sky_hor.b) * 3.3, 0.0, 1.0);
}

// 0 at the sea, 1 at the edge of space
float height_k(float y) {
	return smoothstep(3500.0, 26000.0, y);
}

vec3 haze_col(vec3 d, float y) {
	vec3 hz = normalize(vec3(d.x, 0.012, d.z));
	float g = pow(max(dot(hz, sun_dir), 0.0), 6.0);
	vec3 c = sky_hor + sun_col * (lavish > 0.5 ? g : floor(g * 8.0) / 8.0) * 0.18 * (1.0 - night * 0.75);
	return mix(c, mix(sky_mid, sky_top, 0.25), smoothstep(2500.0, 14000.0, y) * smoothstep(0.02, 0.45, -d.y) * 0.75);
}
