shader_type spatial;
render_mode cull_disabled;
// Leaf cards shaded as one soft rounded crown, with sunlight glowing through the leaves.
global uniform float night_amount;
global uniform vec3 player_pos;
uniform sampler2D leaves : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float sway = 1.0;
varying vec3 vn; varying vec3 wpos;
#include "common.gdshaderinc"
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(TIME * 1.15 + wpos.x * 0.22 + wpos.z * 0.17) * 0.6 + sin(TIME * 2.7 + wpos.x * 0.9 + wpos.y * 1.1) * 0.4;
	VERTEX += vec3(0.09, 0.03, 0.06) * w * sway * UV2.y;
	vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec4 t = texture(leaves, UV);
	vec2 px = UV * 2048.0; float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = t.a * (1.0 + lod * 0.16); ALPHA_SCISSOR_THRESHOLD = 0.42;
	if (!IN_SHADOW_PASS) { // leaves between the camera and the player melt away
		vec3 a = CAMERA_POSITION_WORLD, b = player_pos + vec3(0.0, 1.0, 0.0), ab = b - a;
		float along = clamp(dot(wpos - a, ab) / max(dot(ab, ab), 0.01), 0.0, 1.0);
		float open = min(smoothstep(0.7, 1.9, distance(wpos, a + ab * along)), smoothstep(0.8, 2.6, distance(wpos, a)));
		if (length(ab) > 12.0) open = 1.0;
		if (open < 0.999 && hash(floor(FRAGCOORD.xy)) >= open) discard;
	}
	vec3 tint = pow(COLOR.rgb, vec3(2.2)); tint = mix(vec3(dot(tint, vec3(0.3, 0.6, 0.1))), tint, 0.80);
	float v = vnoise(wpos.xz * 0.31 + wpos.y * 0.23);
	ALBEDO = tint * mix(0.18, 1.55, t.g * t.g * 1.25) * mix(vec3(0.86, 0.95, 1.05), vec3(1.14, 1.04, 0.80), v);
	NORMAL = normalize(vn); ROUGHNESS = 0.85; SPECULAR = 0.12;
	AO = mix(0.50, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.30;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.66 + 0.34, 0.0, 1.0);
	float through = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * 0.7;
	DIFFUSE_LIGHT += (d * d * 1.25 + through * vec3(1.0, 1.05, 0.45)) * ATTENUATION * LIGHT_COLOR / PI;
}
