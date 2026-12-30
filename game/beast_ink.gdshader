// The dark edge of what lives in the sea, one pixel wide: like outline.gdshader, but bent like the beast itself. (Not on HEAVY.)
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"
#include "res://beast.gdshaderinc"

uniform vec3 ink = vec3(0.020, 0.022, 0.040);
uniform float plain = 0.0;

varying vec3 wp;

void vertex() {
	vec3 v = VERTEX, n = TANGENT.xyz;
	bend(v, n, INSTANCE_CUSTOM.x);
	vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(v, 1.0);
	vec3 q = mat3(PROJECTION_MATRIX) * (MODELVIEW_NORMAL_MATRIX * n);
	vec2 d = q.xy * VIEWPORT_SIZE;
	float l = length(d);
	if (l > 0.0001) c.xy += d / l * 2.0 / VIEWPORT_SIZE * c.w * (1.0 - smoothstep(180.0, 320.0, c.w));
	c.z -= 0.00002 * c.w;
	if (lavish > 0.5) c = vec4(0.0, 0.0, -2.0, 1.0);
	POSITION = c;
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
	float t = distance(CAMERA_POSITION_WORLD, wp);
	vec3 col = mix(ink, haze_col((wp - CAMERA_POSITION_WORLD) / t, CAMERA_POSITION_WORLD.y), haze(CAMERA_POSITION_WORLD, wp, t) * (1.0 - plain));
	ALBEDO = pow(col, vec3(2.2));
}
