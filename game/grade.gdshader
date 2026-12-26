// The last touch on the world's picture, before the cockpit and the lettering: shock waves that bend the air, a little more contrast,
// darker corners, and the grain of the gunner's thermal screen.
shader_type canvas_item;

global uniform float thermal;
global uniform float now_s;
global uniform float next_light;         // (trial: air.gdshaderinc)
global uniform vec3 sun_col;
global uniform float night;

uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 ring_0 = vec4(0.0);       // where on the screen (0..1), how big, how strong
uniform vec4 ring_1 = vec4(0.0);
uniform vec4 ring_2 = vec4(0.0);
uniform float wide = 1.6;              // the picture's width to its height
uniform vec3 shaft = vec3(0.0);        // the sun on the screen, and how strong its beams are (big graphics cards)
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
	if (shaft.z > 0.0 && thermal < 0.5) {                    // beams of light between clouds, smoke and towers
		vec2 px0 = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
		vec2 to = (shaft.xy - uv) / 40.0;
		vec2 p = uv + to * hash(px0);
		float sum = 0.0, w = 1.0;
		for (int i = 0; i < 40; i++) {
			vec3 s = textureLod(picture, clamp(p, 0.0, 1.0), 0.0).rgb;
			sum += smoothstep(0.62, 1.05, dot(s, vec3(0.34, 0.50, 0.16))) * w;
			w *= 0.965;
			p += to;
		}
		c += vec3(1.0, 0.86, 0.62) * sum / 40.0 * shaft.z;
	}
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
		if (next_light > 0.5) {                // the picture as a whole: cold shade, warm light, deep but never black
			float k = smoothstep(0.08, 0.85, l);
			c *= mix(vec3(0.92, 0.97, 1.10), vec3(1.05, 1.005, 0.93), k);
			c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 1.06);
			c = mix(c, c * c * (3.0 - 2.0 * c), 0.20);
			c += vec3(0.010, 0.008, 0.026) * (1.0 - k);
		}
		c = mix(c, c * c * (3.0 - 2.0 * c), 0.12 + 0.12 * grim);
		c *= 1.0 - corner * (0.22 + 0.30 * grim);
	}
	COLOR = vec4(c, 1.0);
}
