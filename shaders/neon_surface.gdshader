shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(0.08, 0.11, 0.18, 1.0);
uniform vec4 grid_color : source_color = vec4(0.0, 0.92, 1.0, 1.0);
uniform float grid_scale : hint_range(0.1, 4.0) = 0.5;
uniform float line_width : hint_range(0.01, 0.2) = 0.05;
uniform float emission_strength : hint_range(0.0, 4.0) = 1.6;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.32;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_xz = fract(world_pos.xz * grid_scale);
	vec2 uv_yz = fract(world_pos.yz * grid_scale);
	vec2 uv_xy = fract(world_pos.xy * grid_scale);
	vec2 g = mix(uv_xz, uv_yz, step(0.6, abs(NORMAL.x)));
	g = mix(g, uv_xy, step(0.6, abs(NORMAL.z)));
	float lx = step(g.x, line_width) + step(1.0 - line_width, g.x);
	float ly = step(g.y, line_width) + step(1.0 - line_width, g.y);
	float mask = clamp(lx + ly, 0.0, 1.0);
	ALBEDO = mix(albedo_color.rgb, grid_color.rgb * 0.45, mask);
	EMISSION = grid_color.rgb * mask * emission_strength;
	ROUGHNESS = roughness_val;
	METALLIC = 0.35;
}
