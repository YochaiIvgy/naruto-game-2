shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (1.0 + UV2.x); ALPHA = COLOR.a; }
