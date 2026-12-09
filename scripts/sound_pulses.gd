extends Node
## Autoload: keeps the most recent sounds and feeds them to the sound pulse shader.
## Call SoundPulses.emit_sound(position, loudness) from anything that makes noise.

## Emitted for every sound, so gameplay (e.g. enemies that hear) can react too.
signal sound_emitted(position: Vector3, loudness: float)

const MAX_PULSES := 16 # must match MAX_PULSES in shaders/sound_pulse.gdshader

## Every mesh that uses this material reacts to sounds.
const PULSE_MATERIAL: ShaderMaterial = preload("res://materials/sound_pulse_material.tres")

var _pulse_data := PackedVector4Array()
var _pulse_age := PackedFloat32Array()
var _next := 0


func _ready() -> void:
	_pulse_data.resize(MAX_PULSES)
	_pulse_age.resize(MAX_PULSES)
	for i in MAX_PULSES:
		_pulse_data[i] = Vector4.ZERO
		_pulse_age[i] = 1.0e6 # long expired
	_push()


## loudness 0..1 controls brightness and how far the wave travels.
func emit_sound(position: Vector3, loudness: float) -> void:
	loudness = clampf(loudness, 0.0, 1.0)
	_pulse_data[_next] = Vector4(position.x, position.y, position.z, loudness)
	_pulse_age[_next] = 0.0
	_next = (_next + 1) % MAX_PULSES
	_push()
	sound_emitted.emit(position, loudness)


func _process(delta: float) -> void:
	# Ages are counted here rather than with the shader's TIME, which wraps around.
	for i in MAX_PULSES:
		_pulse_age[i] += delta
	_push()


func _push() -> void:
	PULSE_MATERIAL.set_shader_parameter("pulse_data", _pulse_data)
	PULSE_MATERIAL.set_shader_parameter("pulse_age", _pulse_age)
