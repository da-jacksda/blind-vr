shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest;
uniform bool use_texture = false;
uniform int bands : hint_range(1, 32) = 8;

void fragment() {
	vec3 col = albedo.rgb;
	if (use_texture) {
		col *= texture(albedo_texture, UV).rgb;
	}
	ALBEDO = col;
}

void light() {
	// How much this pixel faces the light (0..1)
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);

	// Include shadows + distance falloff (omni/spot lights)
	float intensity = ndotl * ATTENUATION;

	// Snap to N discrete steps -> hard-edged bands
	intensity = floor(intensity * float(bands)) / float(bands);

	// LIGHT_COLOR already includes energy * PI, so divide by PI
	DIFFUSE_LIGHT += intensity * LIGHT_COLOR / PI;
}