shader_type sky;

uniform vec3 sky_top : source_color = vec3(0.20, 0.52, 0.86);
uniform vec3 sky_horizon : source_color = vec3(0.70, 0.84, 0.96);
uniform vec3 cloud_color : source_color = vec3(0.98, 0.99, 1.0);
uniform float cloud_coverage = 0.56;
uniform float cloud_scale = 0.045;
uniform float cloud_speed = 0.002;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	float lower = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), blend.x);
	float upper = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), blend.x);
	return mix(lower, upper, blend.y);
}

float cloud_noise(vec2 point) {
	float value = 0.0;
	float weight = 0.5;
	for (int octave = 0; octave < 4; octave++) {
		value += noise(point) * weight;
		point = point * 2.03 + vec2(17.1, 9.2);
		weight *= 0.5;
	}
	return value;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float sky_gradient = smoothstep(-0.12, 0.62, direction.y);
	vec3 sky_color = mix(sky_horizon, sky_top, sky_gradient);

	if (direction.y > -0.03) {
		vec2 cloud_uv = direction.xz / max(direction.y + 0.32, 0.12);
		cloud_uv = cloud_uv * cloud_scale + vec2(TIME * cloud_speed, 0.0);
		float cloud_shape = cloud_noise(cloud_uv);
		float cloud = smoothstep(cloud_coverage, cloud_coverage + 0.16, cloud_shape);
		cloud *= smoothstep(-0.03, 0.16, direction.y);
		sky_color = mix(sky_color, cloud_color, cloud * 0.92);
	}

	COLOR = sky_color;
}
