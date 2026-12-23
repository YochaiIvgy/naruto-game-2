shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float night_amount;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float seed;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	seed = float(INSTANCE_ID) * 7.3;
	mat4 m = mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = vnoise(p * 2.2 + seed) * 0.6 + vnoise(p * 5.0 - seed) * 0.4;
	float a = smoothstep(1.0, 0.25, length(p) + (n - 0.5) * 0.9);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) * 3.0, 0.0, 1.0);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * mix(0.95, 0.22, night_amount) * (0.85 + 0.3 * n);
	ALPHA = a * COLOR.a * soft;
}
