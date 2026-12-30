// A shoal: two hundred small fish that go round and round each other (beasts.gd). Where each one is, is worked out here: nobody has to move them.
// INSTANCE_CUSTOM: where on its round, how far out (0 .. 1), how high (-1 .. 1), how quick.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform float wide = 16.0;
uniform float tall = 7.0;
uniform vec3 fear = vec3(0.0);                 // where he is, from the middle of the shoal
uniform float big = 1.0;

varying vec3 wp;
varying vec3 wn;
varying flat float luck;

vec3 place(vec4 q, float t) {
	float a = q.x * 6.2832 + t * (0.35 + 0.30 * q.w) * (1.25 - q.y * 0.5);
	float r = wide * (0.25 + 0.75 * q.y) * (1.0 + 0.16 * sin(a * 3.0 + t * 0.7));
	vec3 p = vec3(cos(a) * r, q.z * tall * (1.1 - q.y * 0.6) + 1.6 * sin(a * 2.0 + t * 0.9 + q.w * 6.0), sin(a) * r);
	vec3 off = p - fear;                           // they part before him, and close again behind
	float l = length(off);
	return p + off / max(l, 0.5) * 17.0 * exp(-l * l / 420.0);
}

void vertex() {
	luck = INSTANCE_CUSTOM.w;
	float t = now_s;
	vec3 p = place(INSTANCE_CUSTOM, t), soon = place(INSTANCE_CUSTOM, t + 0.08);
	vec3 on = normalize(soon - p + vec3(1e-5));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), -on));
	vec3 up = cross(-on, side);
	vec3 v = VERTEX;
	v.x += sin(now_s * (13.0 + 5.0 * luck) + luck * 50.0 + v.z * 4.5) * 0.10 * smoothstep(0.1, 1.0, v.z);
	v *= big * (0.75 + 0.5 * fract(luck * 7.0));
	VERTEX = p + side * v.x + up * v.y - on * v.z;
	wn = normalize(side * NORMAL.x + up * NORMAL.y - on * NORMAL.z);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? wn : -wn);
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 v = (CAMERA_POSITION_WORLD - wp) / t;
	vec3 c = COLOR.rgb;
	float up = n.y * 0.5 + 0.5;
	vec3 col = c * (amb_col * mix(0.55, 1.15, up) + sun_col * rung(max(dot(n, sun_dir), 0.0), 4.0) * 1.1);
	col += (sun_col + amb_col * 0.6) * step(0.93, dot(reflect(-v, n), normalize(sun_dir + vec3(0.0, 0.4, 0.0)))) * 0.9;      // a side that flashes as it turns
	if (lamp_p.w > 0.0) col += c * rung(lamp_on(wp, n) + 0.4 * lamp_on(wp, -lamp_w.xyz), 6.0) * 1.0;
	if (ping_w.w > 0.0) col += vec3(1.0, 0.40, 0.16) * ping_on(wp) * 0.7;
	col = mix(col, haze_col(-v, CAMERA_POSITION_WORLD.y), haze(CAMERA_POSITION_WORLD, wp, t));
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
