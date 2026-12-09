shader_type spatial;
render_mode unshaded; // all "light" comes from pulses

uniform vec4 albedo : source_color = vec4(1.0);
uniform int bands : hint_range(1, 16) = 4;
uniform float wave_speed = 12.0;   // m/s, much slower than real sound, so it's readable
uniform float ring_width = 1.5;
uniform float lifetime = 2.5;

const int MAX_PULSES = 16;
uniform vec4 pulse_pos_loud[MAX_PULSES]; // xyz = position, w = loudness (0..1)
uniform float pulse_time[MAX_PULSES];    // TIME when the sound started
uniform int pulse_count = 0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float total = 0.0;
	for (int i = 0; i < pulse_count; i++) {
		vec3 to_src = pulse_pos_loud[i].xyz - world_pos;
		float d = length(to_src);
		float loud = pulse_pos_loud[i].w;
		float age = TIME - pulse_time[i];
		if (age < 0.0 || age > lifetime) continue;

		float radius = age * wave_speed;
		float max_r = loud * 15.0;                 // louder sound reaches further
		float ring = 1.0 - smoothstep(0.0, ring_width, abs(d - radius));
		float trail = step(d, radius) * 0.25;      // faint fill behind the wavefront
		float facing = max(dot(world_normal, to_src / d), 0.0);
		float falloff = clamp(1.0 - d / max_r, 0.0, 1.0);
		float fade = 1.0 - age / lifetime;

		total += (ring + trail) * facing * falloff * fade * loud;
	}
	float banded = floor(clamp(total, 0.0, 1.0) * float(bands)) / float(bands);
	ALBEDO = albedo.rgb * banded;
}