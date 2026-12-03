extends Node3D
class_name Main

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/Projectile.tscn")
const EXPLOSION_SCENE: PackedScene = preload("res://scenes/Explosion.tscn")
const SCREEN_FLASH_SCRIPT: Script = preload("res://scripts/ScreenFlash.gd")

const AMMO: Dictionary = {
	"fab": {"label": "ФАБ-3000", "kind": 0, "power": 1.0, "color": Color(0.95, 0.72, 0.22)},
	"nuclear": {"label": "ЯДЕРКА", "kind": 1, "power": 2.8, "color": Color(0.55, 1.0, 0.62)},
	"shahed": {"label": "ШАХЕД", "kind": 2, "power": 0.6, "color": Color(0.82, 0.83, 0.88)},
	"geran": {"label": "ГЕРАНЬ", "kind": 3, "power": 0.8, "color": Color(0.78, 0.72, 0.58)},
	"gerbera": {"label": "ГЕРБЕРА", "kind": 4, "power": 0.45, "color": Color(0.62, 0.86, 0.98)},
}
const AMMO_ORDER: Array[String] = ["fab", "nuclear", "shahed", "geran", "gerbera"]

var selected_key: String = "fab"
var strike_distance: float = 180.0
var bunker: Node3D
var target_marker: MeshInstance3D
var top_bar: Control
var bottom_bar: Control
var ammo_buttons: Dictionary = {}
var distance_label: Label
var status_label: Label

@onready var camera_rig: TouchCamera = $CameraRig
@onready var environment_node: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var projectile_container: Node3D = $Projectiles
@onready var explosion_container: Node3D = $Explosions
@onready var ui_layer: CanvasLayer = $UI

func _ready() -> void:
	_setup_environment()
	_build_world()
	_build_ui()
	camera_rig.target = bunker
	camera_rig.set_top_bar(top_bar)
	camera_rig.set_bottom_bar(bottom_bar)
	_refresh_labels()

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.03, 0.07)
	sky_mat.sky_horizon_color = Color(0.30, 0.13, 0.07)
	sky_mat.sky_curve = 0.22
	sky_mat.ground_bottom_color = Color(0.03, 0.03, 0.035)
	sky_mat.ground_horizon_color = Color(0.16, 0.11, 0.08)
	sky_mat.sun_angle_max = 18.0
	sky.material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.3
	env.tonemap_white = 1.0
	env.glow_enabled = true
	env.glow_intensity = 1.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.7
	env.glow_hdr_threshold = 0.8
	env.glow_hdr_scale = 2.2
	env.fog_enabled = true
	env.fog_color = Color(0.11, 0.09, 0.08)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.35
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.2
	env.adjustment_brightness = 1.03
	environment_node.environment = env

	sun.rotation_degrees = Vector3(-38.0, 145.0, 0.0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.82, 0.68)
	sun.shadow_enabled = false

