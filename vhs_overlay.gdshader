shader_type canvas_item;

uniform float static_amount : hint_range(0.0, 0.35) = 0.04;
uniform float time_sec = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float grain = rand(UV * 180.0 + vec2(time_sec * 17.0, time_sec * 31.0));
	float scan = sin(UV.y * 240.0) * 0.03;
	float alpha = clamp(grain * static_amount + abs(scan) * 0.5, 0.0, 0.25);
	COLOR = vec4(vec3(grain), alpha);
}
