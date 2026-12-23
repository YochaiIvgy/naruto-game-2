shader_type spatial;
render_mode cull_disabled;
global uniform float night_amount;
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = smoothstep(0.62, 0.74, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	ALBEDO = col; EMISSION = col * (0.05 + rim * 0.16);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
#include "toon.gdshaderinc"
