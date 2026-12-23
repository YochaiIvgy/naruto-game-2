shader_type canvas_item;
uniform float amount = 0.0;
float hash(float n) { return fract(sin(n * 91.7) * 43758.5); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.6, 1.0);
	float ang = floor(atan(p.y, p.x) * 34.0);
	float t = floor(TIME * 18.0);
	float on = step(0.80, hash(ang + t * 7.0));
	float start = 0.52 + 0.28 * hash(ang * 1.7 + t);
	COLOR = vec4(1.0, 1.0, 1.0, on * smoothstep(start, start + 0.25, length(p)) * amount * 0.42);
}
