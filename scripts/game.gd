
extends Node3D

const MODEL_PATH = "res://Uojy.glb"
const SAVE_PATH = "user://amir_fantasy_save.cfg"

var player: CharacterBody3D
var model: Node3D
var camera_pivot: Node3D
var camera: Camera3D

var hp := 100.0
var max_hp := 100.0
var mp := 100.0
var max_mp := 100.0
var level := 1
var exp_points := 0
var coins := 0

var walk_speed := 4.0
var run_speed := 7.0
var sprint_speed := 10.0
var move_speed := 4.0
var jump_velocity := 7.0
var gravity := 20.0

var joystick_vector := Vector2.ZERO
var joystick_active := false
var sprint_active := false
var dash_active := false
var camera_dragging := false
var camera_last_position := Vector2.ZERO

var selected_character := 0
var enemies: Array[CharacterBody3D] = []

var hp_label: Label
var mp_label: Label
var level_label: Label
var message_label: Label

var animation_player: AnimationPlayer
var current_animation := ""

var attack_cooldown := 0.0
var dash_cooldown := 0.0


func _ready() -> void:
	create_world()
	create_player()
	create_camera()
	create_enemies()
	create_ui()
	load_game()
	update_ui()


func create_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.7, 0.85)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var ground := StaticBody3D.new()

	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	ground_mesh.mesh = plane

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.3, 0.16)
	ground_mesh.material_override = material
	ground.add_child(ground_mesh)

	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(180, 1, 180)
	collision.shape = box
	collision.position.y = -0.5
	ground.add_child(collision)

	add_child(ground)

	for i in range(70):
		create_tree()


func create_tree() -> void:
	var tree := Node3D.new()

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.15
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 2.5
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.25
	tree.add_child(trunk)

	var leaves := MeshInstance3D.new()
	var leaves_mesh := SphereMesh.new()
	leaves_mesh.radius = 1.2
	leaves_mesh.height = 2.3
	leaves.mesh = leaves_mesh
	leaves.position.y = 3.0

	var leaves_material := StandardMaterial3D.new()
	leaves_material.albedo_color = Color(0.08, 0.36, 0.12)
	leaves.material_override = leaves_material
	tree.add_child(leaves)

	tree.position = Vector3(
		randf_range(-75, 75),
		0,
		randf_range(-75, 75)
	)

	if Vector2(tree.position.x, tree.position.z).length() < 12:
		tree.position.x += 25

	add_child(tree)


func create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)

	var scene := load(MODEL_PATH) as PackedScene

	if scene == null:
		push_error("Uojy.glb gagal dimuat!")
		return

	model = scene.instantiate() as Node3D
	model.name = "UojyModel"
	player.add_child(model)

	player.position = Vector3.ZERO
	add_child(player)

	var animators := model.find_children("*", "AnimationPlayer", true, false)

	if animators.size() > 0:
		animation_player = animators[0] as AnimationPlayer
		play_animation_by_name("idle")


func play_animation_by_name(wanted: String) -> void:
	if animation_player == null:
		return

	var animations := animation_player.get_animation_list()

	for animation_name in animations:
		if animation_name.to_lower().contains(wanted.to_lower()):
			if current_animation != animation_name:
				animation_player.play(animation_name)
				current_animation = animation_name
			return


func create_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.5, 0)
	player.add_child(camera_pivot)

	camera = Camera3D.new()
	camera.position = Vector3(0, 3.5, 7.5)
	camera.fov = 75
	camera_pivot.add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x > get_viewport_rect().size.x * 0.45:
				camera_dragging = true
				camera_last_position = event.position
		else:
			camera_dragging = false

	if event is InputEventScreenDrag:
		if camera_dragging:
			var delta_position := event.position - camera_last_position
			camera_pivot.rotation.y -= delta_position.x * 0.006
			camera_pivot.rotation.x -= delta_position.y * 0.004
			camera_pivot.rotation.x = clampf(
				camera_pivot.rotation.x,
				deg_to_rad(-35),
				deg_to_rad(45)
			)
			camera_last_position = event.position

	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			camera_pivot.rotation.y -= event.relative.x * 0.006
			camera_pivot.rotation.x -= event.relative.y * 0.004
			camera_pivot.rotation.x = clampf(
				camera_pivot.rotation.x,
				deg_to_rad(-35),
				deg_to_rad(45)
			)


