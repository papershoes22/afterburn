// Smoke, fire, sparks and spray. Each puff is written once when it is born and moves by itself after that:
// the instance's matrix carries its start (origin), speed (x axis), sizes and life (y axis), rise, drag, kind (z axis).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://air.gdshaderinc"
#include "res://war.gdshaderinc"

uniform sampler2D dice : filter_linear, repeat_enable;
varying vec4 col;
varying flat vec4 info;              // age 0..1, seed, kind, fog
varying vec2 uvv;
varying flat vec3 lit_by;            // light from fires nearby
varying flat float in_sun;           // other smoke and buildings between it and the sun
varying flat float down;             // how far down the sun's ray (for the shadow picture)
varying flat float close;            // smoke right before the camera thins out, or it would blind us

// (whole numbers only: with the usual sine the two sides of a cell came out differently, and big clouds had square holes)
float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 32768);
	uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

// Lumps of any size: random numbers from a small picture (fx.gd: _dice), smoothed by the graphics chip itself. Worked out here they were most of what a cloud of
// smoke cost: four numbers for each lump, seven kinds of lumps for each pixel.
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	return textureLod(dice, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 size = MODEL_MATRIX[1].xyz;
	vec3 more = MODEL_MATRIX[2].xyz;
	float age = now_s - INSTANCE_CUSTOM.x;
	if (age < -1800.0) age += 3600.0;
	float k = age / max(size.z, 0.001);
	uvv = VERTEX.xy * 2.0;
	col = COLOR;
	if (k < 0.0 || k > 1.0 || size.z <= 0.0) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);
		info = vec4(2.0);
	} else {
		float drag = max(more.y, 0.01);
		vec3 at = start + vel * (1.0 - exp(-drag * age)) / drag + vec3(0.0, more.x * age, 0.0);
		vec4 v = VIEW_MATRIX * vec4(at, 1.0);
		float s = mix(size.x, size.y, 1.0 - (1.0 - k) * (1.0 - k));
		float px = 1.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]) * 0.5) * abs(v.z);
		bool by_sun = CAMERA_VISIBLE_LAYERS == 524288u;
		if (by_sun && (more.z > 0.5 || s < 5.0)) s = px = 0.0;
		if (!by_sun) s = max(s, px * (more.z > 2.5 && more.z < 3.5 ? 1.0 : 1.4));
		close = by_sun ? 1.0 : smoothstep(0.25, 1.5, -v.z / s);
		float zoom = abs(PROJECTION_MATRIX[1][1]);            // (1.7 with the bare eye, 17 through a sight of 10X)
		if (!by_sun && zoom > 3.0) close = min(close, 1.0 - smoothstep(0.7, 1.5, s * zoom / max(-v.z, 0.1)));      // through a sight our own smoke right before it is a wall: away with it
		down = dot(at, sun_w.xyz) + sun_w.w;
		in_sun = lavish > 0.5 && !by_sun && more.z < 0.5 ? 0.25 + 0.75 * soft_sun_at(at + sun_dir * s * 0.8, INSTANCE_CUSTOM.y) : 1.0;
		v.xy += VERTEX.xy * s;
		POSITION = PROJECTION_MATRIX * v;
		if (zoom > 3.0 && close < 0.02 && (more.z < 1.5 || more.z > 3.5 && more.z < 4.5)) POSITION = vec4(0.0, 0.0, -2.0, 1.0);
		info = vec4(k, INSTANCE_CUSTOM.y, more.z, haze(CAMERA_POSITION_WORLD, at, length(v.xyz)));
		lit_by = more.z < 0.5 || more.z > 3.5 ? fire_glow(at, vec3(0.0, -0.4, 0.0)) : vec3(0.0);
		if (more.z < 0.5 && COLOR.r < 0.25) lit_by += vec3(0.95, 0.40, 0.12) * exp(-k * 7.0) * (0.35 + 0.9 * night);      // black smoke still over its fire
	}
}

