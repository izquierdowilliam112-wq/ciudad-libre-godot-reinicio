extends Node3D

# Low-poly mobile prototype: procedural geometry, no third-party assets.
const ROAD_WIDTH := 12.0
var car: CharacterBody3D
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var track_s := 0.0
var ui_speed: Label
var ui_lap: Label
var elapsed := 0.0
var checkpoints := 0
var last_checkpoint := 0
var touch := {"left": false, "right": false, "gas": false, "brake": false}

func _ready() -> void:
	_build_world()
	_build_car()
	_build_camera()
	_build_ui()

func _process(delta: float) -> void:
	elapsed += delta
	var steer_axis: float = float(Input.is_action_pressed("steer_right") or touch.right) - float(Input.is_action_pressed("steer_left") or touch.left)
	var throttle: bool = Input.is_action_pressed("accelerate") or touch.gas
	var braking: bool = Input.is_action_pressed("brake") or touch.brake
	var accel: float = (14.0 if throttle else -4.0) - (19.0 if braking else 0.0)
	speed = clamp(speed + accel * delta, 0.0, 33.0)
	steering = move_toward(steering, steer_axis, delta * 2.9)
	var lane_curve: float = sin(track_s * 0.032) * 0.003
	track_s += speed * delta
	car.rotation.y = lerp_angle(car.rotation.y, -steering * 0.44 - lane_curve * 70.0, delta * 2.4)
	var forward: Vector3 = -car.global_transform.basis.z
	var lateral: Vector3 = car.global_transform.basis.x
	car.velocity = forward * speed + lateral * steering * speed * 0.62
	car.move_and_slide()
	var p: Vector3 = car.global_position
	if abs(p.x) > 10.3 or p.z < -25.0 or p.z > 230.0:
		speed = min(speed, 5.0)
		car.global_position.x = clamp(p.x, -10.0, 10.0)
		car.global_position.z = clamp(p.z, -24.5, 229.5)
	if int(track_s / 245.0) > last_checkpoint:
		last_checkpoint = int(track_s / 245.0)
		checkpoints += 1
	ui_speed.text = "%03d  KM/H" % int(speed * 5.0)
	ui_lap.text = "MALECÓN  •  SECTOR %02d   |   %s" % [checkpoints + 1, _clock(elapsed)]
	_update_camera(delta)

func _clock(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]

func _mat(color: Color, rough: float = 0.86) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = _mat(color)
	parent.add_child(node)
	if collision:
		var body := StaticBody3D.new()
		body.position = pos
		parent.add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
	return node

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.72, 0.8)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.67, 0.77, 0.83)
	e.fog_density = 0.004
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	_box(self, Vector3(0, -0.32, 102), Vector3(260, 0.5, 300), Color(0.24, 0.39, 0.31))
	_box(self, Vector3(0, -0.05, 102), Vector3(ROAD_WIDTH, 0.18, 270), Color(0.105, 0.12, 0.14))
	for side in [-1, 1]:
		_box(self, Vector3(side * 7.0, 0.1, 102), Vector3(1.8, 0.28, 270), Color(0.73, 0.69, 0.58))
		_box(self, Vector3(side * 8.2, 0.55, 102), Vector3(0.55, 1.1, 270), Color(0.87, 0.78, 0.56), true)
		for z in range(-25, 238, 12):
			_box(self, Vector3(side * 1.95, 0.055, z), Vector3(0.13, 0.025, 5.5), Color(0.9, 0.82, 0.54))
			_box(self, Vector3(side * 6.0, 0.14, z), Vector3(0.45, 0.27, 5.5), Color(0.83, 0.76, 0.62))
		for i in range(11):
			var z: float = -18.0 + i * 24.0
			var h: float = 8.0 + float((i * 7) % 5) * 2.0
			var width: float = 7.0 + float(i % 3) * 2.0
			var palette := [Color("#d7a05d"), Color("#d7d2bc"), Color("#87a9a0"), Color("#c98169"), Color("#e2c878")]
			_box(self, Vector3(side * (12 + width / 2), h / 2, z), Vector3(width, h, 17), palette[i % palette.size()])
			for floor in range(1, int(h / 2.7)):
				for win in range(2, int(width / 2.0)):
					_box(self, Vector3(side * (12 + win * 1.8), floor * 2.5, z + 8.65), Vector3(0.9, 1.25, 0.12), Color(0.13, 0.28, 0.34))
	for x in range(-5, 6):
		_box(self, Vector3(x, 0.07, 12), Vector3(0.72, 0.035, 1.0), Color(0.94, 0.92, 0.83))
	_box(self, Vector3(-5.3, 2.6, 18), Vector3(0.3, 5.2, 0.35), Color(0.94, 0.48, 0.18))
	_box(self, Vector3(5.3, 2.6, 18), Vector3(0.3, 5.2, 0.35), Color(0.94, 0.48, 0.18))
	_box(self, Vector3(0, 5.1, 18), Vector3(10.9, 0.35, 0.35), Color(0.94, 0.48, 0.18))
	for z in range(-10, 230, 30):
		for side in [-1, 1]:
			_box(self, Vector3(side * 9.2, 3.1, z), Vector3(0.18, 6.2, 0.18), Color(0.16, 0.19, 0.19))
			_box(self, Vector3(side * 9.0, 6.1, z), Vector3(0.9, 0.18, 0.28), Color(0.95, 0.83, 0.54))
			var trunk := _box(self, Vector3(side * 13.0, 2.4, z + 8), Vector3(0.55, 4.8, 0.55), Color(0.42, 0.29, 0.18))
			trunk.rotation.z = -0.09 * side
			for j in range(5):
				var leaf := _box(self, Vector3(side * 13.0, 4.9, z + 8), Vector3(0.38, 0.12, 3.5), Color(0.14, 0.39, 0.24))
				leaf.rotation.y = j * TAU / 5.0
	_box(self, Vector3(42, -0.45, 102), Vector3(65, 0.1, 300), Color(0.12, 0.43, 0.59))

