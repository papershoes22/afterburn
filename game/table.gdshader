// The commander's table (table.gd): one island as a model out of the game's own heights. Height in colours and lines, light from the north-north-west
// (it reads best from there: from below, mountains turn into holes), woods as trees, and what the guns see and don't see.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D world_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D fans : filter_linear, repeat_disable;       // what each gun sees: one block of rows for each gun, a row for each direction, outwards
uniform sampler2D no_go : filter_nearest, repeat_disable;     // where what he holds in his hand can't stand
uniform vec2 mid;                 // the island's middle, in the world
uniform float tall = 1.0;         // so many times as high as it is
uniform float top = 500.0;        // its highest place
uniform float lines = 40.0;       // metres between two lines
uniform float low = -90.0;        // the model's foot
uniform vec3 ramp[6];             // the colours of the heights, from the sea to the top (Table.RAMPS)
uniform vec3 land_kind;           // World.climate
uniform vec3 light = vec3(-0.36, 0.80, -0.87);      // where it comes from: over the reader's left shoulder, however the table is turned
uniform float strip = 1.0;        // its runway: 1 = whole, 0 = broken
uniform vec4 guns[17];            // east, south, reach, 1 = its water, 2 = its air; the last one is in his hand
uniform int many = 0;
uniform bool in_hand = false;
uniform bool enemy = false;
uniform bool stops = false;       // show no_go
uniform float no_go_wide = 1560.0;
uniform float cross_from = 0.7854;     // guns this far apart (seen from the target) hit two sides of it: crossfire

const float W = 32768.0;
const float RAYS = 180.0;
const float ROWS = 182.0;         // (one more on each side, so that north meets north)
const float BLOCKS = 17.0;

varying vec2 at;
varying float wall;

float high(vec2 p, float lod) { return textureLod(world_map, (p + mid) / W, lod).r; }
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	at = VERTEX.xz;
	wall = UV2.x;
	VERTEX.y = UV2.x > 0.5 && UV2.y > 0.5 ? low : max(high(at, 0.0), 0.0) * tall;
}

// From dark valleys to bright tops, a step for each line. k = 0 at the sea, 1 at the top.
vec3 tint(float k) {
	float f = clamp(k, 0.0, 1.0) * 5.0;
	int i = int(min(floor(f), 4.0));
	return mix(ramp[i], ramp[i + 1], f - float(i));
}

float hatch(vec2 p, float wide, float share) { return step(1.0 - share, fract((p.x + p.y) / wide)); }

