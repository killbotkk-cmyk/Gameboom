extends Node3D
class_name Projectile

signal exploded(kind: int, hit_position: Vector3, power: float)

enum Kind { FAB, NUCLEAR, SHAHED, GERAN, GERBERA }

const SMOKE_SHADER: Shader = preload("res://shaders/smoke.gdshader")

@export var kind: int = Kind.FAB
@export var power: float = 1.0
@export var speed: float = 58.0
@export var gravity: float = 32.0
@export var wobble_amplitude: float = 1.3
@export var wobble_frequency: float = 2.1

var target_point: Vector3 = Vector3.ZERO
var _origin: Vector3 = Vector3.ZERO
var _velocity: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _is_drone: bool = false
var _spawn_distance: float = 1.0
var _detonated: bool = false
var _audio: AudioStreamPlayer3D
var _trail: GPUParticles3D
var _visual: Node3D

static var _drone_wav: AudioStreamWAV

func launch(from: Vector3, to: Vector3, cfg: Dictionary) -> void:
	kind = int(cfg.get("kind", Kind.FAB))
	power = float(cfg.get("power", 1.0))
	target_point = to
	_origin = from
	_is_drone = kind >= Kind.SHAHED
	_build_visual(Color(cfg.get("color", Color.WHITE)))

	if _is_drone:
		global_position = from
		var flat: Vector3 = to - from
		flat.y = 0.0
		_spawn_distance = maxf(flat.length(), 1.0)
		_velocity = flat.normalized() * speed
		_build_audio()
		_build_trail()
	else:
		global_position = Vector3(to.x, from.y + 280.0, to.z)
		_velocity = Vector3(0.0, -6.0, 0.0)

func _physics_process(delta: float) -> void:
	if _detonated:
		return
	_elapsed += delta

	if _is_drone:
		var flat: Vector3 = target_point - global_position
		flat.y = 0.0
		var remaining: float = flat.length()
		if remaining > 0.5:
			_velocity = _velocity.lerp(flat.normalized() * speed, clampf(delta * 2.5, 0.0, 1.0))
		global_position += _velocity * delta
		var progress: float = clampf(1.0 - remaining / _spawn_distance, 0.0, 1.0)
		var base_y: float = lerpf(_origin.y, 4.0, progress)
		global_position.y = base_y + sin(_elapsed * wobble_frequency) * wobble_amplitude
		_visual.look_at(global_position + _velocity, Vector3.UP)
		if remaining < 3.5:
			_detonate()
	else:
		_velocity.y -= gravity * delta
		global_position += _velocity * delta
		_visual.rotation.x = -PI * 0.5
		_visual.rotate_y(delta * 3.0)
		if global_position.y <= target_point.y + 1.0:
			global_position.y = target_point.y + 1.0
			_detonate()

func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	exploded.emit(kind, global_position, power)
	queue_free()

func _build_visual(color: Color) -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.55
	mat.roughness = 0.34

	if _is_drone:
		var body := CylinderMesh.new()
		body.top_radius = 0.55
		body.bottom_radius = 0.55
		body.height = 2.6
		body.radial_segments = 16
		var body_mi := MeshInstance3D.new()
		body_mi.mesh = body
		body_mi.material_override = mat
		body_mi.rotation.x = PI * 0.5
		_visual.add_child(body_mi)
		for i in range(4):
			var arm := BoxMesh.new()
			arm.size = Vector3(3.4, 0.14, 0.2)
			var arm_mi := MeshInstance3D.new()
			arm_mi.mesh = arm
			arm_mi.material_override = mat
			arm_mi.rotation.y = PI * 0.25 + PI * 0.5 * float(i)
			_visual.add_child(arm_mi)
		var glow_mat := StandardMaterial3D.new()
		glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow_mat.albedo_color = Color(1.0, 0.18, 0.08)
		var lamp := SphereMesh.new()
		lamp.radius = 0.2
		var lamp_mi := MeshInstance3D.new()
		lamp_mi.mesh = lamp
		lamp_mi.material_override = glow_mat
		lamp_mi.position = Vector3(0.0, -0.35, -1.2)
		_visual.add_child(lamp_mi)
	else:
		var body := CapsuleMesh.new()
		body.radius = 0.85
		body.height = 4.2
		var body_mi := MeshInstance3D.new()
		body_mi.mesh = body
		body_mi.material_override = mat
		_visual.add_child(body_mi)
		var fin := BoxMesh.new()
		fin.size = Vector3(3.2, 0.18, 1.0)
		var fin_mi := MeshInstance3D.new()
		fin_mi.mesh = fin
		fin_mi.material_override = mat
		fin_mi.position = Vector3(0.0, 1.6, 0.0)
		_visual.add_child(fin_mi)

func _build_audio() -> void:
	if _drone_wav == null:
		_drone_wav = _generate_drone_wav()
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "DroneEngine"
	_audio.stream = _drone_wav
	_audio.volume_db = -13.0
	_audio.max_distance = 100.0
	_audio.unit_size = 6.0
	_audio.autoplay = true
	add_child(_audio)

func _generate_drone_wav() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase1 := 0.0
	var phase2 := 0.0
	for i in range(frames):
		phase1 += TAU * 92.0 / float(rate)
		phase2 += TAU * 184.0 / float(rate)
		var value: float = sin(phase1) * 0.34 + sin(phase2) * 0.16 + sin(phase1 * 0.5) * 0.12
		value += (randf() * 2.0 - 1.0) * 0.04
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav

func _build_trail() -> void:
	_trail = GPUParticles3D.new()
	_trail.name = "SmokeTrail"
	_trail.amount = 56
	_trail.lifetime = 2.6
	_trail.local_coords = false
	_trail.emitting = true
	_trail.randomness = 0.7

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.5
	process.direction = Vector3(0.0, 0.35, 0.0)
	process.spread = 0.35
	process.initial_velocity_min = 0.2
	process.initial_velocity_max = 1.8
	process.gravity = Vector3(0.0, 0.8, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.6

	var gradient := Gradient.new()
	gradient.add_point(0.0, Color(0.35, 0.35, 0.35, 0.0))
	gradient.add_point(0.25, Color(0.26, 0.26, 0.26, 0.4))
	gradient.add_point(1.0, Color(0.08, 0.08, 0.08, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	_trail.process_material = process

	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 2.6)
	var material := ShaderMaterial.new()
	material.shader = SMOKE_SHADER
	quad.material = material
	_trail.draw_pass_1 = quad
	add_child(_trail)
