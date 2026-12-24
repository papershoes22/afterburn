// A lit screen in the panel: its part of the picture the instruments are drawn on, faint lines, and a little daylight on the glass.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://air.gdshaderinc"

uniform sampler2D picture : filter_linear;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float lines = 1.0;
uniform float lum = 1.0;

void fragment() {
	vec2 u = part.xy + UV * part.zw;
	vec4 q = texture(picture, u);
	float l = 1.0 - 0.10 * lines * step(0.5, fract(u.y * float(textureSize(picture, 0).y) * 0.5));
	vec3 day = (amb_col + sun_col * 0.4) * 0.05 * (1.0 - UV.y * 0.6);
	ALBEDO = pow(q.rgb * l * lum + day, vec3(2.2));
	if (q.a < 0.5) discard;
}
