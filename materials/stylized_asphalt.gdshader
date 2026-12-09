shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 asphalt_color : source_color = vec4(0.16, 0.19, 0.21, 1.0);
uniform float grain_strength : hint_range(0.0, 0.12) = 0.035;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 cell = floor(UV * vec2(220.0, 80.0));
	float grain = (hash21(cell) - 0.5) * grain_strength;
	float variation = 0.97 + hash21(floor(UV * 18.0)) * 0.06;
	ALBEDO = max(asphalt_color.rgb * variation + vec3(grain), vec3(0.0));
	ROUGHNESS = 0.96;
	METALLIC = 0.0;
}
