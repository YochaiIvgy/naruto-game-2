float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Texture detail with its own average colour divided out, so it can be tinted freely.
vec3 relief(sampler2D t, vec2 uv, float keep) {
	vec3 a = textureLod(t, uv, 10.0).rgb; float l = dot(a, vec3(0.333));
	return texture(t, uv).rgb / mix(vec3(l), a, keep);
}
// Bends a view-space normal by a normal map without needing mesh tangents.
vec3 bump(vec3 n, vec3 p, vec2 uv, vec3 tex, float strength) {
	vec3 t = tex * 2.0 - 1.0; t.xy *= strength;
	vec3 dx = dFdx(p), dy = dFdy(p); vec2 ux = dFdx(uv), uy = dFdy(uv);
	float s = sign(dot(cross(dx, dy), n));
	vec3 a = cross(dy, n) * s, b = cross(n, dx) * s;
	vec3 tg = a * ux.x + b * uy.x, bt = a * ux.y + b * uy.y;
	float m = inversesqrt(max(dot(tg, tg), dot(bt, bt)) + 1e-14);
	return normalize(tg * t.x * m + bt * t.y * m + n * max(t.z, 0.2));
}
