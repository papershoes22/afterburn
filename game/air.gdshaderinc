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
