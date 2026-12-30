// A ray of light from one place to another: a white core in a glowing sheath, always at least some pixels wide, however far away (ray.gd).
// The mesh's matrix: where it begins (origin) and how far it reaches (z axis).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, skip_vertex_transform;

#include "res://air.gdshaderinc"

global uniform float thermal;
uniform vec3 tint = vec3(0.25, 1.0, 0.85);
uniform float wide = 1.2;            // metres, the whole sheath
uniform float least = 5.0;           // pixels
uniform float power = 1.0;           // 0..1, more = brighter
uniform float run = 0.0;             // seconds: what runs along it
uniform float reach = 1000.0;        // metres, so that this runs equally fast at any length

varying vec2 uvv;                    // across -1..1, along 0 (where it begins) .. 1
varying flat float far;

void vertex() {
	vec4 h = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec4 e = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz, 1.0);
	uvv = vec2(VERTEX.x * 2.0, VERTEX.y + 0.5);
	float k = uvv.y;
	far = haze(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * 0.5, length((h.xyz + e.xyz) * 0.5)) * 0.6;
	const float NEAR = -0.6;
	if (h.z > NEAR && e.z > NEAR) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);
	} else {
		float t0 = h.z > NEAR ? (h.z - NEAR) / (h.z - e.z) : 0.0;      // (what lies behind the eye is cut off)
		float t1 = e.z > NEAR ? (h.z - NEAR) / (h.z - e.z) : 1.0;
		vec4 a = mix(h, e, t0), b = mix(h, e, t1);
		k = mix(t0, t1, uvv.y);
		float px = 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));       // metres a pixel covers, one metre away
		vec4 p = uvv.y < 0.5 ? a : b;
		float half_w = max(wide * 0.5, px * abs(p.z) * least * 0.5);
		vec2 way = a.xy / -a.z - b.xy / -b.z;
		float l = length(way);
		way = l > px * 0.4 ? way / l : vec2(0.0, 1.0);
		p.xy += vec2(-way.y, way.x) * uvv.x * half_w;
		p.xy += way * (uvv.y < 0.5 ? 1.0 : -1.0) * half_w * 0.5;
		POSITION = PROJECTION_MATRIX * p;
	}
	uvv.y = k;
}

void fragment() {
	float x = abs(uvv.x);
	float m = uvv.y * reach;
	float beat = 0.86 + 0.14 * sin(m * 0.11 - run * 46.0) * sin(m * 0.037 - run * 17.0);
	float core = 1.0 - smoothstep(0.16, 0.34, x);
	float inner = (1.0 - smoothstep(0.30, 0.62, x)) * 0.75;
	float glow = pow(max(1.0 - x, 0.0), 2.2) * 0.55;
	float ends = smoothstep(0.0, 6.0, m) * 0.5 + 0.5;
	vec3 c = vec3(1.0, 1.0, 0.96) * core * 1.5 + tint * (inner + glow) * beat * 1.6;
	if (thermal > 0.5) c = vec3(1.0) * (core + inner);
	ALBEDO = c * power * ends * (1.0 - far);
}
