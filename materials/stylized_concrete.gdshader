shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 concrete_color : source_color = vec4(0.64, 0.66, 0.62, 1.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.018;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 cell = floor(UV * vec2(280.0, 280.0));
	float grain = (hash21(cell) - 0.5) * grain_strength;
	float broad = (hash21(floor(UV * 26.0)) - 0.5) * 0.035;
	ALBEDO = max(concrete_color.rgb + vec3(grain + broad), vec3(0.0));
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
}
