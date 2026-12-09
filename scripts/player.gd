extends XROrigin3D

@onready
var left_hand: XRToolsHand = $LeftHand/LeftHand
@onready
var right_hand: XRToolsHand = $RightHand/RightHand

@onready
var audio_source: VASourceRelative = $AudioSource

@export
var objects: Array[StaticBody]

var playing: bool

@export
var light: OmniLight3D

var light_energy: float = 0.0
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var controller_values := get_trigger_values()
	print(controller_values["right_trigger"], " ", light_energy)
	if controller_values["right_trigger"] >= 0.9:
		if not playing:
			light_energy = controller_values["right_trigger"]
			play_audio()
			playing = true
	elif controller_values["right_trigger"] < 0.1:
		playing = false
	
	reduce_light_energy(delta)
	
	light.light_energy = light_energy

func reduce_light_energy(delta: float) -> void:
	light_energy -= (delta * 0.5)
	light_energy = clamp(light_energy, 0, 1)

func get_trigger_values() -> Dictionary[String, float]:
	var controller_values: Dictionary[String, float]
	controller_values["left_grip"] = left_hand._controller.get_float(left_hand.grip_action)
	controller_values["left_trigger"] = left_hand._controller.get_float(left_hand.trigger_action)
	
	controller_values["right_grip"] = right_hand._controller.get_float(right_hand.grip_action)
	controller_values["right_trigger"] = right_hand._controller.get_float(right_hand.trigger_action)
	
	return controller_values

func play_audio() -> void:
	audio_source.play(0)
