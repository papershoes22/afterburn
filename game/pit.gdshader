// A hole in the air: black inside, a burning edge that turns (kit_cuckoo.gd).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, depth_draw_opaque;

uniform float run = 0.0;

void fragment() {
	float edge = 1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float a = atan(NORMAL.y, NORMAL.x);
	float swirl = 0.5 + 0.5 * sin(a * 3.0 + run * 9.0) * sin(a * 7.0 - run * 5.0);
	float k = smoothstep(0.42, 0.98, edge + swirl * 0.12);
	k = floor(k * 5.0 + 0.5) / 5.0;
	ALBEDO = mix(vec3(0.0), mix(vec3(0.55, 0.20, 1.0), vec3(1.0, 0.72, 0.40), k), k) * (1.0 + k);
}
