shader_type spatial;
render_mode cull_disabled;
// His own look, with the fabric alive: folds run down the sleeves, the jacket and the trouser legs with the air that streams past
// him, lie flat on the side the wind presses on and billow out on the other one.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 1.0; uniform float shine = 0.5; uniform float metal = 0.0;
instance uniform vec3 flow = vec3(0.0);   // where the air goes, seen from his body, 0 to 1 long
instance uniform float beat = 0.0;        // runs on faster the faster he is
instance uniform float life = 0.0;        // 0 hanging still, 1 fluttering at full speed
varying vec3 at; varying float much;
float folds(vec3 p, float t) {
	float a = sin(p.y * 41.0 + p.x * 19.0 + p.z * 23.0 + t) * 0.50 + sin(p.y * 67.0 - p.x * 37.0 + p.z * 29.0 + t * 1.57 + 1.3) * 0.32 + sin(p.y * 23.0 + p.x * 53.0 - p.z * 47.0 + t * 0.71 + 4.0) * 0.30;
	float s = abs(p.x);
	float b = sin(s * -41.0 + p.y * 24.0 + p.z * 21.0 + t) * 0.50 + sin(s * -69.0 - p.y * 33.0 + p.z * 38.0 + t * 1.57 + 0.6) * 0.32 + sin(s * -25.0 + p.y * 57.0 - p.z * 44.0 + t * 0.71 + 2.0) * 0.30;
	return mix(a, b, smoothstep(0.17, 0.27, s) * smoothstep(0.80, 0.92, p.y));
}
void vertex() {
	at = CUSTOM0.xyz; much = CUSTOM0.w;
	vec3 out_dir = normalize(TANGENT * CUSTOM1.x + BINORMAL * CUSTOM1.y + NORMAL * CUSTOM1.z);
	float lee = 0.5 + 0.5 * dot(out_dir, normalize(flow + vec3(0.0, 0.0001, 0.0)));
	lee = mix(0.5, lee, clamp(length(flow) * 2.0, 0.0, 1.0));
	float wave = folds(at, beat) * (0.0012 + 0.0115 * life) * mix(0.35, 1.25, lee);
	VERTEX += out_dir * much * (wave + 0.013 * life * lee * lee) + flow * much * life * 0.010 * lee;
}
void fragment() {
	vec4 c = texture(tex, UV) * tint;
	float h = (folds(at, beat) + 0.35 * folds(at * 1.9 + 3.0, beat * 1.3)) * much * (0.0008 + 0.0080 * life);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), n = NORMAL;
	vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(max(abs(det), 1e-9) * n - g);
	ALBEDO = c.rgb; ROUGHNESS = rough; SPECULAR = shine; METALLIC = metal;
}
