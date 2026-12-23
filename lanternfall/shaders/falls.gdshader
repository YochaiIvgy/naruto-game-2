shader_type spatial;
render_mode cull_disabled;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float n = vnoise(vec2(UV.x * 22.0, UV.y * 5.0 - TIME * 1.9));
	float edge = smoothstep(0.0, 0.10, UV.x) * smoothstep(0.0, 0.10, 1.0 - UV.x);
	ALBEDO = mix(vec3(0.24, 0.54, 0.64), vec3(0.88, 0.96, 1.0), smoothstep(0.42, 0.56, n + UV.y * 0.25));
	ALPHA = edge * 0.94; ROUGHNESS = 0.6; SPECULAR = 0.3; EMISSION = ALBEDO * 0.08;
}
