shader_type canvas_item;
uniform sampler2D map : filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5);
uniform float yaw = 0.0;
uniform float span = 0.17;
void fragment() {
	vec2 p = UV - 0.5; float r = length(p);
	vec2 q = mat2(vec2(cos(yaw), -sin(yaw)), vec2(sin(yaw), cos(yaw))) * p * span;
	vec4 c = vec4(texture(map, centre + q).rgb, 0.92);
	c = mix(c, vec4(0.95, 0.88, 0.72, 1.0), smoothstep(0.462, 0.468, r));
	c = mix(c, vec4(0.16, 0.12, 0.15, 1.0), smoothstep(0.484, 0.488, r));
	c.a *= 1.0 - smoothstep(0.494, 0.5, r);
	COLOR = c;
}
