extends Node3D
class_name Explosion

const FIRE_SHADER: Shader = preload("res://shaders/fire.gdshader")
const SMOKE_SHADER: Shader = preload("res://shaders/smoke.gdshader")
const SHOCKWAVE_SHADER: Shader = preload("res://shaders/shockwave.gdshader")

var power: float = 1.0
var kind: int = 0
var _t: float = 0.0
var _core: MeshInstance3D
var _wave_outer: MeshInstance3D
var _wave_inner: MeshInstance3D
var _light: OmniLight3D
var _fire: GPUParticles3D
var _smoke: GPUParticles3D
var _sparks: GPUParticles3D
var _column: GPUParticles3D
var _light_base: float = 60.0

static var _boom_wav: AudioStreamWAV

func detonate(pos: Vector3, p: float, k: int) -> void:
	global_position = pos
	power = maxf(p, 0.1)
	kind = k
	_build_core()
	_build_shockwaves()
	_build_light()
	_build_fire()
	_build_smoke()
	_build_sparks()
	if kind == 1:
		_build_mushroom_column()
	_play_boom()
	_shake_and_flash()

func _process(delta: float) -> void:
	_t += delta
	var wave_time: float = 0.75 + 0.55 * power
	var outer_progress: float = clampf(_t / wave_time, 0.0, 1.0)
	_set_wave(_wave_outer, outer_progress)
	var inner_progress: float = clampf((_t - 0.14) / (wave_time * 1.35), 0.0, 1.0)
	_set_wave(_wave_inner, inner_progress)

	var core_scale: float = (12.0 + 14.0 * power) * pow(1.0 - clampf(_t / 0.55, 0.0, 1.0), 2.0)
	_core.scale = Vector3.ONE * maxf(0.01, core_scale)
	_core.visible = core_scale > 0.15
	_light.light_energy = _light_base * pow(1.0 - clampf(_t / (0.5 + 0.2 * power), 0.0, 1.0), 2.0)

	if _t > 9.0:
		queue_free()

func _set_wave(wave: MeshInstance3D, progress: float) -> void:
	if wave == null:
		return
	var material := wave.material_override as ShaderMaterial
	if material != null:
		material.set_shader_parameter("progress", progress)
	wave.visible = progress < 1.0

func _build_core() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.radial_segments = 32
	mesh.rings = 20
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.86, 0.52)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.72, 0.34)
	material.emission_energy = 8.0
	_core = MeshInstance3D.new()
	_core.name = "CoreFlash"
	_core.mesh = mesh
	_core.material_override = material
	add_child(_core)

func _build_shockwaves() -> void:
	_wave_outer = _make_wave(Color(1.0, 0.78, 0.42, 1.0), Color(1.0, 1.0, 0.9, 1.0), 78.0 * power, 0.22, 0.18)
	_wave_inner = _make_wave(Color(0.82, 0.92, 1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0), 45.0 * power, 0.34, 0.11)

