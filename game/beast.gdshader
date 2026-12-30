// What lives in the sea (beast.gd, beasts.gd). Skin, not metal: the day's light while there is any, his lamps, the sonar, and whatever of it glows by itself.
// COLOR.a: 1 skin, .5 an eye (wet: it throws the lamp back), 0 it glows.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://beast.gdshaderinc"

global uniform vec4 fire_0;                    // lights down there (Fx.light, sea_light)
global uniform vec4 fire_1;
global uniform vec4 fire_2;
global uniform vec4 fire_3;
uniform float glow = 1.0;
uniform float lit = 0.05;                       // so much of it one sees without any light: it glows from inside while it attacks
uniform float hurt = 0.0;                      // white blink when hit
uniform float stun = 0.0;                      // the shock runs over it
uniform vec3 tint = vec3(1.0);
uniform float heat = 0.35;
uniform float plain = 0.0;                     // 1 = in the hall of the log: an even light, no water
global uniform float thermal;

varying vec3 at;
varying vec3 wn;
varying vec3 wp;
varying flat float luck;

void vertex() {
	luck = INSTANCE_CUSTOM.x;
	at = VERTEX;
	vec3 v = VERTEX, n = NORMAL;
	bend(v, n, luck);
	VERTEX = v;
	NORMAL = n;
	wn = normalize(mat3(MODEL_MATRIX) * n);
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb * tint;
	float a = COLOR.a;
	vec3 n = normalize(wn);
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 v = (CAMERA_POSITION_WORLD - wp) / t;
	vec3 col;
	float shines = 0.0;
	float called = ping_w.w > 0.0 ? ping_on(wp) : 0.0;
	if (a < 0.2) {
		float beat_k = 0.78 + 0.22 * sin(now_s * 1.9 + at.z * 0.35 + luck * 30.0);
		col = c * glow * beat_k * (1.0 + 0.8 * called);
		shines = 0.72;
	} else {
		float up = n.y * 0.5 + 0.5;
		float k = rung(smoothstep(-0.10, 0.95, dot(n, sun_dir)), 7.0);
		vec3 around = amb_col * mix(0.42, 1.15, rung(up, 6.0));
		col = painted_light(c, around, k * (1.0 - plain) + plain * rung(max(dot(n, normalize(vec3(0.4, 0.7, 0.5))), 0.0), 7.0));
		if (plain > 0.5) col = c * (0.34 + 0.86 * rung(max(dot(n, normalize(v + vec3(0.3, 0.8, 0.0))), 0.0), 7.0));
		float edge = pow(1.0 - max(dot(n, v), 0.0), 3.0);
		col += (sky_hor * 1.9 + vec3(0.012, 0.020, 0.028)) * rung(edge, 6.0) * (1.0 - plain);                // the water behind it draws its outline
		col += c * lit + c * band3(sea_light(fire_0, wp, n) + sea_light(fire_1, wp, n) + sea_light(fire_2, wp, n) + sea_light(fire_3, wp, n), 9.0, 0.0) * (1.0 - plain);
		if (lamp_p.w > 0.0) {
			float l = lamp_on(wp, n);
			col += c * vec3(1.0, 0.98, 0.86) * rung(l, 9.0) * 1.15;
			vec3 h = normalize(v - lamp_w.xyz);
			col += vec3(0.9, 0.95, 0.9) * rung(pow(max(dot(n, h), 0.0), 34.0), 4.0) * l * 0.40;      // wet
			if (a < 0.6) col += c * lamp_on(wp, -lamp_w.xyz) * 0.8;
		}
		if (a < 0.6) col += c * (0.16 + 0.10 * plain) * glow;
		col += vec3(1.00, 0.40, 0.16) * rung(called * (0.35 + 0.65 * max(dot(n, v), 0.0)), 8.0) * 0.95;       // what lives comes back orange
		if (stun > 0.0) {
			float zap = abs(sin(at.z * 0.9 + now_s * 31.0) * sin(at.x * 2.3 - now_s * 23.0 + at.y * 1.7));
			col += vec3(0.55, 0.85, 1.4) * smoothstep(0.86, 0.97, zap) * stun * 1.4;
		}
	}
	col = mix(col, vec3(1.0), hurt);
	float far = haze(CAMERA_POSITION_WORLD, wp, t) * (1.0 - plain);
	if (thermal > 0.5) col = vec3(mix(heat, 0.20, far * 0.6));
	else col = mix(col, haze_col(-v, CAMERA_POSITION_WORLD.y), far * (1.0 - shines));
	ALBEDO = pow(max(col, 0.0), vec3(2.2));
}
