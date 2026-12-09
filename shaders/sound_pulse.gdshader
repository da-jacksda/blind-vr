shader_type spatial;
// Surfaces are dark until a sound wave reaches them.
// The sound data comes from the SoundPulses autoload (scripts/sound_pulses.gd).
render_mode unshaded, cull_back;

group_uniforms look;
uniform vec4 albedo : source_color = vec4(0.8, 0.85, 1.0, 1.0);
uniform vec4 wave_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform int bands : hint_range(1, 16) = 4;          // cel steps
uniform float rim_strength : hint_range(0.0, 2.0) = 0.6; // outline-ish edge on lit surfaces
uniform float rim_threshold : hint_range(0.0, 1.0) = 0.65;

group_uniforms wave;
uniform float wave_speed = 8.0;      // metres per second (slower than real sound so it reads)
uniform float ring_width = 0.6;      // thickness of the wavefront in metres
uniform float lifetime = 2.5;        // seconds a sound stays visible (keep in sync with SoundPulses)
uniform float max_range = 15.0;      // reach of a loudness 1.0 sound in metres
uniform float ring_boost = 1.5;      // brightness of the wavefront
uniform float trail_strength = 0.35; // afterglow behind the wavefront
uniform float min_facing : hint_range(0.0, 1.0) = 0.15; // light on surfaces facing away

group_uniforms;
const int MAX_PULSES = 16;
uniform vec4 pulse_data[MAX_PULSES]; // xyz = world position, w = loudness 0..1
uniform float pulse_age[MAX_PULSES]; // seconds since the sound started

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	float fill = 0.0;
	float ring = 0.0;

	for (int i = 0; i < MAX_PULSES; i++) {
		vec4 p = pulse_data[i];
		float loud = p.w;
		float age = pulse_age[i];
		if (loud <= 0.0 || age < 0.0 || age > lifetime) {
			continue;
		}
		vec3 to_src = p.xyz - world_pos;
		float d = max(length(to_src), 0.0001);
		float reach = loud * max_range;
		float radius = age * wave_speed;
		if (d > reach || d > radius + ring_width) {
			continue; // out of range, or the wave hasn't arrived yet
		}
		// Surfaces facing the sound light up more -> you can tell where it came from
		float facing = mix(min_facing, 1.0, max(dot(n, to_src / d), 0.0));
		float falloff = 1.0 - d / reach;
		float fade = 1.0 - age / lifetime;
		float front = 1.0 - smoothstep(0.0, ring_width, abs(d - radius));

		ring += front * facing * falloff * loud * ring_boost * sqrt(fade);
		fill += trail_strength * facing * falloff * loud * fade * fade;
	}

	float steps = float(bands);
	float lit = floor(clamp(fill + ring, 0.0, 1.0) * steps) / steps;
	float ring_banded = floor(clamp(ring, 0.0, 1.0) * steps) / steps;

	// Hard-edged rim on the silhouette, only where something is lit
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = step(rim_threshold, fresnel) * rim_strength * step(0.001, lit);

	vec3 col = albedo.rgb * lit;
	col += wave_color.rgb * ring_banded * 0.6;
	col += wave_color.rgb * rim * lit;
	ALBEDO = col;
}