func _physics_process(delta: float) -> void:
	if player == null:
		return

	attack_cooldown = maxf(0, attack_cooldown - delta)
	dash_cooldown = maxf(0, dash_cooldown - delta)

	var input_direction := Vector3(
		joystick_vector.x,
		0,
		joystick_vector.y
	)

	var direction := (
		camera_pivot.global_transform.basis * input_direction
	)
	direction.y = 0
	direction = direction.normalized()

	if sprint_active:
		move_speed = sprint_speed
	elif joystick_vector.length() > 0.1:
		move_speed = run_speed
	else:
		move_speed = walk_speed

	if direction.length() > 0.1:
		player.velocity.x = direction.x * move_speed
		player.velocity.z = direction.z * move_speed

		var target_rotation := atan2(direction.x, direction.z)
		player.rotation.y = lerp_angle(
			player.rotation.y,
			target_rotation,
			delta * 10
		)

		if sprint_active:
			play_animation_by_name("run")
		else:
			play_animation_by_name("walk")
	else:
		player.velocity.x = move_toward(
			player.velocity.x, 0, 25 * delta
		)
		player.velocity.z = move_toward(
			player.velocity.z, 0, 25 * delta
		)
		play_animation_by_name("idle")

	if not player.is_on_floor():
		player.velocity.y -= gravity * delta
		play_animation_by_name("jump")
	else:
		if player.velocity.y < 0:
			player.velocity.y = 0

	player.move_and_slide()

	update_enemies(delta)


func jump_player() -> void:
	if player.is_on_floor():
		player.velocity.y = jump_velocity


func dash_player() -> void:
	if dash_cooldown > 0:
		return

	var direction := -player.global_transform.basis.z
	player.velocity.x = direction.x * 15
	player.velocity.z = direction.z * 15
	dash_cooldown = 1.0

	play_animation_by_name("dash")


func attack_player() -> void:
	if attack_cooldown > 0:
		return

	attack_cooldown = 0.5
	play_animation_by_name("attack")

	for enemy in enemies:
		if is_instance_valid(enemy):
			if player.global_position.distance_to(enemy.global_position) < 3:
				damage_enemy(enemy, 20)


func cast_magic() -> void:
	if mp < 15:
		show_message("MP tidak cukup!")
		return

	mp -= 15

	var closest: CharacterBody3D
	var distance_min := 15.0

	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue

		var distance := player.global_position.distance_to(
			enemy.global_position
		)

		if distance < distance_min:
			distance_min = distance
			closest = enemy

	if closest != null:
		damage_enemy(closest, 45)
		create_magic_effect(closest.global_position)

	update_ui()


func create_magic_effect(position: Vector3) -> void:
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.8
	sphere.height = 1.6
	effect.mesh = sphere

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.7, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.1, 0.5, 1.0)
	effect.material_override = material

	effect.position = position
	add_child(effect)

	var tween := create_tween()
	tween.tween_property(
		effect,
		"scale",
		Vector3(2.5, 2.5, 2.5),
		0.3
	)
	tween.tween_callback(effect.queue_free)


func create_enemies() -> void:
	for i in range(12):
		var enemy := CharacterBody3D.new()

		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.6
		collision.shape = shape
		collision.position.y = 0.6
		enemy.add_child(collision)

		var mesh := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.6
		sphere.height = 1.2
		mesh.mesh = sphere
		mesh.position.y = 0.6

		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.4, 0.1, 0.7)
		mesh.material_override = material
		enemy.add_child(mesh)

		enemy.position = Vector3(
			randf_range(-30, 30),
			0,
			randf_range(-30, 30)
		)

		enemy.set_meta("hp", 60.0)
		add_child(enemy)
		enemies.append(enemy)


func update_enemies(delta: float) -> void:
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue

		var distance := enemy.global_position.distance_to(
			player.global_position
		)

		if distance < 15 and distance > 1.5:
			var direction := (
				player.global_position - enemy.global_position
			).normalized()

			enemy.velocity.x = direction.x * 2
			enemy.velocity.z = direction.z * 2
			enemy.velocity.y -= gravity * delta
			enemy.move_and_slide()


func damage_enemy(enemy: CharacterBody3D, damage: float) -> void:
	if not is_instance_valid(enemy):
		return

	var enemy_hp: float = enemy.get_meta("hp")
	enemy_hp -= damage
	enemy.set_meta("hp", enemy_hp)

	if enemy_hp <= 0:
		enemy.queue_free()
		enemies.erase(enemy)

		coins += 10
		exp_points += 25

		if exp_points >= level * 100:
			exp_points = 0
			level += 1
			max_hp += 10
			max_mp += 5
			hp = max_hp
			mp = max_mp
			show_message("LEVEL UP!")

		update_ui()
		save_game()


