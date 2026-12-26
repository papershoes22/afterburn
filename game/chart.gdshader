// The island war's map: the whole world from straight above, north up, in the game's own pixels. warmap.gd draws what stands on it.
shader_type canvas_item;

uniform sampler2D world_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_enable;
uniform vec2 mid;                 // the place in the middle (metres)
uniform float per = 157.0;        // metres for one pixel
uniform float fine = 0.0;         // 1 = one island from close up (fort_map.gd)
uniform vec2 size = vec2(224.0, 224.0);
uniform vec2 corner = vec2(1656.0, -3904.0);      // where the islands' quarter begins (World.LEFT, World.TOP)

const float W = 32768.0;

float high(vec2 p) {
	return textureLod(world_map, p / W, fine > 0.5 ? 0.6 : 2.6).r;
}

// The same sums as World.climate: x = the desert, y = the frozen north, z = the jungle.
vec3 climate(vec2 p) {
	float a = mod(p.x - corner.x, W) - W * 0.5 + 260.0 * sin(p.y * TAU * 7.0 / W + 1.0) + 120.0 * sin(p.y * TAU * 23.0 / W);
	float b = mod(p.y - corner.y, W) - W * 0.5 + 260.0 * sin(p.x * TAU * 6.0 / W + 2.0) + 120.0 * sin(p.x * TAU * 19.0 / W);
	float i = smoothstep(900.0, 2300.0, min(a, W * 0.5 - a));
	float j = smoothstep(900.0, 2300.0, min(b, W * 0.5 - b));
	return vec3(i * (1.0 - j), (1.0 - i) * j, i * j);
}

void fragment() {
	vec2 q = floor(UV * size);
	vec2 p = mid + (q + 0.5 - size * 0.5) * per;
	float h = high(p);
	float odd = mod(q.x + q.y, 2.0);
	vec3 c;
	if (h > 1.0) {
		vec3 k = climate(p);
		vec3 low = vec3(0.35, 0.47, 0.24) * (1.0 - k.x - k.y - k.z) + vec3(0.74, 0.58, 0.34) * k.x + vec3(0.74, 0.80, 0.86) * k.y + vec3(0.17, 0.38, 0.21) * k.z;
		vec3 up = vec3(0.50, 0.48, 0.38) * (1.0 - k.x - k.y - k.z) + vec3(0.60, 0.40, 0.25) * k.x + vec3(0.93, 0.95, 0.98) * k.y + vec3(0.30, 0.44, 0.27) * k.z;
		c = mix(low, up, floor(smoothstep(40.0, 420.0, h + odd * 26.0) * 4.0) / 4.0);
		if (textureLod(cover_map, p / W, fine > 0.5 ? 0.0 : 4.0).r > 0.42) c *= 0.80;
		float s = (h - high(p + vec2(-per, -per))) / per;      // the light comes from the north-west
		c *= 1.0 + clamp(floor(s * 7.0 + 0.5) * 0.16, -0.34, 0.26);
		if (min(min(high(p + vec2(per, 0.0)), high(p - vec2(per, 0.0))), min(high(p + vec2(0.0, per)), high(p - vec2(0.0, per)))) <= 1.0) c = mix(c, vec3(0.88, 0.80, 0.60), 0.62);
	} else {
		c = vec3(0.045, 0.105, 0.180);
		if (h > -46.0 - odd * 12.0) c = vec3(0.060, 0.150, 0.235);
		if (h > -22.0) c = vec3(0.085, 0.215, 0.300);
		vec2 g = abs(mod(p - mid + 2048.0, 4096.0) - 2048.0);
		if (min(g.x, g.y) < per * 0.5) c += vec3(0.020, 0.032, 0.042);
	}
	COLOR = vec4(c * 0.86, 1.0);
}