func _build_car() -> void:
	car = CharacterBody3D.new()
	car.position = Vector3(0, 0.55, 0)
	add_child(car)
	var paint := _mat(Color("#e94b30"), 0.35)
	var dark := _mat(Color("#18242a"))
	var glass := _mat(Color("#8cc6d0"), 0.22)
	var tire := _mat(Color("#101214"))
	var lamp := _mat(Color("#fff0c2"))
	_add_box_mesh(car, Vector3(0, 0.0, 0), Vector3(1.85, 0.55, 3.7), paint)
	_add_box_mesh(car, Vector3(0, 0.45, -0.25), Vector3(1.48, 0.66, 1.8), paint)
	_add_box_mesh(car, Vector3(0, 0.53, -0.28), Vector3(1.37, 0.43, 1.44), glass)
	_add_box_mesh(car, Vector3(0, -0.33, -1.8), Vector3(1.92, 0.16, 0.28), dark)
	_add_box_mesh(car, Vector3(0, -0.12, 1.89), Vector3(2.0, 0.18, 0.22), dark)
	for x in [-0.98, 0.98]:
		for z in [-1.2, 1.22]:
			var w := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.37
			c.bottom_radius = 0.37
			c.height = 0.24
			c.radial_segments = 12
			w.mesh = c
			w.position = Vector3(x, -0.15, z)
			w.rotation.z = PI / 2
			w.material_override = tire
			car.add_child(w)
	for x in [-0.58, 0.58]:
		_add_box_mesh(car, Vector3(x, 0.05, -1.89), Vector3(0.4, 0.2, 0.06), lamp)
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.7, 1.0, 3.2)
	shape.shape = b
	car.add_child(shape)

func _add_box_mesh(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = material
	parent.add_child(m)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 4.0, 8.2)
	camera.rotation_degrees = Vector3(-17, 0, 0)
	camera.fov = 72
	add_child(camera)
	camera.current = true

func _update_camera(delta: float) -> void:
	var target: Vector3 = car.global_position + car.global_transform.basis.z * 7.8 + Vector3(0, 3.7, 0)
	camera.global_position = camera.global_position.lerp(target, delta * 3.5)
	camera.look_at(car.global_position + Vector3(0, 0.7, 0), Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var top := Panel.new()
	top.position = Vector2(18, 14)
	top.size = Vector2(410, 62)
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.075, 0.09, 0.82), 14))
	layer.add_child(top)
	ui_lap = Label.new()
	ui_lap.position = Vector2(18, 7)
	ui_lap.size = Vector2(380, 24)
	ui_lap.text = "MALECÓN  •  SECTOR 01   |   00:00"
	ui_lap.add_theme_font_size_override("font_size", 17)
	ui_lap.add_theme_color_override("font_color", Color("#f9e5bd"))
	top.add_child(ui_lap)
	ui_speed = Label.new()
	ui_speed.position = Vector2(18, 32)
	ui_speed.text = "000  KM/H"
	ui_speed.add_theme_font_size_override("font_size", 18)
	ui_speed.add_theme_color_override("font_color", Color.WHITE)
	top.add_child(ui_speed)
	var info := Label.new()
	info.anchor_left = 0.5
	info.anchor_right = 0.5
	info.offset_left = -180
	info.offset_right = 180
	info.offset_top = 15
	info.text = "CIUDAD LIBRE   /   HABANA RUN"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 18)
	info.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(info)
	_make_button(layer, "◀", Vector2(26, -24), "left", Color("#247a9c"), true)
	_make_button(layer, "▶", Vector2(126, -24), "right", Color("#247a9c"), true)
	_make_button(layer, "ACELERAR", Vector2(-188, -24), "gas", Color("#e74d30"), false)
	_make_button(layer, "FRENO", Vector2(-90, -24), "brake", Color("#e3ad48"), false)
	var hint := Label.new()
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1
	hint.anchor_bottom = 1
	hint.offset_left = -125
	hint.offset_right = 125
	hint.offset_top = -31
	hint.offset_bottom = -8
	hint.text = "DESLIZA EN EL MALECÓN  •  MANTÉN PARA CONDUCIR"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hint)

func _make_button(parent: Node, text: String, offset: Vector2, action: String, color: Color, left_side: bool) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(84, 70)
	b.anchor_top = 1
	b.anchor_bottom = 1
	if left_side:
		b.anchor_left = 0
		b.anchor_right = 0
		b.offset_left = offset.x
		b.offset_right = offset.x + 84
	else:
		b.anchor_left = 1
		b.anchor_right = 1
		b.offset_left = offset.x
		b.offset_right = offset.x + 84
	b.offset_top = offset.y - 72
	b.offset_bottom = offset.y
	b.add_theme_font_size_override("font_size", 15 if text.length() > 2 else 30)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _panel_style(color, 22))
	b.add_theme_stylebox_override("hover", _panel_style(color.lightened(0.1), 22))
	b.add_theme_stylebox_override("pressed", _panel_style(color.darkened(0.22), 22))
	parent.add_child(b)
	b.button_down.connect(func(): touch[action] = true)
	b.button_up.connect(func(): touch[action] = false)

func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_color = Color(1, 1, 1, 0.22)
	return s
