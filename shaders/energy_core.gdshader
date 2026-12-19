shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 core_color : source_color = vec4(0.0, 0.96, 1.0, 1.0);
uniform float pulse_speed : hint_range(0.5, 10.0) = 4.0;
uniform float rim_power : hint_range(0.5, 6.0) = 2.2;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 0.72 + 0.28 * sin(TIME * pulse_speed);
	ALBEDO = core_color.rgb * (0.65 + fresnel * 1.4) * pulse;
	ALPHA = clamp(0.45 + fresnel * 0.55, 0.0, 1.0);
}