void fragment() {
	float px = max(length(fwidth(at)) * 0.7, 0.5);         // metres for one pixel of this picture
	float h = high(at, 0.0);
	vec3 c;
	if (wall > 0.5) {
		c = mix(vec3(0.10, 0.11, 0.15), vec3(0.17, 0.17, 0.21), step(0.5, fract(-low / 14.0)));
		ALBEDO = lin(c);
	} else {
		if (h > 0.5) {
			float e = max(px, 5.0);
			vec2 g = vec2(high(at + vec2(e, 0.0), 0.0) - high(at - vec2(e, 0.0), 0.0), high(at + vec2(0.0, e), 0.0) - high(at - vec2(0.0, e), 0.0)) / (2.0 * e);
			float up = clamp(240.0 / max(top, 60.0), 0.9, 4.0) * 1.5;      // (a flat island needs steeper light)
			vec3 n = normalize(vec3(-g.x * up, 1.0, -g.y * up));
			vec3 sun = normalize(light);
			vec3 beside = normalize(vec3(light.x * 0.5 + light.z * 0.87, light.y, light.z * 0.5 - light.x * 0.87));
			float lit = mix(dot(n, sun), dot(n, beside), 0.24) / sun.y;
			// what stands between here and the light
			float dark = 0.0;
			vec2 to = normalize(light.xz);
			for (int i = 1; i < 15; i++) {
				float d = float(i) * float(i) * 3.2 + 6.0;
				dark = max(dark, (high(at + to * d, 1.0) - h) * up / d - 0.62);
			}
			float round_it = h - high(at, 5.0);                  // above or below the land around it: ridges bright, valleys deep
			float band = floor(h / lines) * lines + lines * 0.5;
			c = tint(band / top);
			float shade = clamp(lit, 0.0, 1.45);
			shade = shade < 1.0 ? 0.40 + 0.60 * shade : shade;
			c *= shade * (1.0 - 0.26 * smoothstep(0.0, 0.35, dark));
			c = mix(c, c * vec3(0.80, 0.92, 1.22), clamp(1.0 - shade, 0.0, 0.6));      // (shade is blue: the sky lights it)
			c *= 1.0 + clamp(round_it / max(top, 60.0) * 1.9, -0.20, 0.16);
			// woods: single trees with a lit and a dark side
			float dens = textureLod(cover_map, (at + mid) / W, 0.0).r;
			if (dens > 0.42) {
				vec3 leaf = mix(mix(vec3(0.15, 0.30, 0.15), vec3(0.23, 0.33, 0.40), land_kind.y), vec3(0.36, 0.34, 0.17), land_kind.x) * clamp(shade, 0.62, 1.2);
				c = mix(c, leaf, 0.62);
				vec2 q = at / 27.0;                              // crowns, each in its own place and of its own size
				for (int k = 0; k < 4; k++) {
					vec2 cell = floor(q - 0.5) + vec2(float(k % 2), float(k / 2));
					float r0 = rnd(cell);
					vec2 o = q - (cell + 0.5 + 0.55 * vec2(r0 - 0.5, rnd(cell + 7.3) - 0.5));
					float r = length(o) / (0.34 + 0.20 * r0);
					if (r < 1.0) c = leaf * (0.86 + 0.75 * clamp(dot(o / 0.4, normalize(light.xz)), -0.55, 0.7));
					else if (r < 1.35 && dot(o, light.xz) < 0.0) c *= 0.80;
				}
			}
			// lines of the same height: a thin one for each step, a strong one for each fifth
			float w = max(length(vec2(dFdx(h), dFdy(h))), 0.02);
			float l = abs(fract(h / lines + 0.5) - 0.5) * lines / w;
			float five = abs(fract(h / (lines * 5.0) + 0.5) - 0.5) * lines * 5.0 / w;
			if (h > lines * 0.5) {
				c = mix(c, vec3(0.20, 0.12, 0.06), 0.50 * (1.0 - smoothstep(0.35, 0.95, l)));
				c = mix(c, vec3(0.16, 0.09, 0.04), 0.72 * (1.0 - smoothstep(0.8, 1.5, five)));
			}
			float shore = min(min(high(at + vec2(px * 1.6, 0.0), 0.0), high(at - vec2(px * 1.6, 0.0), 0.0)), min(high(at + vec2(0.0, px * 1.6), 0.0), high(at - vec2(0.0, px * 1.6), 0.0)));
			if (shore <= 0.5) c = mix(c, vec3(0.96, 0.90, 0.72), 0.75);
		} else {
			c = mix(vec3(0.17, 0.36, 0.47), vec3(0.055, 0.13, 0.235), smoothstep(0.0, 1.0, sqrt(clamp(-h / 70.0, 0.0, 1.0))));
			float d = abs(fract(-h / 15.0 + 0.5) - 0.5) * 15.0 / max(length(vec2(dFdx(h), dFdy(h))), 0.02);
			c = mix(c, c * 0.78, 0.6 * (1.0 - smoothstep(0.35, 0.95, d)));
			vec2 g = abs(mod(at + 500.0, 1000.0) - 500.0);       // a square is a kilometre
			if (min(g.x, g.y) < px * 0.6) c += vec3(0.05, 0.07, 0.09);
		}
		// the runway
		if (abs(at.x) < 33.0 && abs(at.y) < 548.0) {
			c = strip > 0.5 ? vec3(0.36, 0.38, 0.43) : vec3(0.40, 0.25, 0.20);
			if (abs(at.x) > 28.0) c = vec3(0.80, 0.82, 0.86);
			if (abs(at.x) < 3.5 && fract(at.y / 90.0) < 0.5) c = vec3(0.92, 0.93, 0.95);
		}
		// where it can't stand
		if (stops && h > 0.5) {
			vec2 q = (at + no_go_wide) / (2.0 * no_go_wide);
			bool can = q.x > 0.0 && q.y > 0.0 && q.x < 1.0 && q.y < 1.0 && texture(no_go, q).r < 0.5;
			if (!can) c = mix(vec3(dot(c, vec3(0.30, 0.55, 0.15))), c, 0.38) * 0.80;      // (the shape stays, the colour goes: only where it can stand the land keeps its own)
			else c *= 1.12;
		}
		// what the guns see
		int see = 0;
		bool mine = false;
		bool blind = false;
		float widest = 0.0;
		vec2 dirs[17];
		for (int i = 0; i < many; i++) {
			vec4 k = guns[i];
			if (k.w < 1.5 && h > 0.0) continue;
			vec2 d = at - k.xy;
			float far = length(d);
			if (far > k.z) continue;
			bool his = in_hand && i == many - 1;
			float a = atan(d.y, d.x) / TAU;
			a = a - floor(a);
			float v = (float(i) * ROWS + 1.5 + a * RAYS) / (ROWS * BLOCKS);
			float s = texture(fans, vec2(far / k.z, v)).r;
			if (s < 0.5) {
				if (his) blind = true;
				continue;
			}
			if (his) mine = true;
			d /= max(far, 1.0);
			for (int j = 0; j < see; j++) widest = max(widest, acos(clamp(dot(d, dirs[j]), -1.0, 1.0)));
			dirs[see] = d;
			see++;
		}
		if (enemy) {
			if (see > 0) c = mix(c, vec3(0.95, 0.16, 0.12), min(0.16 + 0.07 * float(see), 0.62));
		} else if (see > 0) {
			bool air = guns[0].w > 1.5;
			bool cross = see > 1 && widest > cross_from && !air;
			vec3 col = cross ? vec3(1.0, 0.78, 0.22) : (mine ? vec3(0.55, 1.0, 0.55) : vec3(0.36, 0.76, 1.0));
			float s = cross ? 0.52 : min(0.24 + 0.12 * float(see - 1), 0.5);
			c = mix(c, col, air ? s * 0.62 : s);
		}
		if (blind && !mine) c = mix(c * 0.92, vec3(0.92, 0.22, 0.18), 0.50 * hatch(vec2(at.x, -at.y), 14.0 * max(px, 4.0), 0.24));
		ALBEDO = lin(clamp(c, 0.0, 1.0));
	}
}
