// Rounds on their way: a streak with a white-hot head, always at least a pixel or so wide, however far away. From behind it is a dot.
// The instance's matrix: the head's place (origin), and how far back the streak reaches (z axis). INSTANCE_CUSTOM: how thick (metres),
// at least so many pixels wide, how bright it is for the thermal camera.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, skip_vertex_transform;

#include "res://air.gdshaderinc"

global uniform float thermal;

varying vec2 uvv;                    // across -1..1, along 0 (head) .. 1 (tail)
varying flat vec3 col;
varying flat float far;

void vertex() {
	vec4 h = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec4 e = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz, 1.0);
	uvv = vec2(VERTEX.x * 2.0, VERTEX.y + 0.5);
	col = COLOR.rgb;
	far = haze(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz, length(h.xyz));
	if (h.z > -0.5) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);
	} else {
		if (e.z > -0.5) e = mix(h, e, (h.z + 0.5) / min(h.z - e.z, -0.001));
		float px = 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));       // metres a pixel covers, one metre away
		vec4 p = uvv.y < 0.5 ? h : e;
		float half_w = max(INSTANCE_CUSTOM.x * 0.5, px * abs(p.z) * INSTANCE_CUSTOM.y * 0.5);
		vec2 a = h.xy / -h.z, b = e.xy / -e.z;
		vec2 along = a - b;
		float l = length(along);
		vec2 way = l > px * 0.4 ? along / l : vec2(0.0, 1.0);
		p.xy += vec2(-way.y, way.x) * uvv.x * half_w;
		p.xy += way * (uvv.y < 0.5 ? 1.0 : -1.0) * half_w;
		POSITION = PROJECTION_MATRIX * p;
	}
}

void fragment() {
	float x = abs(uvv.x), y = uvv.y;
	float core = 1.0 - smoothstep(0.25, 1.0, x + y * 0.35);
	float body = (1.0 - x * x) * (1.0 - y) * (1.0 - y * 0.5);
	vec3 c = col * body * 3.4 + mix(col, vec3(1.0, 0.9, 0.7), 0.35) * core * (1.0 - y) * (1.0 - y) * 2.2;
	if (thermal > 0.5) c = vec3(1.0) * (body * 0.7 + core) * 1.1;
	ALBEDO = pow(max(c * (1.0 - far * 0.55), 0.0), vec3(1.6));
}
