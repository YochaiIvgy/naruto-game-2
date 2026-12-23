shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A fixed set of tufts that wraps around the camera, so grass is everywhere for a constant cost.
global uniform vec3 player_pos;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform float world_size = 1200.0;
uniform float area = 120.0;
varying float tip; varying float tone; varying float dryness;
void vertex() {
	vec2 base = MODEL_MATRIX[3].xz;
	vec2 cam = CAMERA_POSITION_WORLD.xz;
	vec2 p = base + round((cam - base) / area) * area;
	vec2 uv = p / world_size + 0.5;
	vec2 huv = (uv * 400.0 + 0.5) / 401.0;
	float h = texture(height_tex, huv).r;
	vec4 m = texture(mask_tex, uv);
	float seed = fract(sin(dot(base, vec2(12.98, 78.23))) * 43758.5);
	float d = distance(p, cam);
	float s = smoothstep(0.35, 0.8, m.g - seed * 0.25) * (1.0 - smoothstep(area * 0.36, area * 0.49, d)) * (0.65 + 0.7 * seed);
	vec3 v = mat3(MODEL_MATRIX) * VERTEX * s;
	tip = UV.y; tone = seed; dryness = m.a;
	float w = sin(TIME * 1.8 + p.x * 0.16 + p.y * 0.11) * 0.5 + sin(TIME * 3.7 + p.x * 0.5) * 0.18;
	v.xz += vec2(0.8, 0.45) * w * 0.28 * tip * tip * s;
	vec2 away = p - player_pos.xz; float pd = length(away);
	float near = (1.0 - smoothstep(0.2, 1.3, pd)) * (1.0 - smoothstep(0.5, 2.0, abs(player_pos.y - h)));
	v.xz += away / max(pd, 0.01) * near * 0.45 * tip; v.y *= 1.0 - near * 0.5;
	vec3 wp = vec3(p.x, h - 0.03, p.y) + v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}
void fragment() {
	vec3 a = mix(vec3(0.034, 0.075, 0.015), vec3(0.060, 0.070, 0.020), dryness);
	vec3 b = mix(vec3(0.088, 0.150, 0.034), vec3(0.092, 0.122, 0.040), dryness);
	b = mix(b, vec3(0.20, 0.21, 0.065), step(0.90, tone));
	ALBEDO = mix(a, b, tip) * (0.80 + 0.35 * tone);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.8; SPECULAR = 0.1;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0);
	float through = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.8 * tip;
	DIFFUSE_LIGHT += (d + through * vec3(1.0, 1.0, 0.4)) * ATTENUATION * LIGHT_COLOR / PI;
}
