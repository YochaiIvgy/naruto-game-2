shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// Clear shallows, dark depths, and real reflections of the trees and houses traced on screen.
global uniform float night_amount;
uniform float sunset = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
varying vec3 wpos;
#include "common.gdshaderinc"
float waves(vec2 p) { return vnoise(p * vec2(0.55, 0.9) + TIME * vec2(0.20, 0.32)) * 0.6 + vnoise(p * vec2(1.7, 2.3) - TIME * vec2(0.35, 0.25)) * 0.28 + vnoise(p * 5.3 + TIME * 0.6) * 0.12; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float scene(vec2 uv, mat4 ip) { vec4 v = ip * vec4(uv * 2.0 - 1.0, textureLod(depth_tex, uv, 0.0).r, 1.0); return v.z / v.w; }
void fragment() {
	float dist = length(VERTEX); float calm = 1.0 - smoothstep(30.0, 200.0, dist) * 0.75;
	float e = 0.12; float h = waves(wpos.xz);
	vec2 g = vec2(waves(wpos.xz + vec2(e, 0.0)) - h, waves(wpos.xz + vec2(0.0, e)) - h) / e * 0.085 * calm;
	vec3 n = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x, 1.0, -g.y)), 0.0)).xyz);
	float raw = max(VERTEX.z - scene(SCREEN_UV, INV_PROJECTION_MATRIX), 0.0);
	vec2 ruv = SCREEN_UV + g * 0.35 * clamp(raw, 0.0, 1.0);
	float thick = VERTEX.z - scene(ruv, INV_PROJECTION_MATRIX);
	if (thick < 0.0) { ruv = SCREEN_UV; thick = raw; }
	vec3 light = mix(mix(vec3(1.0), vec3(1.0, 0.62, 0.45), sunset), vec3(0.10, 0.14, 0.26), night_amount);
	vec3 deep = vec3(0.012, 0.050, 0.055) * light;
	vec3 under = textureLod(screen_tex, ruv, 0.0).rgb * exp(-thick * vec3(0.62, 0.30, 0.34));
	vec3 body = mix(deep, under, exp(-thick * 0.42));
	// reflection
	vec3 r = reflect(-VIEW, n); vec3 wr = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
	float up = clamp(wr.y, 0.0, 1.0);
	vec3 day = mix(vec3(0.70, 0.78, 0.80), vec3(0.16, 0.36, 0.62), pow(up, 0.55));
	vec3 dusk = mix(vec3(0.95, 0.50, 0.26), vec3(0.24, 0.20, 0.42), pow(up, 0.45));
	vec3 sky = mix(mix(day, dusk, sunset), vec3(0.030, 0.050, 0.11), night_amount);
	vec3 refl = sky; float st = 0.35; float jit = hash(FRAGCOORD.xy); vec3 q = VERTEX + r * st * jit;
	for (int i = 0; i < 26; i++) {
		q += r * st; st *= 1.19;
		vec4 c = PROJECTION_MATRIX * vec4(q, 1.0); vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0 || c.w < 0.0) break;
		float d = scene(uv, INV_PROJECTION_MATRIX) - q.z;
		if (d > 0.0 && d < st * 2.2 + 0.6) {
			vec3 a = q - r * st / 1.19, b = q;
			for (int k = 0; k < 4; k++) { vec3 mid = (a + b) * 0.5; vec4 mc = PROJECTION_MATRIX * vec4(mid, 1.0); vec2 mu = mc.xy / mc.w * 0.5 + 0.5; if (scene(mu, INV_PROJECTION_MATRIX) > mid.z) b = mid; else a = mid; uv = mu; }
			float edge = smoothstep(0.0, 0.10, uv.x) * smoothstep(0.0, 0.10, 1.0 - uv.x) * smoothstep(0.0, 0.10, uv.y) * smoothstep(0.0, 0.08, 1.0 - uv.y);
			refl = mix(sky, min(textureLod(screen_tex, uv, 1.0).rgb, vec3(3.0)), edge); break;
		}
	}
	float fres = 0.06 + 0.94 * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.2);
	vec3 col = mix(body, refl, clamp(fres * 1.05, 0.0, 0.94));
	float lace = vnoise(wpos.xz * 2.2 + TIME * 0.35) * 0.6 + vnoise(wpos.xz * 6.0 - TIME * 0.4) * 0.4;
	float foam = smoothstep(0.42, 0.62, lace + (1.0 - smoothstep(0.0, 0.75, raw)) * 0.55 - 0.32) * (1.0 - smoothstep(0.15, 0.8, raw));
	col = mix(col, vec3(0.62, 0.68, 0.66) * light, foam * 0.7);
	ALBEDO = vec3(0.0); EMISSION = col; NORMAL = n; ROUGHNESS = 0.10; SPECULAR = 0.55; ALPHA = 1.0;
}
void light() {
	vec3 hv = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, hv), 0.0), 420.0) * 5.0 * ATTENUATION * LIGHT_COLOR;
}
