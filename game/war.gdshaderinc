// What the war does to the light and the ground, shared by the land, the machines and the smoke: shadows cast by everything that stands
// or flies (sun_cam.gd), light from the nearest fires and blasts (glow_from), burnt ground, roads and fallen houses, and the thermal camera.
global uniform sampler2D sun_map : filter_nearest, repeat_disable;     // how far down the sun's ray something stands, in 2 m steps + the rest
global uniform vec4 sun_u;               // a place in the world -> across, down and along that picture
global uniform vec4 sun_v;
global uniform vec4 sun_w;
global uniform sampler2D paint_map : filter_linear, repeat_disable;    // red: burnt, green: dirt road
global uniform vec4 paint_at;            // where that lies: west edge, north edge, 1 / its size, on
global uniform sampler2D gone_map : filter_nearest, repeat_enable;     // which houses of the villages have fallen
global uniform vec4 fire_0;              // fires that light up their surroundings: place, reach
global uniform vec4 fire_1;
global uniform vec4 fire_2;
global uniform vec4 fire_3;
global uniform float thermal;            // 1 = the gunner's thermal picture

const float SUN_FAR = 4096.0;

// 1 in the sun, 0 behind something. jag: a little noise, so the edge breaks up into pixels
float cast_sun(vec3 p, float jag) {
	if (sun_w.w < -90000.0) return 1.0;
	vec2 q = vec2(dot(p, sun_u.xyz) + sun_u.w, dot(p, sun_v.xyz) + sun_v.w);
	vec2 e = min(q, 1.0 - q);
	if (min(e.x, e.y) < 0.002) return 1.0;
	float me = dot(p, sun_w.xyz) + sun_w.w;
	vec2 s = textureLod(sun_map, q + jag * 0.6 / 2048.0, 0.0).rg;
	float it = floor(s.r * 2048.0 + 0.5) * 2.0 + s.g * 2.0;
	float k = step(me - 1.6, it);
	return mix(1.0, k, smoothstep(0.002, 0.05, min(e.x, e.y)));
}

vec3 one_fire(vec4 f, vec3 p, vec3 n) {
	if (f.w <= 0.0) return vec3(0.0);
	vec3 d = f.xyz - p;
	float l2 = dot(d, d);
	float k = f.w * f.w / (f.w * f.w + l2 * 3.0);
	float face = max(dot(n, d) / sqrt(l2 + 1.0) * 0.6 + 0.4, 0.0);
	return vec3(1.05, 0.50, 0.17) * k * k * face * 1.9;
}

vec3 fire_glow(vec3 p, vec3 n) {
	return one_fire(fire_0, p, n) + one_fire(fire_1, p, n) + one_fire(fire_2, p, n) + one_fire(fire_3, p, n);
}

vec2 painted(vec2 p) {
	vec2 q = (p - paint_at.xy) * paint_at.z;
	if (paint_at.w < 0.5 || min(min(q.x, q.y), min(1.0 - q.x, 1.0 - q.y)) < 0.0) return vec2(0.0);
	return textureLod(paint_map, q, 0.0).rg;
}
