shader_type spatial;

uniform vec3 grass_color : source_color = vec3(0.19, 0.38, 0.12);
uniform vec3 grass_light : source_color = vec3(0.29, 0.48, 0.17);
varying vec3 world_position;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 patch = floor(world_position.xz * 0.42);
	float variation = hash(patch);
	float blades = hash(floor(world_position.xz * 4.5));
	ALBEDO = mix(grass_color, grass_light, smoothstep(0.25, 0.82, variation) * 0.58 + blades * 0.12);
	ROUGHNESS = 0.96;
}
