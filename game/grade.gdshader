// The last touch on the world's picture, before the cockpit and the lettering: shock waves that bend the air, a little more contrast,
// darker corners, and the grain of the gunner's thermal screen.
shader_type canvas_item;

global uniform float thermal;
global uniform float now_s;

uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 ring_0 = vec4(0.0);       // where on the screen (0..1), how big, how strong
uniform vec4 ring_1 = vec4(0.0);
uniform vec4 ring_2 = vec4(0.0);
uniform float wide = 1.6;              // the picture's width to its height
uniform float grim = 0.0;              // the war's own light: less colour, warmer lights, colder shadows

vec2 bend(vec2 uv, vec4 r) {
	if (r.w <= 0.0) return vec2(0.0);
	vec2 d = (uv - r.xy) * vec2(wide, 1.0);
	float l = length(d);
	float k = 1.0 - smoothstep(0.0, r.z * 0.22 + 0.01, abs(l - r.z));
	return -d / max(l, 0.001) * k * r.w / vec2(wide, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV + bend(SCREEN_UV, ring_0) + bend(SCREEN_UV, ring_1) + bend(SCREEN_UV, ring_2);
	vec3 c = textureLod(picture, clamp(uv, 0.0, 1.0), 0.0).rgb;
	vec2 q = SCREEN_UV - 0.5;
	float corner = dot(q, q);
	if (thermal > 0.5) {
		vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
		float g = c.g + (hash(px + floor(now_s * 24.0) * 7.0) - 0.5) * 0.055;
		g = clamp((g - 0.08) * 1.22, 0.0, 1.0) * (1.0 - corner * 0.70);
		c = vec3(0.93, 1.0, 0.95) * g;
	} else {
		float l = dot(c, vec3(0.30, 0.59, 0.11));
		c = mix(c, vec3(l), 0.22 * grim);
		c *= mix(vec3(1.0), mix(vec3(0.94, 0.98, 1.06), vec3(1.07, 1.0, 0.90), smoothstep(0.15, 0.75, l)), grim);
		c = mix(c, c * c * (3.0 - 2.0 * c), 0.12 + 0.12 * grim);
		c *= 1.0 - corner * (0.22 + 0.30 * grim);
	}
	COLOR = vec4(c, 1.0);
}
