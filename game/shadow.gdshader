// The jet's shadow: its own model pressed flat along the sun's rays.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://air.gdshaderinc"

uniform float ground = 0.0;
uniform vec3 ink = vec3(0.04, 0.15, 0.40);

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 s = normalize(vec3(sun_dir.x, max(sun_dir.y, 0.55), sun_dir.z));
	w -= s * (w.y - ground) / s.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	ALBEDO = pow(ink, vec3(2.2));
}
