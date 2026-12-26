// Smoke, fire, sparks and spray. Each puff is written once when it is born and moves by itself after that:
// the instance's matrix carries its start (origin), speed (x axis), sizes and life (y axis), rise, drag, kind (z axis).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://air.gdshaderinc"
#include "res://war.gdshaderinc"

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

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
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
		down = dot(at, sun_w.xyz) + sun_w.w;
		in_sun = lavish > 0.5 && !by_sun && more.z < 0.5 ? 0.25 + 0.75 * soft_sun_at(at + sun_dir * s * 0.8, INSTANCE_CUSTOM.y) : 1.0;
		v.xy += VERTEX.xy * s;
		POSITION = PROJECTION_MATRIX * v;
		info = vec4(k, INSTANCE_CUSTOM.y, more.z, haze(CAMERA_POSITION_WORLD, at, length(v.xyz)));
		lit_by = more.z < 0.5 || more.z > 3.5 ? fire_glow(at, vec3(0.0, -0.4, 0.0)) : vec3(0.0);
		if (more.z < 0.5 && COLOR.r < 0.25) lit_by += vec3(0.95, 0.40, 0.12) * exp(-k * 7.0) * (0.35 + 0.9 * night);      // black smoke still over its fire
	}
}

void fragment() {
	float k = info.x;
	if (k > 1.0 || max(abs(uvv.x), abs(uvv.y)) > 1.0) discard;
	float r = length(uvv);
	if ((lavish > 0.5 || next_matter > 0.5) && (info.z < 1.5 || abs(info.z - 4.0) < 0.5))      // no cloud is a ball: smoke, fire and spray get a lumpy edge
		r = length(uvv * 1.16 + (vec2(n2(uvv * 1.9 + info.y * 53.0 + k * 0.5), n2(uvv * 1.9 + info.y * 31.0 + 9.0 - k * 0.4)) - 0.5) * 0.85);
	float n = n2(uvv * 2.6 + info.y * 40.0 + k * 1.2);
	if (lavish > 0.5 || next_matter > 0.5) n = n * 0.62 + n2(uvv * 7.1 + info.y * 23.0 - k * 2.0) * 0.25 + n2(uvv * 15.0 + info.y * 71.0) * 0.13;
	vec3 c = col.rgb;
	int kind = int(info.z + 0.5);
	ivec2 bp = ivec2(FRAGCOORD.xy) & ivec2(3);
	int bm[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float dith = (float(bm[bp.y * 4 + bp.x]) + 0.5) / 16.0;
	if (lavish > 0.5) dith = clamp(fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))), 0.03, 0.97);      // finer than the grid of 16
	if (kind == 0 || kind == 4) {                 // smoke; spray: a ball with a rough skin, lit by the sun
		float n1 = n2(uvv * 4.3 + info.y * 17.0 + k * 0.8);
		float edge = 1.0 - (1.0 - n) * 0.40;
		float a = smoothstep(edge, edge - 0.30, r) * (1.0 - smoothstep(0.30, 1.0, k + (n1 - 0.5) * 0.55)) * 1.35 * close;
		if (lavish > 0.5) {                      // it doesn't fade into dots, it is torn: first the thin places go, then the rest
			float worn = n * 0.62 + n1 * 0.38 - (1.0 - close) * 0.5 - r * 0.16;
			a = smoothstep(edge, edge - 0.20, r) * smoothstep(-0.10, 0.13, worn - mix(-0.04, 0.74, smoothstep(0.22, 1.0, k)));
		}
		if (next_matter > 0.5) {                 // solid clusters that are eaten away, never a cloud of dots
			float broad = n2(uvv * 1.5 + info.y * 19.0);
			float worn = broad * 0.46 + n * 0.34 + n1 * 0.20 - (1.0 - close) * 0.5 - r * 0.34;
			a = step(r, edge - 0.06) * step(mix(-0.16, 0.52, smoothstep(0.22, 1.0, k)), worn);
			if (a < 0.5) discard;
			dith = 0.5;
		}
		if (CAMERA_VISIBLE_LAYERS == 524288u) {
			if (a * 0.62 < dith) discard;
		} else if (a < dith) discard;
		vec3 nn = normalize(vec3(uvv + (vec2(n, n1) - 0.5) * 0.9, sqrt(max(1.0 - min(r * r, 1.0), 0.0)) + 0.15));
		vec3 sv = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
		vec3 uv3 = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		float l = clamp(dot(nn, sv) * 0.62 + 0.38, 0.0, 1.0);
		if (next_matter > 0.5) l = rung(clamp(l + (n - 0.5) * 0.55, 0.0, 1.0), 5.0);
		else if (lavish < 0.5) l = floor(l * 6.0 + dith) / 6.0;
		float u = dot(nn, uv3) * 0.5 + 0.5;
		float back = pow(max(-sv.z, 0.0), 3.0) * (1.0 - a * 0.6);
		c = (c + 0.03) * (amb_col * (0.62 + 0.55 * u) + sun_col * (l * 0.85 + back * 0.5) * in_sun + flash * 0.5) + (c + 0.10) * lit_by * (1.35 - 0.7 * u);
		if (next_matter > 0.5) {                 // violet in the shade, gold where the sun is, and the fire below it glows through
			vec3 body = (col.rgb + 0.035) * mix(0.80, 1.12, smoothstep(0.0, 0.8, k)) * (0.86 + 0.28 * fract(info.y * 7.7));
			c = painted_light(body, amb_col * (0.50 + 0.55 * u), l * in_sun) + sun_col * vec3(1.0, 0.75, 0.48) * back * 0.40 * step(0.5, r) * body * 2.0 + (body + 0.10) * lit_by * (1.7 - 0.9 * u) * rung(0.5 + n, 4.0);
			c += (body * 1.5 + 0.03) * vec3(1.0, 0.42, 0.16) * rung(clamp((1.0 - u) * 1.3 + (n - 0.5) * 0.5, 0.0, 1.0), 4.0) * night * 0.85;      // the burning city under it
		}
		if (lavish > 0.5 && next_matter < 0.5) c = mix(c, mix(sky_mid, sky_hor, 0.6), 0.42 * smoothstep(0.25, 1.0, k));      // ... and what is thin lets the sky through
		if (next_light > 0.5) c = mix(c, sky_hor, info.w * 0.9); else
		c = mix(c, sky_hor, info.w);
		if (thermal > 0.5) {
			if (a * 0.45 < dith) discard;
			c = vec3(kind == 4 ? 0.10 : mix(0.46, 0.17, k));
		}
	} else if (kind == 1) {                       // fire
		float edge = 1.0 - (1.0 - n) * 0.5;
		if (r > edge) discard;
		float heat = 1.0 - k * 1.15 - r * 0.42 + (n - 0.5) * 0.5;
		if (heat < -0.32) discard;
		c = heat > 0.66 ? vec3(1.0, 0.98, 0.84) : (heat > 0.44 ? vec3(1.0, 0.82, 0.30) : (heat > 0.24 ? vec3(0.98, 0.50, 0.12)
			: (heat > 0.06 ? vec3(0.74, 0.20, 0.09) : vec3(0.17, 0.14, 0.17) * (amb_col + sun_col * 0.6 + 0.25))));
		if (lavish > 0.5) {                        // glowing gas: from white over yellow and red into black smoke, without steps
			if (smoothstep(edge, edge - 0.35, r) < dith) discard;
			vec3 soot = vec3(0.13, 0.115, 0.125) * (amb_col + sun_col * 0.6 + 0.2);
			c = mix(soot, vec3(0.70, 0.17, 0.05), smoothstep(-0.05, 0.16, heat));
			c = mix(c, vec3(1.0, 0.50, 0.12), smoothstep(0.14, 0.36, heat));
			c = mix(c, vec3(1.0, 0.84, 0.42), smoothstep(0.34, 0.58, heat));
			c = mix(c, vec3(1.0, 0.97, 0.86), smoothstep(0.56, 0.80, heat));
		}
		if (next_matter > 0.5) {                 // six flat colours, from a white heart to a wine-red skin and violet soot
			heat = 1.0 - k * 1.05 - r * 0.50 + (n - 0.5) * 0.95;
			if (r > edge || heat < -0.24) discard;
			vec3 soot = vec3(0.16, 0.12, 0.17) * (amb_col + sun_col * 0.5 + 0.25);
			c = heat > 0.82 ? vec3(1.0, 0.99, 0.90) : (heat > 0.62 ? vec3(1.0, 0.89, 0.46) : (heat > 0.42 ? vec3(1.0, 0.66, 0.16) : (heat > 0.24 ? vec3(0.95, 0.36, 0.08) : (heat > 0.06 ? vec3(0.62, 0.13, 0.10) : soot))));
		}
	} else if (kind == 2) {                       // a ring running outwards
		float w = 0.10 * (1.0 - k) + 0.015;
		if (next_matter > 0.5) {                 // a thin clean line that breaks up as it runs
			float ang = atan(uvv.y, uvv.x);
			if (abs(r - 0.95 + 0.035 * h2(vec2(floor(ang * 150.0), 3.0))) > 0.016 * (1.0 - k) + 0.004 || h2(vec2(floor(ang * 150.0), floor(info.y * 40.0))) < k * 1.15 + 0.12) discard;
			c = vec3(1.0);
		} else
		if (abs(r - 0.92 + w) > w || (1.0 - k) * (0.45 + 0.6 * n) * (1.0 - 0.45 * lavish) < dith) discard;
	} else if (kind == 5) {                       // a flash
		float a = atan(uvv.y, uvv.x);
		if (r > 0.45 + 0.5 * abs(cos(a * 2.0 + info.y * 6.0)) * (1.0 - k)) discard;
		c = r < 0.4 ? vec3(1.0) : c;
	}
	if (thermal > 0.5 && kind != 0 && kind != 4) c = vec3(kind == 1 ? mix(1.0, 0.55, k) : 1.0);
	if (CAMERA_VISIBLE_LAYERS == 524288u) ALBEDO = vec3(floor(down * 0.5) / 2048.0, fract(down * 0.5), 0.0);
	else ALBEDO = pow(max(c, 0.0), vec3(2.2)) * (kind == 1 && c.r > 0.9 ? (next_matter > 0.5 ? 1.15 : 1.9) : (kind == 3 || kind == 5 ? 2.2 : 1.0)) * (thermal > 0.5 ? 0.6 : 1.0);
}
