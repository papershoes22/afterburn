// The Mariana Trench: how far away its nearest wall is. trench.gd has the same sums, number for number: whoever changes one changes the other (look_trench.tscn compares them).
// p: from the trench's middle: x across it, y the height (below zero), z along it. Positive = free water, so many metres of it at the most; the walls are steep, so go only a part of that.
const float TR_LONG = 2450.0;
const float TR_FLOOR = 10935.0;
const float TR_D[14] = float[14](0.0, 70.0, 260.0, 900.0, 1500.0, 2300.0, 3300.0, 4300.0, 5400.0, 6050.0, 6700.0, 8000.0, 10300.0, 10940.0);
const float TR_W[14] = float[14](420.0, 370.0, 240.0, 150.0, 175.0, 120.0, 215.0, 150.0, 120.0, 84.0, 98.0, 150.0, 270.0, 300.0);

float tr_wide(float d) {
	for (int i = 0; i < 13; i++) {
		if (d < TR_D[i + 1]) return mix(TR_W[i], TR_W[i + 1], smoothstep(TR_D[i], TR_D[i + 1], d));
	}
	return TR_W[13];
}

float tr_wob(float a, float b) {
	return sin(a + 1.7 * sin(b * 0.9)) * cos(b + 1.3 * sin(a * 0.7));
}

float tr_mid(float z, float d) {
	return 130.0 * sin(z / 610.0 + 0.7) + 60.0 * sin(z / 233.0 + 2.1) + 90.0 * sin(d / 900.0 + 0.5) + 45.0 * sin(d / 370.0 + z / 900.0);
}

float tr_gap(vec3 p) {
	float d = -p.y;
	float side = p.x - tr_mid(p.z, d);
	float q = side > 0.0 ? 1.0 : -1.0;
	float r = 34.0 * tr_wob(p.z / 170.0 + q * 2.0, d / 120.0) + 14.0 * tr_wob(p.z / 61.0 - q, d / 47.0 + q) + 5.0 * tr_wob(p.z / 23.0 + q * 3.0, d / 19.0);
	float l = fract(d / 170.0 + 0.22 * sin(p.z / 300.0 + q));
	float ledge = smoothstep(0.0, 0.08, l) * (1.0 - smoothstep(0.08, 1.0, l));
	float g = tr_wide(d) + r - 26.0 * ledge - abs(side);
	g = min(g, TR_LONG + 0.8 * r - abs(p.z));
	float i = floor(d / 430.0 + 0.5);                     // here and there a bridge of rock
	if (i > 0.5 && i < 24.5) {
		vec2 b = vec2(p.z - 1250.0 * sin(i * 2.4 + 1.0), d - i * 430.0 + 34.0 * sin(p.x / 90.0 + i));
		g = min(g, length(b) - 15.0 - 13.0 * fract(i * 0.618) - 0.25 * r);
	}
	return min(g, TR_FLOOR - 13.0 - 9.0 * tr_wob(p.z / 140.0, p.x / 120.0) - 4.0 * tr_wob(p.z / 47.0, p.x / 53.0) - d);
}
