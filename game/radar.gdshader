// The green map screen: islands around us, our nose always up.
shader_type canvas_item;

global uniform float now_s;
uniform sampler2D world_map : filter_linear, repeat_enable;
uniform vec2 at;
uniform vec2 right;
uniform float reach = 1600.0;
uniform vec2 size = vec2(82.0, 52.0);

void fragment() {
	vec2 q = floor(UV * size) + 0.5 - size * 0.5;
	vec2 m = q * reach / (size.y * 0.5);
	vec2 back = vec2(-right.y, right.x);
	vec2 w = at + right * m.x + back * m.y;
	float h = texture(world_map, w / 32768.0).r;
	vec3 c = vec3(0.02, 0.10, 0.07);
	if (h > 0.0) c = vec3(0.07, 0.36, 0.20);
	if (h > 90.0) c = vec3(0.12, 0.52, 0.28);
	if (h > 260.0) c = vec3(0.22, 0.70, 0.40);
	float r = length(q);
	if (abs(r - size.y * 0.24) < 0.5 || abs(r - size.y * 0.47) < 0.5) c += vec3(0.03, 0.16, 0.09);
	float a = atan(q.x, -q.y) / TAU;
	float s = fract(a - now_s * 0.32);
	c += vec3(0.05, 0.26, 0.13) * pow(1.0 - s, 9.0) * step(r, size.y * 0.5);
	c *= mod(floor(UV.y * size.y), 2.0) < 0.5 ? 0.88 : 1.0;
	COLOR = vec4(c, 1.0);
}
