
extends Node3D

const TREE_COUNT := 115

var car: CharacterBody3D
var camera: Camera3D
var speed_label: Label
var touch_state := {
	"left": false,
	"right": false,
	"gas": false,
	"brake": false
}

func _ready() -> void:
	randomize()
	_build_environment()
	_build_road()
	_build_forest()
	_build_car()
	_build_ui()
	_build_rain()

func _process(delta: float) -> void:
	if not is_instance_valid(car):
		return

	speed_label.text = "SPEED  %03d km/h" % int(car.velocity.length() * 3.6)

	var target := car.global_position + Vector3(0, 5.2, 9.5).rotated(Vector3.UP, car.rotation.y)
	camera.global_position = camera.global_position.lerp(target, min(delta * 4.0, 1.0))
	camera.look_at(car.global_position + Vector3(0, 1, 0))

func _physics_process(delta: float) -> void:
	if not is_instance_valid(car):
		return

	var steer := 0.0
	if Input.is_action_pressed("ui_left") or touch_state.left:
		steer += 1.0
	if Input.is_action_pressed("ui_right") or touch_state.right:
		steer -= 1.0

	var throttle := 0.0
	if Input.is_action_pressed("ui_up") or touch_state.gas:
		throttle += 1.0
	if Input.is_action_pressed("ui_down") or touch_state.brake:
		throttle -= 1.0

	var forward := -car.global_basis.z
	var forward_speed := car.velocity.dot(forward)

	if throttle != 0.0:
		car.velocity += forward * throttle * 17.0 * delta
	else:
		car.velocity = car.velocity.move_toward(Vector3.ZERO, 3.2 * delta)

	if car.velocity.length() > 23.0:
		car.velocity = car.velocity.normalized() * 23.0

	var grip: float = clampf(absf(forward_speed) / 5.0, 0.15, 1.0)
	car.rotation.y += steer * 1.65 * grip * delta

	car.velocity.y -= 24.0 * delta
	car.move_and_slide()

	if car.is_on_floor() and car.velocity.y < 0:
		car.velocity.y = 0

func _mat(color: Color, rough := 0.9, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size

	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = pos
	inst.material_override = material
	parent.add_child(inst)
	return inst

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()

	env.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.22, 0.25)
	sky_mat.sky_horizon_color = Color(0.43, 0.49, 0.43)
	sky.sky_material = sky_mat

	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.66, 0.61)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.48, 0.56, 0.52)
	env.fog_density = 0.006

	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _build_road() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(230, 230)

	var floor := MeshInstance3D.new()
	floor.mesh = floor_mesh
	floor.position.y = -0.25
	floor.material_override = _mat(Color(0.16, 0.22, 0.13))
	ground.add_child(floor)

	var collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(230, 0.5, 230)
	collision.shape = ground_shape
	collision.position.y = -0.5
	ground.add_child(collision)

	var road_mat := _mat(Color(0.20, 0.16, 0.11), 0.98)
	var wet_mat := _mat(Color(0.10, 0.12, 0.11), 0.22)

	var points := [
		Vector3(0, 0.015, 55),
		Vector3(1, 0.015, 35),
		Vector3(-4, 0.015, 15),
		Vector3(2, 0.015, -5),
		Vector3(10, 0.015, -25),
		Vector3(5, 0.015, -48),
		Vector3(-8, 0.015, -72)
	]

	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]

		var segment := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(12.5, a.distance_to(b) + 2.0)

		segment.mesh = plane
		segment.position = (a + b) * 0.5
		segment.rotation.y = atan2((b - a).x, (b - a).z)
		segment.material_override = road_mat
		add_child(segment)

	for i in range(12):
		var puddle := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = randf_range(0.45, 1.4)
		mesh.bottom_radius = mesh.top_radius
		mesh.height = 0.025

		puddle.mesh = mesh
		puddle.position = Vector3(randf_range(-4, 5), 0.04, randf_range(-60, 48))
		puddle.material_override = wet_mat
		add_child(puddle)

func _build_forest() -> void:
	var trunk_mat := _mat(Color(0.20, 0.13, 0.08))

	var leaf_mats := [
		_mat(Color(0.07, 0.20, 0.10)),
		_mat(Color(0.10, 0.27, 0.12)),
		_mat(Color(0.13, 0.30, 0.16))
	]

	for i in range(TREE_COUNT):
		var x := randf_range(-95, 95)
		var z := randf_range(-95, 95)

		if abs(x) < 10.0 and z < 58 and z > -75:
			continue

		var tree := Node3D.new()
		tree.position = Vector3(x, 0, z)
		add_child(tree)

		var h := randf_range(4.5, 9.0)

		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.32
		trunk_mesh.height = h * 0.55

		trunk.mesh = trunk_mesh
		trunk.position.y = h * 0.275
		trunk.material_override = trunk_mat
		tree.add_child(trunk)

		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = randf_range(1.8, 3.0)
		crown_mesh.height = crown_mesh.radius * 1.8

		crown.mesh = crown_mesh
		crown.position.y = h * 0.68
		crown.material_override = leaf_mats[randi() % leaf_mats.size()]
		tree.add_child(crown)

