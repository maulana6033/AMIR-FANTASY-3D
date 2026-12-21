
extends Node3D

const SAVE_PATH = "user://amir_fantasy_save.cfg"

var player: CharacterBody3D
var camera: Camera3D
var enemy: Node3D

var hp := 100.0
var mp := 100.0
var xp := 0
var level := 1
var coins := 0

var camera_yaw := 0.0
var camera_pitch := -0.25
var camera_distance := 8.0

var move_forward := false
var move_back := false
var move_left := false
var move_right := false

var attack_ready := true
var selected_spell := 0
var selected_character := 0

var spells := [
	"API", "PETIR", "ES", "ANGIN",
	"PENYEMBUHAN", "KEGELAPAN", "TANAH", "IBLIS"
]

var characters := [
	"Arion", "Luna", "Kael", "Astra", "Riven",
	"Lyra", "Draven", "Mira", "Orion", "Seraph",
	"Nyx", "Aether", "Kira", "Zephyr", "Ragnar",
	"Elara", "Dante", "Freya", "Atlas", "Iris",
	"Lucian", "Eira", "Vex", "Sylas", "Nova",
	"Rhea", "Kane", "Selene", "Azrael", "Amir"
]

var character_colors := [
	Color(0.2, 0.65, 1.0),
	Color(0.8, 0.4, 1.0),
	Color(1.0, 0.45, 0.25),
	Color(0.3, 1.0, 0.65),
	Color(1.0, 0.8, 0.25)
]

var hp_bar: ProgressBar
var mp_bar: ProgressBar
var xp_bar: ProgressBar
var info_label: Label
var spell_label: Label


func _ready() -> void:
	load_game()
	create_environment()
	create_player()
	create_camera()
	create_enemy()
	create_ui()


func _process(delta: float) -> void:
	update_camera(delta)
	update_ui()
	update_enemy(delta)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	var input_dir := Vector2.ZERO

	if move_forward or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if move_back or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	if move_left or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if move_right or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0

	input_dir = input_dir.normalized()

	var cam_forward := -camera.global_transform.basis.z
	var cam_right := camera.global_transform.basis.x
	cam_forward.y = 0
	cam_right.y = 0
	cam_forward = cam_forward.normalized()
	cam_right = cam_right.normalized()

	var direction := cam_right * input_dir.x + cam_forward * -input_dir.y

	if direction.length() > 0.1:
		player.velocity.x = direction.x * 6.0
		player.velocity.z = direction.z * 6.0
		player.rotation.y = atan2(direction.x, direction.z)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 25.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 25.0 * delta)

	player.velocity.y -= 20.0 * delta
	player.move_and_slide()

	if player.global_position.y < -10:
		player.global_position = Vector3(0, 3, 0)
		player.velocity = Vector3.ZERO


func create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.65, 0.8)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)

	var ground := StaticBody3D.new()
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	ground_mesh.mesh = plane

	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.12, 0.32, 0.16)
	ground_mat.roughness = 1.0
	ground_mesh.material_override = ground_mat
	ground.add_child(ground_mesh)

	var ground_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(180, 1, 180)
	ground_shape.shape = box
	ground_shape.position.y = -0.5
	ground.add_child(ground_shape)
	add_child(ground)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	for i in range(85):
		var tree := Node3D.new()
		var x := rng.randf_range(-75, 75)
		var z := rng.randf_range(-75, 75)

		if Vector2(x, z).length() < 10:
			continue

		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.22
		trunk_mesh.bottom_radius = 0.38
		trunk_mesh.height = rng.randf_range(2.5, 4.0)
		trunk.mesh = trunk_mesh
		trunk.position.y = trunk_mesh.height / 2.0

		var trunk_mat := StandardMaterial3D.new()
		trunk_mat.albedo_color = Color(0.22, 0.12, 0.07)
		trunk.material_override = trunk_mat
		tree.add_child(trunk)

		var leaves := MeshInstance3D.new()
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = rng.randf_range(1.2, 2.0)
		leaf_mesh.height = leaf_mesh.radius * 1.7
		leaves.mesh = leaf_mesh
		leaves.position.y = trunk_mesh.height + 1.0

		var leaf_mat := StandardMaterial3D.new()
		leaf_mat.albedo_color = Color(
			rng.randf_range(0.05, 0.15),
			rng.randf_range(0.35, 0.65),
			rng.randf_range(0.08, 0.2)
		)
		leaves.material_override = leaf_mat
		tree.add_child(leaves)

		tree.position = Vector3(x, 0, z)
		add_child(tree)

	for i in range(35):
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = rng.randf_range(0.4, 1.2)
		rock_mesh.height = rock_mesh.radius
		rock.mesh = rock_mesh
		rock.position = Vector3(
			rng.randf_range(-80, 80),
			0.1,
			rng.randf_range(-80, 80)
		)
		rock.scale.y = 0.55

		var rock_mat := StandardMaterial3D.new()
		rock_mat.albedo_color = Color(0.25, 0.28, 0.3)
		rock.material_override = rock_mat
		add_child(rock)


