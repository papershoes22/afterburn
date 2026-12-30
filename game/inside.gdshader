// What one sees where a piece of a plane is missing: the dark hollow of its wing, with ribs in it. The model once more, only its inner sides. (wounds.gd hangs it on, only on a plane that is torn.)
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://wound.gdshaderinc"

global uniform float thermal;

varying vec3 at;
varying vec3 wp;

void vertex() {
	at = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (CAMERA_VISIBLE_LAYERS == 524288u) POSITION = vec4(0.0, 0.0, -2.0, 1.0);
	else POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float e = gone(at);
	if (e > 0.0 || e < -2.2 || COLOR.a < 0.6) discard;
	float rib = step(0.80, fract(at.x * 1.7)) + step(0.86, fract(at.z * 1.1));
	vec3 col = mix(vec3(0.045, 0.040, 0.045), vec3(0.26, 0.24, 0.20), min(rib, 1.0)) * (1.0 + 0.8 * smoothstep(-1.2, 0.0, e));
	float t = distance(CAMERA_POSITION_WORLD, wp);
	col = mix(col, haze_col((wp - CAMERA_POSITION_WORLD) / t, CAMERA_POSITION_WORLD.y), haze(CAMERA_POSITION_WORLD, wp, t));
	ALBEDO = thermal > 0.5 ? vec3(0.5) : pow(col, vec3(2.2));
}