func _make_wave(wave_color: Color, core_color: Color, radius: float, thickness: float, distortion: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.radial_segments = 48
	mesh.rings = 32
	var material := ShaderMaterial.new()
	material.shader = SHOCKWAVE_SHADER
	material.set_shader_parameter("wave_color", wave_color)
	material.set_shader_parameter("core_color", core_color)
	material.set_shader_parameter("thickness", thickness)
	material.set_shader_parameter("distortion", distortion)
	material.set_shader_parameter("noise_scale", 3.5)
	material.set_shader_parameter("noise_speed", 1.4)
	material.set_shader_parameter("rim_power", 2.2)
	material.set_shader_parameter("opacity", 1.0)
	material.set_shader_parameter("progress", 0.0)
	var wave := MeshInstance3D.new()
	wave.mesh = mesh
	wave.material_override = material
	wave.scale = Vector3.ONE * radius
	add_child(wave)
	return wave

func _build_light() -> void:
	_light_base = 95.0 * power
	_light = OmniLight3D.new()
	_light.name = "BlastLight"
	_light.light_color = Color(1.0, 0.73, 0.4)
	_light.light_energy = _light_base
	_light.omni_range = 58.0 * power
	_light.shadow_enabled = false
	add_child(_light)

func _make_quad(size: float, shader: Shader) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var material := ShaderMaterial.new()
	material.shader = shader
	quad.material = material
	return quad

func _color_ramp(points: Array) -> GradientTexture1D:
	var gradient := Gradient.new()
	for entry in points:
		gradient.add_point(entry[0], entry[1])
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture

func _build_fire() -> void:
	_fire = GPUParticles3D.new()
	_fire.name = "Fire"
	_fire.amount = int(clamp(280.0 * power, 120.0, 720.0))
	_fire.lifetime = 1.7
	_fire.one_shot = true
	_fire.explosiveness = 0.12
	_fire.local_coords = false
	_fire.randomness = 0.85

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.8 * power
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 0.75
	process.initial_velocity_min = 5.0 * power
	process.initial_velocity_max = 24.0 * power
	process.gravity = Vector3(0.0, -3.0, 0.0)
	process.linear_accel_min = -2.0
	process.linear_accel_max = 4.0
	process.scale_min = 1.2 * power
	process.scale_max = 4.5 * power
	process.color_ramp = _color_ramp([
		[0.0, Color(1.0, 1.0, 0.85, 1.0)],
		[0.25, Color(1.0, 0.75, 0.25, 1.0)],
		[0.65, Color(1.0, 0.22, 0.03, 0.85)],
		[1.0, Color(0.25, 0.03, 0.01, 0.0)],
	])
	_fire.process_material = process
	_fire.draw_pass_1 = _make_quad(3.2, FIRE_SHADER)
	add_child(_fire)
	_fire.emitting = true

func _build_smoke() -> void:
	_smoke = GPUParticles3D.new()
	_smoke.name = "Smoke"
	_smoke.amount = int(clamp(210.0 * power, 100.0, 620.0))
	_smoke.lifetime = 6.0
	_smoke.one_shot = true
	_smoke.explosiveness = 0.08
	_smoke.local_coords = false
	_smoke.randomness = 0.9

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 3.0 * power
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 0.85
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 9.0 * power
	process.gravity = Vector3(0.0, 1.4, 0.0)
	process.scale_min = 3.0 * power
	process.scale_max = 9.0 * power
	process.color_ramp = _color_ramp([
		[0.0, Color(0.17, 0.16, 0.15, 0.0)],
		[0.14, Color(0.12, 0.11, 0.1, 0.78)],
		[0.6, Color(0.09, 0.085, 0.08, 0.58)],
		[1.0, Color(0.05, 0.05, 0.05, 0.0)],
	])
	_smoke.process_material = process
	_smoke.draw_pass_1 = _make_quad(5.0, SMOKE_SHADER)
	add_child(_smoke)
	_smoke.emitting = true

func _build_sparks() -> void:
	_sparks = GPUParticles3D.new()
	_sparks.name = "Sparks"
	_sparks.amount = int(clamp(380.0 * power, 150.0, 900.0))
	_sparks.lifetime = 1.9
	_sparks.one_shot = true
	_sparks.explosiveness = 0.02
	_sparks.local_coords = false

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.0 * power
	process.spread = 1.0
	process.initial_velocity_min = 22.0 * power
	process.initial_velocity_max = 70.0 * power
	process.gravity = Vector3(0.0, -28.0, 0.0)
	process.scale_min = 0.06
	process.scale_max = 0.28
	process.color_ramp = _color_ramp([
		[0.0, Color(1.0, 1.0, 0.6, 1.0)],
		[0.4, Color(1.0, 0.45, 0.05, 1.0)],
		[1.0, Color(0.5, 0.08, 0.0, 0.0)],
	])
	_sparks.process_material = process
	_sparks.draw_pass_1 = _make_quad(0.8, FIRE_SHADER)
	add_child(_sparks)
	_sparks.emitting = true

func _build_mushroom_column() -> void:
	_column = GPUParticles3D.new()
	_column.name = "MushroomColumn"
	_column.amount = 320
	_column.lifetime = 7.0
	_column.one_shot = true
	_column.explosiveness = 0.16
	_column.local_coords = false
	_column.randomness = 0.6

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 4.0
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 0.17
	process.initial_velocity_min = 18.0
	process.initial_velocity_max = 34.0
	process.gravity = Vector3(0.0, -2.0, 0.0)
	process.scale_min = 4.0
	process.scale_max = 11.0
	process.color_ramp = _color_ramp([
		[0.0, Color(0.6, 0.58, 0.55, 0.0)],
		[0.15, Color(0.16, 0.15, 0.14, 0.8)],
		[0.7, Color(0.1, 0.095, 0.09, 0.6)],
		[1.0, Color(0.06, 0.06, 0.06, 0.0)],
	])
	_column.process_material = process
	_column.draw_pass_1 = _make_quad(7.0, SMOKE_SHADER)
	add_child(_column)
	_column.emitting = true

func _play_boom() -> void:
	if _boom_wav == null:
		_boom_wav = _generate_boom_wav()
	var player := AudioStreamPlayer.new()
	player.name = "Boom"
	player.stream = _boom_wav
	player.volume_db = clampf(-12.0 + 5.0 * power, -24.0, 4.0)
	player.autoplay = true
	add_child(player)

func _generate_boom_wav() -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * 3.0)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / float(rate)
		var envelope: float = exp(-t * 2.2)
		var sweep: float = 120.0 * exp(-t * 1.6) + 28.0
		phase += TAU * sweep / float(rate)
		var noise: float = (randf() * 2.0 - 1.0) * exp(-t * 5.0) * 0.6
		var value: float = (sin(phase) * 0.5 + noise) * envelope
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func _shake_and_flash() -> void:
	var camera := get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("add_trauma"):
		camera.call("add_trauma", clampf(0.28 * power, 0.05, 1.0))
	var flash := get_tree().get_first_node_in_group("screen_flash")
	if flash != null and flash.has_method("flash"):
		flash.call("flash", clampf(0.32 + 0.26 * power, 0.0, 1.0), clampf(0.35 + 0.25 * power, 0.2, 1.2))