func create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"

	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	body_shape.shape = capsule
	body_shape.position.y = 0.9
	player.add_child(body_shape)

	var body_mesh := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	body_mesh.mesh = mesh
	body_mesh.position.y = 0.9
	player.add_child(body_mesh)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.35
	head_mesh.height = 0.7
	head.mesh = head_mesh
	head.position.y = 1.95
	player.add_child(head)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = character_colors[0]
	mat.metallic = 0.15
	mat.roughness = 0.35
	body_mesh.material_override = mat
	head.material_override = mat

	player.position = Vector3(0, 1, 0)
	add_child(player)


func create_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70
	add_child(camera)


func update_camera(delta: float) -> void:
	if not is_instance_valid(player):
		return

	var target := player.global_position + Vector3(0, 1.2, 0)
	var offset := Vector3(
		sin(camera_yaw) * camera_distance,
		-camera_pitch * 8.0 + 1.0,
		cos(camera_yaw) * camera_distance
	)

	camera.global_position = camera.global_position.lerp(
		target + offset,
		delta * 7.0
	)
	camera.look_at(target, Vector3.UP)


func create_enemy() -> void:
	enemy = Node3D.new()
	enemy.position = Vector3(5, 0, -5)

	var slime := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.8
	mesh.height = 1.2
	slime.mesh = mesh
	slime.position.y = 0.65

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.15, 0.85)
	mat.metallic = 0.2
	mat.roughness = 0.25
	slime.material_override = mat

	enemy.add_child(slime)
	add_child(enemy)


func update_enemy(delta: float) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(player):
		return

	var distance := enemy.global_position.distance_to(player.global_position)

	if distance > 2.2:
		var direction := player.global_position - enemy.global_position
		direction.y = 0
		if direction.length() > 0.1:
			enemy.global_position += direction.normalized() * delta * 1.5
			enemy.look_at(player.global_position, Vector3.UP)
	else:
		hp = max(0.0, hp - delta * 3.0)

	if hp <= 0:
		hp = 100
		player.global_position = Vector3.ZERO


func create_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(15, 15)
	panel.custom_minimum_size = Vector2(230, 0)
	layer.add_child(panel)

	var stats := VBoxContainer.new()
	panel.add_child(stats)

	info_label = Label.new()
	info_label.text = "AMIR FANTASY 3D"
	stats.add_child(info_label)

	hp_bar = ProgressBar.new()
	hp_bar.max_value = 100
	hp_bar.show_percentage = false
	stats.add_child(hp_bar)

	mp_bar = ProgressBar.new()
	mp_bar.max_value = 100
	mp_bar.show_percentage = false
	stats.add_child(mp_bar)

	xp_bar = ProgressBar.new()
	xp_bar.max_value = 100
	xp_bar.show_percentage = false
	stats.add_child(xp_bar)

	spell_label = Label.new()
	stats.add_child(spell_label)

	var movement := HBoxContainer.new()
	movement.position = Vector2(20, -115)
	movement.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	layer.add_child(movement)

	add_move_button(movement, "◀", "left")
	add_move_button(movement, "▲", "forward")
	add_move_button(movement, "▼", "back")
	add_move_button(movement, "▶", "right")

	var actions := VBoxContainer.new()
	actions.position = Vector2(-145, -190)
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	layer.add_child(actions)

	add_action_button(actions, "SERANG", attack)
	add_action_button(actions, "SIHIR", cast_spell)
	add_action_button(actions, "GANTI SIHIR", change_spell)
	add_action_button(actions, "KARAKTER", change_character)
	add_action_button(actions, "SIMPAN", save_game)


