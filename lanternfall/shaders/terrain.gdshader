shader_type spatial;
uniform sampler2D mask_tex : filter_linear, repeat_disable; // r path, g grass, b town paving, a forest floor
uniform float world_size = 1200.0;
uniform sampler2D grass_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D forest_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D path_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D paving_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D cliff_n : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wpos; varying vec3 wnrm;
#include "common.gdshaderinc"
void vertex() { wpos = VERTEX; wnrm = NORMAL; }
void fragment() {
	vec2 p = wpos.xz;
	vec4 m = texture(mask_tex, p / world_size + 0.5);
	float n = vnoise(p * 0.045) * 0.6 + vnoise(p * 0.21) * 0.4;
	float fine = vnoise(p * 1.3) * 0.6 + vnoise(p * 4.1) * 0.4;
	float far = smoothstep(40.0, 220.0, length(VERTEX));
	vec3 gt = mix(relief(grass_c, p / 2.6, 0.35), relief(grass_c, p / 13.0, 0.35), 0.35 + 0.4 * far);
	vec3 grass = mix(vec3(0.040, 0.085, 0.018), vec3(0.092, 0.145, 0.030), smoothstep(0.28, 0.72, n)) * mix(vec3(1.0), gt, 0.8);
	vec3 wood = vec3(0.070, 0.082, 0.028) * relief(forest_c, p / 3.1, 0.7);
	grass = mix(grass, wood, clamp(m.a * 0.85, 0.0, 1.0));
	vec3 pt = relief(path_c, p / 2.7, 0.5);
	vec3 dirt = mix(vec3(0.185, 0.130, 0.078), vec3(0.260, 0.190, 0.118), n) * pt;
	vec3 pv = relief(paving_c, p / 3.3, 0.75);
	vec3 pave = vec3(0.190, 0.165, 0.130) * mix(vec3(1.0), pv, 0.85) * (0.82 + 0.36 * vnoise(p * 0.12));
	pave = mix(pave, dirt, smoothstep(0.50, 0.72, vnoise(p * 0.085 + 7.0) * 0.75 + fine * 0.25) * 0.85);
	pave = mix(pave, grass * 0.9, smoothstep(0.66, 0.78, vnoise(p * 0.16 + 31.0) * 0.6 + fine * 0.4) * (1.0 - smoothstep(0.7, 1.15, pv.g)));
	float path = smoothstep(0.32, 0.62, m.r + (fine - 0.5) * 0.45 + (pt.g - 1.0) * 0.15);
	float town = smoothstep(0.35, 0.65, m.b + (fine - 0.5) * 0.4);
	vec3 col = mix(mix(grass, dirt, path), pave, town);
	vec3 N = normalize(wnrm); float slope = 1.0 - N.y;
	vec3 w = pow(abs(N), vec3(4.0)); w /= w.x + w.y + w.z; vec3 q = wpos / 9.0;
	vec3 c1 = relief(cliff_c, q.zy, 0.85) * w.x + relief(cliff_c, q.xz, 0.85) * w.y + relief(cliff_c, q.xy, 0.85) * w.z;
	vec3 c2 = relief(cliff_c, q.zy * 0.21, 0.3) * w.x + relief(cliff_c, q.xz * 0.21, 0.3) * w.y + relief(cliff_c, q.xy * 0.21, 0.3) * w.z;
	float strata = vnoise(vec2(wpos.y * 0.30 + n * 3.0, p.x * 0.02));
	vec3 rock = mix(vec3(0.120, 0.115, 0.105), vec3(0.225, 0.212, 0.190), strata) * c1 * mix(vec3(1.0), c2, 0.8);
	float cliff = smoothstep(0.33, 0.47, slope + (n - 0.5) * 0.16 + (c1.g - 1.0) * 0.10);
	col = mix(col, rock, cliff);
	float bank = (1.0 - smoothstep(0.3, 1.9, wpos.y + (fine - 0.5) * 1.2)) * (1.0 - m.b);
	col = mix(col, vec3(0.200, 0.155, 0.095) * pt, bank * (1.0 - cliff));
	col *= mix(1.0, 0.45, 1.0 - smoothstep(-0.4, 0.35, wpos.y));
	vec3 nm = mix(vec3(0.5, 0.5, 1.0), mix(texture(path_n, p / 2.7).xyz, texture(paving_n, p / 3.3).xyz, town), max(max(path, town), bank) * (1.0 - far));
	vec3 t = (nm * 2.0 - 1.0) * (1.0 - cliff);
	vec2 cu = w.x > w.z ? q.zy : q.xy; vec3 ct = (texture(cliff_n, cu).xyz * 2.0 - 1.0) * cliff * 1.2;
	vec3 wn2 = N + vec3(t.x, 0.0, -t.y) * 0.9 + (w.x > w.z ? vec3(0.0, ct.y, ct.x) : vec3(ct.x, ct.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn2), 0.0)).xyz);
	ALBEDO = col; ROUGHNESS = mix(0.92, 0.55, bank); SPECULAR = 0.25;
}
