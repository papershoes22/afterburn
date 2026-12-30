// How something that lives is bent (beast.gdshader draws it, beast_ink.gdshader its dark edge). Its model has the nose at z = 0 and the tail at z = long.
// spined 1: it lies along `spine`, a line of places in the world from its nose to its tail (beast.gd works them out), with `ups` = which way its back points there. The node itself stands at zero.
// spined 0: one of many, or something that stands: it waves by itself, each a little differently (INSTANCE_CUSTOM.x).
const int JOINTS = 24;
uniform vec3 spine[24];
uniform vec3 ups[24];
uniform float spined = 0.0;
uniform float long = 1.0;
uniform float big = 1.0;
uniform float flap = 0.0;                      // wings, arms: up and down
uniform float flap_from = 1.0;                 // ... of whatever is further out than this
uniform vec2 wave = vec2(0.0);                 // spined 0: how far it swings to the side, and up and down (metres at its tail)
uniform vec3 beat = vec3(1.0, 1.0, 0.0);       // how fast, how many waves it is long, how much its head goes with it
uniform float puff = 0.0;                      // a jelly's bell

void bend(inout vec3 v, inout vec3 n, float luck) {
	float w = max(abs(v.x) - flap_from, 0.0);
	v.y += w * flap;
	n = normalize(n + vec3(-sign(v.x) * flap * step(0.001, w) * n.y, 0.0, 0.0));
	float s = clamp(v.z / long, 0.0, 1.0);
	if (spined < 0.5) {
		float k = now_s * beat.x + luck * 40.0;
		float a = mix(beat.z, 1.0, s);
		v.x += sin(k - s * beat.y * 6.28) * wave.x * a;
		v.y += cos(k * 0.83 - s * beat.y * 6.28 + 1.0) * wave.y * a;
		if (puff > 0.0) {
			float p = sin(k * 1.1);
			float rim = smoothstep(0.0, 0.16, s) * (1.0 - smoothstep(0.20, 0.55, s));
			v.xy *= 1.0 + puff * p * rim;
			v.z += puff * 1.6 * p * smoothstep(0.10, 0.20, s);
		}
		return;
	}
	float at = s * float(JOINTS - 1);
	int i = int(min(floor(at), float(JOINTS - 2)));
	float f = at - float(i);
	vec3 p0 = spine[max(i - 1, 0)], p1 = spine[i], p2 = spine[i + 1], p3 = spine[min(i + 2, JOINTS - 1)];
	vec3 p = 0.5 * (2.0 * p1 + (p2 - p0) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f * f);
	vec3 t = normalize(0.5 * ((p2 - p0) + 2.0 * (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f + 3.0 * (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f) + vec3(0.0, 0.0, 1e-5));
	vec3 side = normalize(cross(normalize(mix(ups[i], ups[i + 1], f)), t));
	vec3 up = cross(t, side);
	float off = v.z - clamp(v.z, 0.0, long);
	n = normalize(side * n.x + up * n.y + t * n.z);
	v = p + (side * v.x + up * v.y + t * off) * big;
}
