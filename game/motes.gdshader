// What drifts in the water (kit_dipper.gd): a box of small specks round the eye. Each stands still in the world; the ones left behind come round to the other side of the box.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;

#include "res://air.gdshaderinc"

const float BOX = 90.0;

varying float pale;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz + vec3(0.0, -0.35, 0.12) * now_s;
	vec3 q = mod(at - CAMERA_POSITION_WORLD + BOX * 0.5, BOX) - BOX * 0.5;
	float t = length(q);
	pale = smoothstep(2.0, 7.0, t) * (1.0 - smoothstep(BOX * 0.34, BOX * 0.5, t)) * step(q.y + CAMERA_POSITION_WORLD.y, -0.5);
	vec3 v = (VIEW_MATRIX * vec4(q + CAMERA_POSITION_WORLD, 1.0)).xyz;
	float big = 0.16 + 0.0030 * t;
	POSITION = PROJECTION_MATRIX * vec4(v + vec3(VERTEX.xy * big, 0.0), 1.0);
}

void fragment() {
	ALBEDO = pow(min(sky_hor * 2.2 + vec3(0.10, 0.13, 0.14), vec3(1.0)), vec3(2.2));
	ALPHA = pale * 0.9;
}
