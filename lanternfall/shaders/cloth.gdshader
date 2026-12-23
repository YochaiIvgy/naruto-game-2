shader_type spatial;
render_mode cull_disabled;
// His own look, with the fabric alive. Folds run down the sleeves, the jacket and the trouser legs with the air that streams past him:
// uneven, in gusts, flat on the side the wind presses on and billowing on the other. Elbows and knees throw wrinkles when they bend.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 1.0; uniform float shine = 0.5; uniform float metal = 0.0;
uniform vec3 joints[4];                   // right and left elbow, right and left knee, when he stands straight
instance uniform vec3 flow = vec3(0.0);   // where the air goes, seen from his body, 0 to 1 long
instance uniform float beat = 0.0;        // runs on faster the faster he is
instance uniform float life = 0.0;        // 0 hanging still, 1 fluttering at full speed
instance uniform vec4 bent = vec4(0.0);   // how far those joints are bent, 0 to 1
varying vec3 at; varying float much;

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// one fold: a narrow crest and a wide valley, like real cloth
float crest(float x) { float s = 0.5 + 0.5 * sin(x); return s * s * 1.6 - 0.6; }
float folds(vec3 p, float t) {
	float s = abs(p.x); float arm = smoothstep(0.17, 0.27, s) * smoothstep(0.80, 0.92, p.y);
	vec3 bend = vec3(noise(p * 9.0), noise(p * 9.0 + 7.3), noise(p * 7.0 + 3.1)) - 0.5; // nothing about cloth is straight
	float u = s - 0.22, v = p.y - 1.28;                                         // measured from the shoulder, so body and sleeve meet there
	float down = mix(-p.y, u * 0.72 - v * 0.69 - 1.28, arm);                    // along the limb, away from the body
	float round = mix(p.x * 0.8 + p.z, p.z + (u * 0.69 + v * 0.72) * 0.8 + sign(p.x) * 0.176, arm); // around it
	float gust = 0.45 + 1.1 * noise(vec3(p.x * 3.0, down * 3.5 - t * 0.055, p.z * 3.0 + 4.0));
	float a = crest(down * -34.0 + round * 26.0 + bend.x * 7.0 + t);
	float b = crest(down * -57.0 - round * 41.0 + bend.y * 8.0 + t * 1.43 + 1.3);
	float c = sin(down * -19.0 + round * 58.0 + bend.z * 9.0 + t * 0.62 + 4.0);
	return (a * 0.52 + b * 0.30 + c * 0.22) * gust;
}
// how it hangs when nothing moves it: long soft folds that never change
float drape(vec3 p) {
	float s = abs(p.x); float arm = smoothstep(0.17, 0.27, s) * smoothstep(0.80, 0.92, p.y);
	float round = mix(p.x * 0.9 + p.z * 0.6, p.z * 0.6 + ((s - 0.22) * 0.69 + (p.y - 1.28) * 0.72) + sign(p.x) * 0.198, arm);
	float w = noise(p * 6.0) * 6.0;
	return crest(round * 62.0 + w) * 0.6 + crest(round * 37.0 - w * 1.3 + p.y * 16.0) * 0.4;
}
float wrinkles(vec3 p, vec4 b) {
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 d = p - joints[i]; float near = exp(-dot(d, d) * 95.0);
		vec3 way = i < 2 ? vec3(sign(joints[i].x) * 0.72, -0.69, 0.0) : vec3(0.0, -1.0, 0.0);
		sum += near * b[i] * crest(dot(d, way) * 105.0 + noise(p * 14.0 + float(i) * 5.0) * 5.0 + d.z * 22.0);
	}
	return sum;
}
void vertex() {
	at = CUSTOM0.xyz; much = CUSTOM0.w;
	vec3 out_dir = normalize(TANGENT * CUSTOM1.x + BINORMAL * CUSTOM1.y + NORMAL * CUSTOM1.z);
	float lee = 0.5 + 0.5 * dot(out_dir, normalize(flow + vec3(0.0, 0.0001, 0.0)));
	lee = mix(0.5, lee, clamp(length(flow) * 2.0, 0.0, 1.0));
	float wave = folds(at, beat) * (0.0008 + 0.0125 * life) * mix(0.30, 1.30, lee);
	VERTEX += out_dir * (much * (wave + 0.014 * life * lee * lee) + wrinkles(at, bent) * 0.0035 * smoothstep(0.0, 0.3, much)) + flow * much * life * 0.012 * lee;
}
void fragment() {
	vec4 c = texture(tex, UV) * tint;
	float cloth = smoothstep(0.0, 0.25, much);
	float quick = folds(at, beat) + 0.40 * folds(at * 1.9 + 3.0, beat * 1.3);
	float crease = wrinkles(at, bent);
	float h = quick * much * (0.0004 + 0.0078 * life) + drape(at) * cloth * 0.0014 * (1.0 - 0.6 * life) + crease * cloth * 0.0042;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), n = NORMAL;
	vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(max(abs(det), 1e-9) * n - g);
	// less light gets down into a fold
	float deep = clamp(0.5 - 0.5 * (quick * much * life * 0.9 + crease * 0.9 + drape(at) * 0.30 * (1.0 - life)), 0.0, 1.0);
	ALBEDO = c.rgb * mix(1.0, mix(1.05, 0.76, deep), cloth);
	ROUGHNESS = rough; SPECULAR = shine; METALLIC = metal;
}
