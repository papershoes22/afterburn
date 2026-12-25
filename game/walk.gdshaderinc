// Legs that walk: whatever hangs below the hip swings about it, one side after the other. (tools/robots.py builds them that way.)
uniform vec4 gait = vec4(0.0);           // how high the hip is, how far a leg reaches, 1 = two legs / 2 = four, how high the shoulders are (arms)
uniform float stride = 0.0;              // where in the step it is, in radians
uniform float haste = 0.0;               // 0 stands still, 1 walks

vec3 walked(vec3 v) {
	if (gait.x <= 0.0 || haste <= 0.0) return v;
	float side = v.x > 0.0 ? 0.0 : PI;
	if (gait.z > 1.5) side += v.z > 0.0 ? PI : 0.0;
	if (v.y < gait.x) {
		float deep = (gait.x - v.y) / gait.x;
		float a = stride + side;
		float swing = sin(a) * gait.y * haste;
		float lift = max(cos(a), 0.0) * gait.y * 0.42 * haste;
		v.z -= swing * deep;
		v.y += lift * smoothstep(0.10, 1.0, deep) - abs(sin(a)) * gait.y * 0.05 * deep;
	} else {
		v.y += abs(cos(stride)) * gait.y * 0.05 * haste;
		if (gait.w > 0.0 && v.y < gait.w && abs(v.x) > gait.w * 0.24) {       // arms, the other way round
			float deep = (gait.w - v.y) / (gait.w - gait.x * 0.6);
			v.z += sin(stride + side) * gait.y * 0.55 * deep * haste;
		}
	}
	return v;
}