void fragment() {
	float k = info.x;
	if (k > 1.0 || max(abs(uvv.x), abs(uvv.y)) > 1.0) discard;
	float r = length(uvv);
	float n = 0.0;
	if ((info.z < 1.5 || abs(info.z - 4.0) < 0.5)) {    // no cloud is a ball: smoke, fire and spray get a lumpy edge
		r = length(uvv * 1.16 + (vec2(n2(uvv * 1.9 + info.y * 53.0 + k * 0.5), n2(uvv * 1.9 + info.y * 31.0 + 9.0 - k * 0.4)) - 0.5) * 0.85);
		n = n2(uvv * 2.6 + info.y * 40.0 + k * 1.2);
		n = n * 0.62 + n2(uvv * 7.1 + info.y * 23.0 - k * 2.0) * 0.25 + n2(uvv * 15.0 + info.y * 71.0) * 0.13;
	} else if (abs(info.z - 2.0) < 0.5 && abs(r - 0.95) > 0.06) discard;      // (a ring is as big as the picture, and nearly all of it is nothing)
	vec3 c = col.rgb;
	int kind = int(info.z + 0.5);
	ivec2 bp = ivec2(FRAGCOORD.xy) & ivec2(3);
	int bm[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float dith = (float(bm[bp.y * 4 + bp.x]) + 0.5) / 16.0;
	if (lavish > 0.5) dith = clamp(fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))), 0.03, 0.97);      // finer than the grid of 16
	if (kind == 0 || kind == 4) {                 // smoke; spray: a ball with a rough skin, lit by the sun
		float n1 = n2(uvv * 4.3 + info.y * 17.0 + k * 0.8);
		float edge = 1.0 - (1.0 - n) * 0.40;
		// solid clusters that are eaten away, the thin places first: never a cloud of dots
		float worn = n2(uvv * 1.5 + info.y * 19.0) * 0.46 + n * 0.34 + n1 * 0.20 - (1.0 - close) * 0.5 - r * 0.34;
		if (r > edge - 0.06 || worn < mix(-0.16, 0.52, smoothstep(0.22, 1.0, k))) discard;
		if (CAMERA_VISIBLE_LAYERS == 524288u && dith > 0.62) discard;      // (its shadow is thinner than a wall's)
		vec3 nn = normalize(vec3(uvv + (vec2(n, n1) - 0.5) * 0.9, sqrt(max(1.0 - min(r * r, 1.0), 0.0)) + 0.15));
		vec3 sv = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
		vec3 uv3 = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		float l = clamp(dot(nn, sv) * 0.62 + 0.38, 0.0, 1.0);
		l = rung(clamp(l + (n - 0.5) * 0.55, 0.0, 1.0), 5.0);
		float u = dot(nn, uv3) * 0.5 + 0.5;
		float back = pow(max(-sv.z, 0.0), 3.0) * 0.4;
		// violet in the shade, gold where the sun is, and the fire below it glows through
		vec3 body = (col.rgb + 0.035) * mix(0.80, 1.12, smoothstep(0.0, 0.8, k)) * (0.86 + 0.28 * fract(info.y * 7.7));
		c = painted_light(body, amb_col * (0.50 + 0.55 * u), l * in_sun) + sun_col * vec3(1.0, 0.75, 0.48) * back * 0.40 * step(0.5, r) * body * 2.0 + (body + 0.10) * lit_by * (1.7 - 0.9 * u) * rung(0.5 + n, 4.0) + body * flash * 0.5;
		c += (body * 1.5 + 0.03) * vec3(1.0, 0.42, 0.16) * rung(clamp((1.0 - u) * 1.3 + (n - 0.5) * 0.5, 0.0, 1.0), 4.0) * city_burns() * 0.85;      // the burning city under it
		c = mix(c, sky_hor, info.w * 0.9);
		if (thermal > 0.5) {
			if (dith > 0.45) discard;
			c = vec3(kind == 4 ? 0.10 : mix(0.46, 0.17, k));
		}
	} else if (kind == 1) {                       // fire
		// six flat colours, from a white heart to a wine-red skin and violet soot
		float edge = 1.0 - (1.0 - n) * 0.5;
		float heat = 1.0 - k * 1.05 - r * 0.50 + (n - 0.5) * 0.95;
		if (r > edge || heat < -0.24) discard;
		vec3 soot = vec3(0.16, 0.12, 0.17) * (amb_col + sun_col * 0.5 + 0.25);
		c = heat > 0.82 ? vec3(1.0, 0.99, 0.90) : (heat > 0.62 ? vec3(1.0, 0.89, 0.46) : (heat > 0.42 ? vec3(1.0, 0.66, 0.16) : (heat > 0.24 ? vec3(0.95, 0.36, 0.08) : (heat > 0.06 ? vec3(0.62, 0.13, 0.10) : soot))));
	} else if (kind == 2) {                       // a ring running outwards
		{                                         // a thin clean line that breaks up as it runs
			float ang = atan(uvv.y, uvv.x);
			if (abs(r - 0.95 + 0.035 * h2(vec2(floor(ang * 150.0), 3.0))) > 0.016 * (1.0 - k) + 0.004 || h2(vec2(floor(ang * 150.0), floor(info.y * 40.0))) < k * 1.15 + 0.12) discard;
			c = vec3(1.0);
		}
	} else if (kind == 5) {                       // a flash
		float a = atan(uvv.y, uvv.x);
		if (r > 0.45 + 0.5 * abs(cos(a * 2.0 + info.y * 6.0)) * (1.0 - k)) discard;
		c = r < 0.4 ? vec3(1.0) : c;
	}
	if (thermal > 0.5 && kind != 0 && kind != 4) c = vec3(kind == 1 ? mix(1.0, 0.55, k) : 1.0);
	if (CAMERA_VISIBLE_LAYERS == 524288u) ALBEDO = vec3(floor(down * 0.5) / 2048.0, fract(down * 0.5), 0.0);
	else ALBEDO = pow(max(c, 0.0), vec3(2.2)) * (kind == 1 && c.r > 0.9 ? 1.15 : (kind == 3 || kind == 5 ? 2.2 : 1.0)) * (thermal > 0.5 ? 0.6 : 1.0);
}