func _build_world() -> void:
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(4000.0, 4000.0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.17, 0.16, 0.14)
	ground_mat.roughness = 0.96
	ground_mat.metallic = 0.0
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = ground_mesh
	ground.material_override = ground_mat
	ground.position.y = -0.06
	add_child(ground)

	bunker = Node3D.new()
	bunker.name = "Bunker"
	add_child(bunker)
	_add_box(bunker, Vector3(22.0, 4.0, 15.0), Vector3(0.0, 2.0, 0.0), Color(0.13, 0.14, 0.145))
	_add_box(bunker, Vector3(13.0, 2.4, 10.0), Vector3(0.0, 5.0, 0.0), Color(0.16, 0.17, 0.165))
	_add_box(bunker, Vector3(6.0, 1.2, 5.0), Vector3(0.0, 6.8, 0.0), Color(0.10, 0.11, 0.115))
	_add_box(bunker, Vector3(3.2, 1.6, 3.2), Vector3(0.0, 8.1, 0.0), Color(0.08, 0.09, 0.09))
	for i in range(10):
		var a := TAU * float(i) / 10.0
		_add_box(bunker, Vector3(2.6, 1.1, 1.7), Vector3(cos(a) * 14.0, 0.55, sin(a) * 10.0), Color(0.23, 0.21, 0.17))
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.albedo_color = Color(1.0, 0.15, 0.08)
	var beacon := SphereMesh.new()
	beacon.radius = 0.32
	var beacon_mi := MeshInstance3D.new()
	beacon_mi.mesh = beacon
	beacon_mi.material_override = beacon_mat
	beacon_mi.position = Vector3(0.0, 9.1, 0.0)
	bunker.add_child(beacon_mi)

	var torus := TorusMesh.new()
	torus.inner_radius = 7.0
	torus.outer_radius = 7.7
	torus.rings = 8
	torus.radial_segments = 64
	var marker_mat := StandardMaterial3D.new()
	marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_mat.albedo_color = Color(1.0, 0.38, 0.12)
	target_marker = MeshInstance3D.new()
	target_marker.name = "TargetMarker"
	target_marker.mesh = torus
	target_marker.material_override = marker_mat
	target_marker.position = Vector3(0.0, 0.12, -strike_distance)
	add_child(target_marker)

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mat.metallic = 0.08
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _build_ui() -> void:
	top_bar = PanelContainer.new()
	top_bar.name = "TopBar"
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 20.0
	top_bar.offset_right = -20.0
	top_bar.offset_top = 20.0
	top_bar.offset_bottom = 170.0
	top_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.035, 0.05, 0.86)))
	ui_layer.add_child(top_bar)

	var ammo_row := HBoxContainer.new()
	ammo_row.add_theme_constant_override("separation", 14)
	top_bar.add_child(ammo_row)
	var group := ButtonGroup.new()
	for key in AMMO_ORDER:
		var cfg: Dictionary = AMMO[key]
		var color: Color = cfg["color"]
		var button := Button.new()
		button.text = String(cfg["label"])
		button.button_group = group
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(232.0, 112.0)
		button.add_theme_font_size_override("font_size", 36)
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(color.r * 0.16, color.g * 0.16, color.b * 0.16, 0.95)
		normal.border_color = color
		normal.set_border_width_all(4)
		normal.set_corner_radius_all(18)
		normal.content_margin_left = 10.0
		normal.content_margin_right = 10.0
		button.add_theme_stylebox_override("normal", normal)
		var hover := normal.duplicate()
		hover.bg_color = Color(color.r * 0.34, color.g * 0.34, color.b * 0.34, 1.0)
		button.add_theme_stylebox_override("hover", hover)
		var pressed := normal.duplicate()
		pressed.bg_color = Color(color.r * 0.7, color.g * 0.7, color.b * 0.7, 1.0)
		button.add_theme_stylebox_override("pressed", pressed)
		ammo_row.add_child(button)
		ammo_buttons[key] = button
		button.toggled.connect(_on_ammo_toggled.bind(key))
		if key == selected_key:
			button.button_pressed = true

	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	status_label.offset_left = -620.0
	status_label.offset_right = 620.0
	status_label.offset_top = 188.0
	status_label.offset_bottom = 252.0
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 36)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.7))
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(status_label)

	bottom_bar = PanelContainer.new()
	bottom_bar.name = "BottomBar"
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.offset_left = 20.0
	bottom_bar.offset_right = -20.0
	bottom_bar.offset_top = -430.0
	bottom_bar.offset_bottom = -20.0
	bottom_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.035, 0.05, 0.88)))
	ui_layer.add_child(bottom_bar)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	bottom_bar.add_child(column)

	distance_label = Label.new()
	distance_label.text = "ДИСТАНЦИЯ: 180 м"
	distance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	distance_label.add_theme_font_size_override("font_size", 42)
	distance_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.5))
	column.add_child(distance_label)

	var slider := HSlider.new()
	slider.name = "DistanceSlider"
	slider.custom_minimum_size = Vector2(0.0, 120.0)
	slider.min_value = 40.0
	slider.max_value = 700.0
	slider.step = 5.0
	slider.value = strike_distance
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12, 0.12, 0.14, 1.0)
	track.set_corner_radius_all(16)
	track.content_margin_top = 18.0
	track.content_margin_bottom = 18.0
	slider.add_theme_stylebox_override("slider", track)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(1.0, 0.52, 0.12, 1.0)
	grabber.set_corner_radius_all(16)
	grabber.content_margin_left = 36.0
	grabber.content_margin_right = 36.0
	grabber.content_margin_top = 46.0
	grabber.content_margin_bottom = 46.0
	slider.add_theme_stylebox_override("grabber_area", grabber)
	var grabber_hi := grabber.duplicate()
	grabber_hi.bg_color = Color(1.0, 0.78, 0.32, 1.0)
	slider.add_theme_stylebox_override("grabber_area_highlight", grabber_hi)
	column.add_child(slider)
	slider.value_changed.connect(_on_distance_changed)

	var fire_button := Button.new()
	fire_button.name = "FireButton"
	fire_button.text = "ПУСК"
	fire_button.custom_minimum_size = Vector2(0.0, 170.0)
	fire_button.add_theme_font_size_override("font_size", 66)
	var fire_normal := StyleBoxFlat.new()
	fire_normal.bg_color = Color(0.62, 0.12, 0.05, 1.0)
	fire_normal.border_color = Color(1.0, 0.55, 0.18)
	fire_normal.set_border_width_all(5)
	fire_normal.set_corner_radius_all(22)
	fire_button.add_theme_stylebox_override("normal", fire_normal)
	var fire_hover := fire_normal.duplicate()
	fire_hover.bg_color = Color(0.85, 0.22, 0.06, 1.0)
	fire_button.add_theme_stylebox_override("hover", fire_hover)
	var fire_pressed := fire_normal.duplicate()
	fire_pressed.bg_color = Color(1.0, 0.5, 0.12, 1.0)
	fire_button.add_theme_stylebox_override("pressed", fire_pressed)
	column.add_child(fire_button)
	fire_button.pressed.connect(_on_fire_pressed)

	var flash := ColorRect.new()
	flash.name = "ScreenFlash"
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1.0, 1.0, 1.0, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_script(SCREEN_FLASH_SCRIPT)
	flash.add_to_group("screen_flash")
	ui_layer.add_child(flash)

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(22)
	style.set_border_width_all(2)
	style.border_color = Color(0.32, 0.36, 0.45, 0.7)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	return style

