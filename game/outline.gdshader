// A dark edge one pixel wide, whatever the distance: the model again, inside out, pushed outwards on the screen. (Not on HEAVY.)
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://walk.gdshaderinc"
#include "res://wound.gdshaderinc"

global uniform float thermal;

uniform vec3 ink = vec3(0.045, 0.04, 0.07);
uniform float wide = 1.0;
uniform float reach = 1.0;          // big things keep their edge further out

uniform vec4 cut = vec4(0.0);

#ifdef OPEN
// No edges round rooms that are gone (toon.gdshader explains OPEN).
global uniform sampler2DArray rooms_map : filter_nearest, repeat_disable;
uniform vec3 grid_lo = vec3(0.0);
uniform vec3 grid_cell = vec3(1.0);
uniform vec3 grid_n = vec3(0.0);
uniform float slot = 0.0;
varying flat float which;
varying vec3 on;
#endif

varying vec3 wp;
varying vec3 at;

void vertex() {
	VERTEX = walked(VERTEX);
	at = VERTEX;
#ifdef OPEN
	which = slot > 0.5 ? slot : INSTANCE_CUSTOM.w;
	on = NORMAL;
#endif
	vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = mat3(PROJECTION_MATRIX) * (MODELVIEW_NORMAL_MATRIX * TANGENT.xyz);
	vec2 d = n.xy * VIEWPORT_SIZE;
	float l = length(d);
	float far = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz) / max(length(MODEL_MATRIX[0].xyz), 0.01);
	if (l > 0.0001) c.xy += d / l * wide * (1.0 - smoothstep(170.0 * reach, 420.0 * reach, far)) * 2.0 / VIEWPORT_SIZE * c.w;
	c.z -= 0.00002 * c.w;
	if (CAMERA_VISIBLE_LAYERS == 524288u || lavish > 0.5) c = vec4(0.0, 0.0, -2.0, 1.0);      // nothing for the sun's camera
	POSITION = c;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (cut.w > 0.5 || thermal > 0.5) discard;
	if (lost_w.w > 0.5 && gone(at) > -0.12) discard;
#ifdef OPEN
	if (which > 0.5 && at.y > grid_lo.y + 0.25) {
		int s = int(which) - 1;
		ivec3 c = ivec3(clamp(floor((at - on * 0.3 - grid_lo) / grid_cell), vec3(0.0), grid_n - 1.0));
		int k = (s & 65535) + c.x + int(grid_n.x) * (c.z + int(grid_n.z) * c.y);
		float r = texelFetch(rooms_map, ivec3(k & 255, k >> 8, s >> 16), 0).r;
		if (r < 0.60 && (r < 0.003 || r > 0.0055)) discard;
	}
#endif
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 col = mix(ink, haze_col((wp - CAMERA_POSITION_WORLD) / t, CAMERA_POSITION_WORLD.y), haze(CAMERA_POSITION_WORLD, wp, t));
	ALBEDO = pow(col, vec3(2.2));
}
