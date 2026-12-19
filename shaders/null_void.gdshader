shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec4 base_color : source_color = vec4(0.03, 0.01, 0.06, 1.0);
uniform vec4 fissure_color : source_color = vec4(0.68, 0.16, 1.0, 1.0);
uniform float time_scale : hint_range(0.1, 4.0) = 1.4;
uniform float fissure_width : hint_range(0.02, 0.4) = 0.13;
uniform float distortion_amp : hint_range(0.0, 0.6) = 0.22;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	float t = TIME * time_scale;
	float wave = sin(VERTEX.x * 2.4 + t) * cos(VERTEX.y * 2.1 - t * 0.8) * sin(VERTEX.z * 1.9 + t * 1.3);
	VERTEX += NORMAL * wave * distortion_amp;
}

void fragment() {
	float t = TIME * time_scale;
	vec3 p = NODE_POSITION_WORLD * 0.05 + vec3(UV * 6.0, t * 0.35);
	float n = abs(sin(p.x * 3.1 + sin(p.y * 2.7 + t)) * cos(p.z * 2.9 - p.x * 1.7));
	float crack = 1.0 - smoothstep(0.0, fissure_width, n);
	float pulse = 0.75 + 0.25 * sin(t * 3.2 + UV.x * 12.0);
	ALBEDO = mix(base_color.rgb, fissure_color.rgb * 2.4 * pulse, crack);
	EMISSION = fissure_color.rgb * crack * 2.8 * pulse;
}