func create_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var stats := PanelContainer.new()
	stats.position = Vector2(15, 15)
	stats.custom_minimum_size = Vector2(180, 105)
	root.add_child(stats)

	var stats_box := VBoxContainer.new()
	stats.add_child(stats_box)

	hp_label = Label.new()
	stats_box.add_child(hp_label)

	mp_label = Label.new()
	stats_box.add_child(mp_label)

	level_label = Label.new()
	stats_box.add_child(level_label)

	var joystick := Control.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.position = Vector2(25, -190)
	joystick.size = Vector2(170, 170)
	root.add_child(joystick)

	var background := ColorRect.new()
	background.color = Color(0.1, 0.15, 0.2, 0.45)
	background.size = Vector2(150, 150)
	background.position = Vector2(10, 10)
	joystick.add_child(background)

	var stick := ColorRect.new()
	stick.color = Color(0.5, 0.8, 1.0, 0.8)
	stick.size = Vector2(55, 55)
	stick.position = Vector2(57, 57)
	joystick.add_child(stick)

	joystick.gui_input.connect(
		func(event):
			if event is InputEventScreenTouch:
				joystick_active = event.pressed
				if not joystick_active:
					joystick_vector = Vector2.ZERO

			if event is InputEventScreenDrag or (
				event is InputEventScreenTouch and event.pressed
			):
				var local_position := joystick.get_local_mouse_position()
				var center := Vector2(85, 85)
				var offset := local_position - center
				joystick_vector = offset.limit_length(65) / 65.0
				stick.position = Vector2(57, 57) + joystick_vector * 45
	)

	add_game_button(root, "JUMP", Vector2(-95, -100), jump_player)
	add_game_button(root, "DASH", Vector2(-180, -165), dash_player)
	add_game_button(root, "ATTACK", Vector2(-180, -245), attack_player)
	add_game_button(root, "MAGIC", Vector2(-90, -245), cast_magic)

	var sprint_button := Button.new()
	sprint_button.text = "SPRINT"
	sprint_button.size = Vector2(90, 50)
	sprint_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sprint_button.position = Vector2(205, -100)
	root.add_child(sprint_button)

	sprint_button.button_down.connect(
		func(): sprint_active = true
	)
	sprint_button.button_up.connect(
		func(): sprint_active = false
	)

	var change_button := Button.new()
	change_button.text = "KARAKTER"
	change_button.size = Vector2(110, 45)
	change_button.position = Vector2(15, 130)
	root.add_child(change_button)
	change_button.pressed.connect(change_character)

	message_label = Label.new()
	message_label.position = Vector2(230, 30)
	root.add_child(message_label)


func add_game_button(
	root: Control,
	text_value: String,
	offset: Vector2,
	action: Callable
) -> void:
	var button := Button.new()
	button.text = text_value
	button.size = Vector2(85, 65)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = offset
	root.add_child(button)
	button.pressed.connect(action)


func change_character() -> void:
	selected_character = (selected_character + 1) % 30
	show_message("Slot karakter: " + str(selected_character + 1))


func update_ui() -> void:
	if hp_label:
		hp_label.text = "HP: " + str(roundi(hp)) + "/" + str(roundi(max_hp))

	if mp_label:
		mp_label.text = "MP: " + str(roundi(mp)) + "/" + str(roundi(max_mp))

	if level_label:
		level_label.text = "LEVEL: " + str(level) + " | KOIN: " + str(coins)


func show_message(text_value: String) -> void:
	if message_label:
		message_label.text = text_value


func save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "hp", hp)
	config.set_value("player", "mp", mp)
	config.set_value("player", "level", level)
	config.set_value("player", "exp", exp_points)
	config.set_value("player", "coins", coins)
	config.set_value("player", "character", selected_character)
	config.save(SAVE_PATH)


func load_game() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	hp = config.get_value("player", "hp", max_hp)
	mp = config.get_value("player", "mp", max_mp)
	level = config.get_value("player", "level", 1)
	exp_points = config.get_value("player", "exp", 0)
	coins = config.get_value("player", "coins", 0)
	selected_character = config.get_value("player", "character", 0)
