shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * clamp(d * 0.0016, 0.004, 0.02);
}
void fragment() { ALBEDO = vec3(0.022, 0.014, 0.03); }