func _on_ammo_toggled(pressed: bool, key: String) -> void:
	if pressed:
		selected_key = key
		_refresh_labels()

func _on_distance_changed(value: float) -> void:
	strike_distance = value
	if target_marker != null:
		target_marker.position.z = -strike_distance
	_refresh_labels()

func _refresh_labels() -> void:
	var cfg: Dictionary = AMMO[selected_key]
	if distance_label != null:
		distance_label.text = "ДИСТАНЦИЯ: %d м" % int(strike_distance)
	if status_label != null:
		status_label.text = "СНАРЯД: %s   |   СВАЙП — КАМЕРА   |   ЩИПОК — ЗУМ" % String(cfg["label"])

func _on_fire_pressed() -> void:
	var cfg: Dictionary = AMMO[selected_key]
	var projectile: Node = PROJECTILE_SCENE.instantiate()
	projectile_container.add_child(projectile)
	var from: Vector3 = bunker.global_position + Vector3(0.0, 7.0, 0.0)
	var to: Vector3 = Vector3(0.0, 0.0, -strike_distance)
	projectile.connect("exploded", Callable(self, "_on_projectile_exploded"))
	projectile.call("launch", from, to, cfg)

func _on_projectile_exploded(kind: int, hit_position: Vector3, power: float) -> void:
	var explosion: Node = EXPLOSION_SCENE.instantiate()
	explosion_container.add_child(explosion)
	explosion.call("detonate", hit_position, power, kind)
