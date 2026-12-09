extends XROrigin3D

@onready
var left_hand: XRToolsHand = $LeftHand/LeftHand
@onready
var right_hand: XRToolsHand = $RightHand/RightHand

@onready
var audio_source: VASourceRelative = $AudioSource

@export
var objects: Array[StaticBody]

## How fast the trigger must be pulled (trigger units per second) for a full-volume snap.
## A quick pull is a loud snap, a slow squeeze is a quiet one.
@export
var full_loudness_pull_speed: float = 12.0
@export_range(0.0, 1.0)
var min_loudness: float = 0.15

const PRESS_THRESHOLD := 0.9
const RELEASE_THRESHOLD := 0.1

var playing: bool = false
var _prev_trigger: float = 0.0
var _peak_pull_speed: float = 0.0


func _process(delta: float) -> void:
	var controller_values := get_trigger_values()
	var trigger: float = controller_values["right_trigger"]
	var pull_speed := (trigger - _prev_trigger) / maxf(delta, 0.0001)
	_prev_trigger = trigger

	if trigger < RELEASE_THRESHOLD:
		playing = false
		_peak_pull_speed = 0.0
	elif not playing:
		_peak_pull_speed = maxf(_peak_pull_speed, pull_speed)
		if trigger >= PRESS_THRESHOLD:
			playing = true
			var loudness := clampf(_peak_pull_speed / full_loudness_pull_speed, min_loudness, 1.0)
			make_sound(right_hand.global_position, loudness)

	# Desktop testing without the headset: Enter/Space makes a full-volume sound at the head.
	if Input.is_action_just_pressed("ui_accept"):
		make_sound($XRCamera3D.global_position, 1.0)


func make_sound(at: Vector3, loudness: float) -> void:
	play_audio()
	SoundPulses.emit_sound(at, loudness)


func get_trigger_values() -> Dictionary[String, float]:
	var controller_values: Dictionary[String, float] = {
		"left_grip": 0.0, "left_trigger": 0.0, "right_grip": 0.0, "right_trigger": 0.0,
	}
	if left_hand._controller:
		controller_values["left_grip"] = left_hand._controller.get_float(left_hand.grip_action)
		controller_values["left_trigger"] = left_hand._controller.get_float(left_hand.trigger_action)
	if right_hand._controller:
		controller_values["right_grip"] = right_hand._controller.get_float(right_hand.grip_action)
		controller_values["right_trigger"] = right_hand._controller.get_float(right_hand.trigger_action)
	return controller_values


func play_audio() -> void:
	audio_source.play(0)
