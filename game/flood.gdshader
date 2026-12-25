// The water that comes down the valley when the dam has gone (flood.gd): flat where nothing has happened yet, a steep brown front, and the
// river behind it that slowly falls. UV.x = across the valley (-1 .. 1), UV.y = metres down it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://war.gdshaderinc"

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float front = 0.0;
uniform float crest = 15.0;
uniform float run = 4.5;
uniform float low = 0.0;               // 1 = it has run off

varying vec3 wp;
varying float past;                    // metres behind the front
varying float across;

void vertex() {
	across = UV.x;
	float ragged = 16.0 * sin(UV.x * 7.0 + front * 0.02) + 9.0 * sin(UV.x * 17.0 - front * 0.05) - 60.0 * UV.x * UV.x;
	past = front + ragged - UV.y;
	float up = smoothstep(0.0, 34.0, past) * mix(run, crest, exp(-max(past - 34.0, 0.0) / 420.0));
	up += 1.1 * sin(UV.y * 0.11 - now_s * 3.1 + UV.x * 5.0) * smoothstep(20.0, 60.0, past);
	VERTEX.y += past <= 0.0 ? -30.0 : up * (1.0 - low * 1.3) - low * 6.0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (past <= 0.5) discard;
	vec4 n1 = texture(noise_map, vec2(wp.x, wp.z) / 170.0 + vec2(0.0, -now_s * 0.05));
	vec4 n2 = texture(noise_map, vec2(wp.z, wp.x) / 61.0 + vec2(now_s * 0.09, 0.0));
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 d = (wp - CAMERA_POSITION_WORLD) / t;
	vec3 mud = mix(vec3(0.19, 0.145, 0.095), vec3(0.33, 0.27, 0.185), floor(n1.r * 5.0 + 0.5) / 5.0);
	float fr = 0.05 + 0.6 * pow(1.0 - abs(d.y), 4.0);
	vec3 col = mix(mud, sky_mid, fr * 0.5);
	float white = smoothstep(70.0, 8.0, past) * 0.9 + 0.35 * smoothstep(500.0, 60.0, past);
	if (n1.g * 0.45 + n2.r * 0.55 < 0.13 + 0.62 * white) col = vec3(0.86, 0.86, 0.80);
	float sun = cast_sun(wp + vec3(0.0, 0.4, 0.0), 0.0);
	col = col * (amb_col + sun_col * (0.25 + 0.55 * sun)) + col * fire_glow(wp, vec3(0.0, 1.0, 0.0));
	float veil = haze(CAMERA_POSITION_WORLD, wp, t);
	if (thermal > 0.5) col = vec3(mix(0.08, 0.20, veil * 0.6));
	else col = mix(col, haze_col(d, CAMERA_POSITION_WORLD.y) + flash * 0.4, veil);
	ALBEDO = col;
}
