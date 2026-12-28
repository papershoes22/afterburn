// What has been shot off a plane, told in the model's own metres: so it works for every plane, and for every part that moves, without a model of its own. wounds.gd says what is gone.

uniform vec4 lost_w = vec4(1000.0, 1000.0, 0.0, 0.0);     // the left wing ends here, the right one here (metres from the middle); 1 = show only what is missing (the piece that flies off); 1 = ask at all
uniform vec4 lost_l = vec4(0.0);   // the left half of its tail: from so far out, from so far back, how high it lies, and to so far back (0 = nothing is gone)
uniform vec4 lost_r = vec4(0.0);   // the right one
uniform vec4 lost_f = vec4(0.0);   // a fin: from so high up, from so far back, how far beside the middle it stands (0 = the one in the middle), how wide (half of it; 0 = nothing is gone; and 10 more: the one on the other side, too)

float rag(vec3 p) {
	p = fract(floor(p) * 0.3183099 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z)) - 0.5;
}

// Over 0: this place is gone. Just under 0: the torn edge. (As it is to be drawn: for a piece that flies off it is the other way round.)
float gone(vec3 p) {
	float e = max(-p.x - lost_w.x, p.x - lost_w.y);
	if (lost_l.w != 0.0) e = max(e, min(min(-p.x - lost_l.x, min(p.z - lost_l.y, lost_l.w - p.z)), 0.9 - abs(p.y - lost_l.z)));
	if (lost_r.w != 0.0) e = max(e, min(min(p.x - lost_r.x, min(p.z - lost_r.y, lost_r.w - p.z)), 0.9 - abs(p.y - lost_r.z)));
	if (lost_f.w > 0.0) e = max(e, min(min(p.y - lost_f.x, p.z - lost_f.y), lost_f.w > 9.0 ? lost_f.w - 10.0 - abs(abs(p.x) - abs(lost_f.z)) : lost_f.w - abs(p.x - lost_f.z)));
	e += rag(p * 2.6 + 7.0) * 0.42 + rag(p * 6.5) * 0.16;
	return lost_w.z > 0.5 ? -e : e;
}
