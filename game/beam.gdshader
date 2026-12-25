// A searchlight: brighter near the lamp and along the middle, gone at the end.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;

varying vec3 wn;
varying vec3 wp;
varying float along;

void vertex() {
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	along = VERTEX.y / 1500.0 + 0.5;
}

void fragment() {
	float face = abs(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp)));
	ivec2 p = ivec2(FRAGCOORD.xy) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float d = (float(m[p.y * 4 + p.x]) + 0.5) / 16.0;
	float k = face * face * pow(1.0 - along, 1.6) * 0.34;
	ALBEDO = vec3(0.75, 0.85, 1.0);
	ALPHA = floor(k * 9.0 + d) / 9.0;
}