func add_move_button(parent: Control, caption: String, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(55, 55)
	parent.add_child(button)
	button.button_down.connect(set_move.bind(direction, true))
	button.button_up.connect(set_move.bind(direction, false))


func set_move(direction: String, pressed: bool) -> void:
	match direction:
		"forward": move_forward = pressed
		"back": move_back = pressed
		"left": move_left = pressed
		"right": move_right = pressed


func add_action_button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(125, 42)
	parent.add_child(button)
	button.pressed.connect(action)


func attack() -> void:
	if not attack_ready or not is_instance_valid(enemy):
		return

	attack_ready = false

	if player.global_position.distance_to(enemy.global_position) < 4.0:
		enemy.queue_free()
		xp += 25
		coins += 10

		if xp >= 100:
			xp -= 100
			level += 1
			hp = 100
			mp = 100

		create_enemy()

	await get_tree().create_timer(0.5).timeout
	attack_ready = true


func cast_spell() -> void:
	if mp < 15:
		return

	mp -= 15

	if spells[selected_spell] == "PENYEMBUHAN":
		hp = min(100.0, hp + 35.0)
	elif is_instance_valid(enemy):
		if player.global_position.distance_to(enemy.global_position) < 10.0:
			enemy.queue_free()
			xp += 35
			coins += 15
			create_enemy()

	if xp >= 100:
		xp -= 100
		level += 1


func change_spell() -> void:
	selected_spell = (selected_spell + 1) % spells.size()


func change_character() -> void:
	selected_character = (selected_character + 1) % characters.size()

	var body := player.get_child(1) as MeshInstance3D
	var head := player.get_child(2) as MeshInstance3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = character_colors[selected_character % character_colors.size()]
	mat.metallic = 0.2
	mat.roughness = 0.3
	body.material_override = mat
	head.material_override = mat


func update_ui() -> void:
	if not is_instance_valid(hp_bar):
		return

	hp_bar.value = hp
	mp_bar.value = mp
	xp_bar.value = xp

	info_label.text = "AMIR FANTASY 3D\nLevel %d  |  Koin %d" % [level, coins]
	spell_label.text = "Sihir: " + spells[selected_spell]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		camera_yaw -= event.relative.x * 0.006
		camera_pitch = clamp(
			camera_pitch + event.relative.y * 0.003,
			-0.65,
			0.45
		)

	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_yaw -= event.relative.x * 0.006
		camera_pitch = clamp(
			camera_pitch + event.relative.y * 0.003,
			-0.65,
			0.45
		)


func save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "level", level)
	config.set_value("player", "xp", xp)
	config.set_value("player", "coins", coins)
	config.set_value("player", "hp", hp)
	config.set_value("player", "mp", mp)
	config.set_value("player", "spell", selected_spell)
	config.set_value("player", "character", selected_character)
	config.save(SAVE_PATH)


func load_game() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	level = int(config.get_value("player", "level", 1))
	xp = int(config.get_value("player", "xp", 0))
	coins = int(config.get_value("player", "coins", 0))
	hp = float(config.get_value("player", "hp", 100.0))
	mp = float(config.get_value("player", "mp", 100.0))
	selected_spell = int(config.get_value("player", "spell", 0))
	selected_character = int(config.get_value("player", "character", 0))


func _exit_tree() -> void:
	save_game()
