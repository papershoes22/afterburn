// A building on the commander's table (table.gd): a block with a bright roof and two darker sides, and a dark edge.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.9, 0.86, 0.7);

varying vec3 n;

void vertex() {
	n = NORMAL;
}

void fragment() {
	float edge = min(min(UV.x * 3.0 - floor(UV.x * 3.0), 1.0 - fract(UV.x * 3.0)), min(UV.y * 2.0 - floor(UV.y * 2.0), 1.0 - fract(UV.y * 2.0)));
	ALBEDO = tint * (n.y > 0.5 ? 1.0 : (abs(n.x) > 0.5 ? 0.42 : 0.62)) * (edge < 0.05 ? 0.35 : 1.0);
}
