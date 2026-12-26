// A window in the lettering: whatever lies under it (main.gd: the commander's table) is seen through it.
shader_type canvas_item;
render_mode blend_disabled, unshaded;

void fragment() {
	COLOR = vec4(0.0);
}
