shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
vec3 nrm(vec2 u) { return texture(nr_tex, u).xyz * 2.0 - 1.0; }
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE; vec2 u = SCREEN_UV;
	float c = texture(depth_tex, u).r;
	vec2 dx = vec2(px.x, 0.0), dy = vec2(0.0, px.y);
	float l = texture(depth_tex, u - dx).r, r = texture(depth_tex, u + dx).r;
	float t = texture(depth_tex, u - dy).r, b = texture(depth_tex, u + dy).r;
	// Reversed depth is linear across flat surfaces, so this only reacts to real edges.
	float e = (abs(l + r - 2.0 * c) + abs(t + b - 2.0 * c)) / max(c, 0.00002);
	vec3 n = nrm(u);
	float ne = max(1.0 - dot(n, nrm(u + dx)), 1.0 - dot(n, nrm(u + dy)));
	vec4 v = INV_PROJECTION_MATRIX * vec4(u * 2.0 - 1.0, c, 1.0);
	float z = c <= 0.0 ? 5000.0 : -v.z / v.w;
	float ra = texture(nr_tex, u).a; ra = (ra > 0.5 ? 1.0 - ra : ra) * 2.0;
	float edge = max(smoothstep(0.05, 0.14, e), smoothstep(0.35, 0.7, ne) * 0.6);
	edge *= step(0.2, ra) * (1.0 - smoothstep(12.0, 60.0, z));
	ALBEDO = vec3(0.035, 0.025, 0.05); ALPHA = edge * 0.20;
}
