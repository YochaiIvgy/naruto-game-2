shader_type spatial;
render_mode cull_disabled;
// UV2.x is the surface: 0 painted, 1 roof tile, 2 wood, 3 paper window, 4 lantern, 5 stone blocks, 6 leaves, 7 plaster, 8 cloth, 9 natural rock, 10 bark
global uniform float night_amount;
uniform sampler2D roof_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D roof_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D wood_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D plaster_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D blocks_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D blocks_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D cliff_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D bark_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wpos; varying vec3 wn; varying flat float kind;
#include "common.gdshaderinc"
void vertex() {
	kind = UV2.x;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (kind > 7.5 && kind < 8.5) {
		float free = clamp(-UV.y * 0.8 + 0.4, 0.0, 1.0);
		VERTEX += NORMAL * sin(TIME * 1.9 + wpos.x * 0.9 + wpos.z * 1.1 + UV.y * 1.6) * 0.07 * free;
	}
}
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	int k = int(kind + 0.5);
	float big = vnoise(wpos.xz * 0.35 + wpos.y * 0.31);
	vec3 emit = vec3(0.0); vec3 n = NORMAL; float rough = 0.88;
	if (k == 1) {
		vec2 u = UV / 2.3; vec3 d = relief(roof_c, u, 0.85);
		col *= mix(vec3(1.0), d, 0.80) * (0.80 + 0.35 * big);
		col = mix(col, vec3(0.045, 0.070, 0.022), smoothstep(0.58, 0.82, vnoise(wpos.xz * 0.55) * 0.7 + vnoise(wpos.xz * 3.1) * 0.3) * 0.65);
		n = bump(n, VERTEX, u, texture(roof_n, u).xyz, 1.2); rough = 0.74;
	} else if (k == 2) {
		vec2 u = UV / 1.9; vec3 d = relief(wood_c, u, 0.6);
		col *= mix(vec3(1.0), d, 0.95) * (0.82 + 0.3 * big);
		n = bump(n, VERTEX, u, texture(wood_n, u).xyz, 1.0); rough = 0.78;
	} else if (k == 3) {
		vec2 g = abs(fract(UV * vec2(2.6, 2.6)) - 0.5);
		float bar = smoothstep(0.425, 0.445, max(g.x, g.y));
		float home = 0.45 + 0.55 * hash(floor(wpos.xz * 0.09));
		emit = vec3(1.0, 0.56, 0.22) * (0.06 + night_amount * 1.6) * (1.0 - bar) * home * (0.8 + 0.3 * vnoise(UV * 1.5));
		col = mix(col * (0.72 + 0.12 * vnoise(UV * 9.0)), vec3(0.030, 0.017, 0.011), bar);
	} else if (k == 4) {
		float ribs = 0.86 + 0.14 * sin(wpos.y * 60.0);
		col *= ribs; emit = col * (0.45 + 2.6 * night_amount);
	} else if (k == 5) {
		if (wn.y > 0.75) { vec2 u = wpos.xz / 2.4; col *= relief(paving_c, u, 0.75) * 0.8; }
		else { vec2 u = UV / 2.6; col *= mix(vec3(1.0), relief(blocks_c, u, 0.5), 0.9); n = bump(n, VERTEX, u, texture(blocks_n, u).xyz, 1.1); }
		float wet = 1.0 - smoothstep(0.1, 0.9, wpos.y + big * 0.5);
		col = mix(col, vec3(0.040, 0.065, 0.022), smoothstep(0.52, 0.78, big * 0.6 + vnoise(wpos.xz * 2.3 + wpos.y * 2.0) * 0.4) * 0.6);
		col *= 1.0 - 0.5 * wet; rough = mix(0.88, 0.35, wet);
	} else if (k == 7) {
		vec2 u = UV / 2.2; vec3 d = relief(plaster_c, u, 0.4);
		col *= mix(vec3(1.0), d, 0.42) * (0.86 + 0.2 * big);
		float drip = vnoise(vec2(dot(wpos.xz, vec2(1.0)) * 2.6, wpos.y * 0.35));
		col *= mix(vec3(1.0), vec3(0.66, 0.56, 0.44), smoothstep(0.50, 0.85, drip) * 0.55);
		n = bump(n, VERTEX, u, texture(plaster_n, u).xyz, 0.7);
	} else if (k == 8) {
		col *= 0.85 + 0.18 * vnoise(UV * vec2(7.0, 2.0)) + 0.05 * sin(UV.x * 240.0) * sin(UV.y * 240.0);
		emit = col * 0.10 * (1.0 - night_amount); rough = 0.95;
	} else if (k == 9) {
		vec3 w = pow(abs(wn), vec3(5.0)); w /= w.x + w.y + w.z; vec3 q = wpos / 7.0;
		vec3 d = relief(cliff_c, q.zy, 0.85) * w.x + relief(cliff_c, q.xz, 0.85) * w.y + relief(cliff_c, q.xy, 0.85) * w.z;
		vec3 d2 = relief(cliff_c, q.zy * 3.7, 0.2) * w.x + relief(cliff_c, q.xz * 3.7, 0.2) * w.y + relief(cliff_c, q.xy * 3.7, 0.2) * w.z;
		col *= d * mix(vec3(1.0), d2, 0.55);
		vec2 uu = w.x > w.z ? q.zy : q.xy;
		n = bump(n, VERTEX, uu, texture(cliff_n, uu).xyz, 1.4);
		float moss = smoothstep(0.35, 0.62, wn.y + (big - 0.5) * 0.7 + (d.g - 1.0) * 0.25);
		col = mix(col, vec3(0.075, 0.135, 0.030) * (0.7 + 0.5 * d2.g), moss * 0.9);
	} else if (k == 10) {
		vec2 u = UV * vec2(0.55, 0.40); vec3 d = relief(bark_c, u, 0.8); d = mix(vec3(dot(d, vec3(0.333))), d, 0.35); col *= d * 1.6;
		col = mix(col, vec3(0.055, 0.075, 0.025), smoothstep(0.62, 0.9, vnoise(wpos.xz * 1.7 + wpos.y * 0.6)) * 0.55);
		n = bump(n, VERTEX, u, texture(bark_n, u).xyz, 1.3);
	} else {
		col *= 0.88 + 0.2 * big; rough = 0.7;
	}
	ALBEDO = col; NORMAL = n; EMISSION = emit; ROUGHNESS = rough; SPECULAR = 0.3;
}
