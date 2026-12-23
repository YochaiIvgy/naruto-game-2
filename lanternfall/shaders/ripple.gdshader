shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Waves spreading from one point. COLOR.a = strength fading with age, COLOR.rg = a random offset.
global uniform float night_amount;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 o = COLOR.rg * 40.0;
	float r = length(p) + (vnoise(p * 3.0 + o) - 0.5) * 0.10;
	float wave = sin(r * 26.0 - 1.2);
	float band = smoothstep(0.12, 0.45, r) * (1.0 - smoothstep(0.72, 1.0, r));
	float crest = smoothstep(0.55, 1.0, wave) * band * (0.35 + 0.9 * vnoise(p * 5.0 - o));
	float dark = smoothstep(0.55, 1.0, -wave) * band * 0.30;
	float foam = smoothstep(0.52, 0.80, vnoise(p * 9.0 + o) * 0.6 + vnoise(p * 21.0 - o) * 0.4 + (0.40 - r) * 0.7) * smoothstep(0.25, 0.8, COLOR.a);
	float light = max(crest * 0.75, foam);
	ALBEDO = mix(vec3(0.02, 0.07, 0.09), vec3(0.80, 0.90, 0.93), light / max(light + dark, 0.001)) * mix(1.0, 0.18, night_amount);
	ALPHA = clamp((light + dark) * COLOR.a, 0.0, 0.9);
}
