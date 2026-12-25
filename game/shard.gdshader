// Debris: bits of wall and metal thrown out of a building. Each one is written once and flies, tumbles, lands and lies there by itself.
// The instance's matrix: where it starts (origin), its speed (x axis), size and life (y axis), the ground's height and how fast it spins (z).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://air.gdshaderinc"
#include "res://war.gdshaderinc"

varying flat vec3 col;
varying flat float gone;
varying vec3 wp;
varying vec3 wn;

const float FALL = 24.0;

void vertex() {
	vec3 start = MODEL_MATRIX[3].xyz, vel = MODEL_MATRIX[0].xyz, how = MODEL_MATRIX[1].xyz, more = MODEL_MATRIX[2].xyz;
	float age = now_s - INSTANCE_CUSTOM.x;
	if (age < -1800.0) age += 3600.0;
	gone = age < 0.0 || age > how.z || how.z <= 0.0 ? 1.0 : 0.0;
	col = COLOR.rgb;
	if (gone > 0.5) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);
	} else {
		float deep = max(start.y - more.x, 0.0);
		float hit = (vel.y + sqrt(vel.y * vel.y + 2.0 * FALL * deep)) / FALL;
		float t = min(age, hit);
		vec3 p = start + vel * t + vec3(0.0, -0.5 * FALL * t * t, 0.0);
		float a = more.y * t + INSTANCE_CUSTOM.y * 6.0;
		vec3 ax = normalize(vec3(sin(INSTANCE_CUSTOM.y * 40.0), 0.4, cos(INSTANCE_CUSTOM.y * 70.0)));
		vec3 v = VERTEX * vec3(how.x, how.x * how.y, how.x * 0.7) * smoothstep(0.0, 0.12, (how.z - age) / how.z);
		vec3 n = NORMAL;
		float c = cos(a), s = sin(a);
		v = v * c + cross(ax, v) * s + ax * dot(ax, v) * (1.0 - c);
		n = n * c + cross(ax, n) * s + ax * dot(ax, n) * (1.0 - c);
		wp = p + v;
		wn = n;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
	}
}

void fragment() {
	if (gone > 0.5) discard;
	vec3 n = normalize(wn);
	float t = distance(CAMERA_POSITION_WORLD, wp);
	float k = floor(max(dot(n, sun_dir), 0.0) * 4.0 + 0.5) / 4.0;
	vec3 c = col * (amb_col * (0.75 + 0.25 * n.y) + sun_col * k + fire_glow(wp, n));
	c = mix(c, haze_col(normalize(wp - CAMERA_POSITION_WORLD), CAMERA_POSITION_WORLD.y), haze(CAMERA_POSITION_WORLD, wp, t));
	if (thermal > 0.5) c = vec3(0.55);
	ALBEDO = pow(max(c, 0.0), vec3(2.2));
}