func _build_car() -> void:
	car = CharacterBody3D.new()
	car.name = "OrangeOffroadSUV"
	car.position = Vector3(0, 1.0, 43)
	add_child(car)

	var orange := _mat(Color(0.95, 0.25, 0.035), 0.42, 0.18)
	var dark := _mat(Color(0.045, 0.055, 0.05), 0.8)
	var glass := _mat(Color(0.08, 0.15, 0.17), 0.25, 0.15)
	var metal := _mat(Color(0.52, 0.55, 0.52), 0.35, 0.65)

	_box(car, Vector3(2.25, 0.85, 4.1), Vector3(0, 1.0, 0), orange)
	_box(car, Vector3(1.85, 0.85, 2.0), Vector3(0, 1.78, -0.25), orange)
	_box(car, Vector3(1.68, 0.62, 1.55), Vector3(0, 1.82, -0.28), glass)
	_box(car, Vector3(2.3, 0.22, 4.25), Vector3(0, 0.55, 0), dark)

	for side in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.48
			wm.bottom_radius = 0.48
			wm.height = 0.32

			wheel.mesh = wm
			wheel.rotation.z = PI / 2
			wheel.position = Vector3(side * 1.18, 0.55, z)
			wheel.material_override = dark
			car.add_child(wheel)

			var hub := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.19
			hm.bottom_radius = 0.19
			hm.height = 0.34

			hub.mesh = hm
			hub.rotation.z = PI / 2
			hub.position = Vector3(side * 1.2, 0.55, z)
			hub.material_override = metal
			car.add_child(hub)

	for side in [-0.72, 0.72]:
		_box(car, Vector3(0.38, 0.22, 0.08), Vector3(side, 1.18, -2.1), _mat(Color(1.0, 0.9, 0.58), 0.2))

		var light := OmniLight3D.new()
		light.position = Vector3(side, 1.1, -2.4)
		light.light_color = Color(1.0, 0.83, 0.58)
		light.light_energy = 1.2
		light.omni_range = 13
		car.add_child(light)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.3, 1.5, 4.2)
	collision.shape = shape
	collision.position.y = 1.0
	car.add_child(collision)

	camera = Camera3D.new()
	camera.current = true
	camera.position = Vector3(0, 5.2, 9.5)
	add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.025, 0.02, 0.72)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(250, 58)
	layer.add_child(panel)

	speed_label = Label.new()
	speed_label.position = Vector2(16, 13)
	speed_label.add_theme_font_size_override("font_size", 24)
	speed_label.add_theme_color_override("font_color", Color(0.95, 0.97, 0.87))
	speed_label.text = "SPEED  000 km/h"
	panel.add_child(speed_label)

	_add_control(layer, "◀", Vector2(65, -105), "left", Vector2(76, 76))
	_add_control(layer, "▶", Vector2(155, -105), "right", Vector2(76, 76))
	_add_control(layer, "BRAKE", Vector2(-170, -105), "brake", Vector2(96, 76))
	_add_control(layer, "GAS", Vector2(-65, -105), "gas", Vector2(96, 76))

func _add_control(layer: CanvasLayer, caption: String, offset: Vector2, action: String, size: Vector2) -> void:
	var button := TouchScreenButton.new()

	var shape := RectangleShape2D.new()
	shape.size = size
	button.shape = shape

	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.9, 0.95, 0.85, 0.35))
	button.texture_normal = ImageTexture.create_from_image(img)

	var viewport_size := get_viewport().get_visible_rect().size
	button.position = Vector2(110, viewport_size.y - 110) + offset

	button.pressed.connect(func(): touch_state[action] = true)
	button.released.connect(func(): touch_state[action] = false)

	layer.add_child(button)

	var label := Label.new()
	label.text = caption
	label.position = button.position - size * 0.5 + Vector2(8, 22)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(label)

func _build_rain() -> void:
	var rain := GPUParticles3D.new()
	rain.amount = 900
	rain.lifetime = 1.6
	rain.position = Vector3(0, 10, 0)

	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.05, -1, 0.02)
	process.initial_velocity_min = 13
	process.initial_velocity_max = 19
	process.gravity = Vector3(0, -5, 0)
	process.scale_min = 0.025
	process.scale_max = 0.045
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(28, 8, 35)

	rain.process_material = process

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.38, 0.025)
	rain.draw_pass_1 = mesh
	rain.emitting = true

	add_child(rain)
