extends Camera3D
class_name CameraShake

@export var max_offset: float = 1.8
@export var max_roll: float = 0.06
@export var trauma_decay: float = 1.85
@export var noise_speed: float = 24.0
@export var frequency: float = 1.4

var trauma: float = 0.0
var _noise: FastNoiseLite
var _time: float = 0.0

func _ready() -> void:
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = frequency
	add_to_group("camera")

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	_time += delta * noise_speed
	trauma = maxf(0.0, trauma - trauma_decay * delta)
	var strength: float = trauma * trauma
	var offset := Vector3(
		_noise.get_noise_1d(_time) * max_offset * strength,
		_noise.get_noise_1d(_time + 137.0) * max_offset * strength,
		_noise.get_noise_1d(_time + 311.0) * max_offset * strength * 0.5
	)
	position = offset
	rotation.z = _noise.get_noise_1d(_time + 719.0) * max_roll * strength
