extends Node3D

var player: CharacterBody3D
var enemy: CharacterBody3D
var camera: Camera3D
var hp := 100
var xp := 0
var level := 1
var coins := 0
var enemy_hp := 60
var attack_cooldown := 0.0
var enemy_attack_cooldown := 0.0
var move_flags := {"forward": false, "back": false, "left": false, "right": false}
var hud: Label
var message: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var mana := 100
var mana_regen_accum := 0.0
var spell_cooldown := 0.0
var selected_spell := 0
var selected_character := 0
var spell_label: Label
var character_label: Label
var player_material: StandardMaterial3D
var spell_effects: Array[Node3D] = []
var spell_names := ["API", "PETIR", "ES", "ANGIN", "PENYEMBUHAN", "KEGELAPAN", "TANAH", "IBLIS"]
var spell_colors := [Color(1.0,0.25,0.06), Color(1.0,0.9,0.18), Color(0.25,0.8,1.0), Color(0.75,1.0,0.9), Color(0.25,1.0,0.45), Color(0.42,0.12,0.72), Color(0.55,0.34,0.16), Color(0.65,0.05,0.18)]
var character_names := [
    "Arthas","Leon","Kael","Draven","Alden","Ragnar","Theron","Cedric","Lucian","Darius",
    "Elaria","Lyra","Selene","Mira","Aurelia","Nyx","Seraphina","Freya","Iris","Vesper",
    "Orion","Ezra","Sylas","Riven","Fenris","Astra","Kieran","Rowan","Zephyr","Eldric"
]

func _ready():
    _make_world()
    _make_player()
    _make_enemy()
    _make_camera()
    _make_ui()
    _update_hud()

func _make_world():
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.sky.sky_material = ProceduralSkyMaterial.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.62, 0.72, 0.82)
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.25
    add_child(sun)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(90, 90)
    ground.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.16, 0.34, 0.19)
    mat.roughness = 1.0
    ground.material_override = mat
    ground.position.y = -0.12
    add_child(ground)
    var body := StaticBody3D.new()
    var cs := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(90, 0.2, 90)
    cs.shape = box
    body.add_child(cs)
    body.position.y = -0.12
    add_child(body)
    # Decorative trees and rocks, generated from simple meshes.
    for i in range(34):
        var x = randf_range(-24, 24)
        var z = randf_range(-24, 24)
        if Vector2(x,z).length() < 6: continue
        _make_tree(Vector3(x,0,z))
    _make_ruin(Vector3(0,0,-13))

func _make_tree(pos: Vector3):
    var trunk := MeshInstance3D.new()
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.22
    cyl.bottom_radius = 0.35
    cyl.height = 2.2
    trunk.mesh = cyl
    var brown := StandardMaterial3D.new()
    brown.albedo_color = Color(0.25,0.13,0.07)
    trunk.material_override = brown
    trunk.position = pos + Vector3(0,1.1,0)
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var cone := SphereMesh.new()
    cone.radius = 1.35
    cone.height = 2.3
    crown.mesh = cone
    var green := StandardMaterial3D.new()
    green.albedo_color = Color(0.08,0.27,0.13)
    crown.material_override = green
    crown.position = pos + Vector3(0,2.7,0)
    add_child(crown)

func _make_ruin(pos: Vector3):
    for i in range(4):
        var pillar := MeshInstance3D.new()
        var m := BoxMesh.new()
        m.size = Vector3(1.0,4.2,1.0)
        pillar.mesh = m
        var stone := StandardMaterial3D.new()
        stone.albedo_color = Color(0.38,0.42,0.4)
        pillar.material_override = stone
        pillar.position = pos + Vector3((i%2)*5-2.5,2.1, int(i/2)*4)
        add_child(pillar)

func _make_player():
    player = CharacterBody3D.new()
    player.name = "Hero"
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.48
    capsule.height = 1.9
    shape.shape = capsule
    shape.position.y = 0.95
    player.add_child(shape)
    var mesh := MeshInstance3D.new()
    var capmesh := CapsuleMesh.new()
    capmesh.radius = 0.48
    capmesh.height = 1.9
    mesh.mesh = capmesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12,0.48,0.85)
    mat.metallic = 0.18
    player_material = mat
    mesh.material_override = mat
    mesh.position.y = 0.95
    player.add_child(mesh)
    var head := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.32
    sphere.height = 0.64
    head.mesh = sphere
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.92,0.69,0.48)
    head.material_override = skin
    head.position = Vector3(0,2.0,0)
    player.add_child(head)
    player.position = Vector3(0,0,5)
    add_child(player)

func _make_enemy():
    enemy = CharacterBody3D.new()
    enemy.name = "Forest Slime"
    var shape := CollisionShape3D.new()
    var s := SphereShape3D.new()
    s.radius = 0.72
    shape.shape = s
    shape.position.y = 0.72
    enemy.add_child(shape)
    var mesh := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = 0.72
    sm.height = 1.35
    mesh.mesh = sm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.55,0.12,0.68)
    mat.roughness = 0.45
    mesh.material_override = mat
    mesh.position.y = 0.72
    enemy.add_child(mesh)
    enemy.position = Vector3(0,0,-5)
    add_child(enemy)

func _make_camera():
    camera = Camera3D.new()
    camera.position = Vector3(0,7,11)
    camera.rotation_degrees = Vector3(-28,0,0)
    camera.current = true
    add_child(camera)

func _make_ui():
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18,16)
    panel.custom_minimum_size = Vector2(290,116)
    layer.add_child(panel)
    var vb := VBoxContainer.new()
    panel.add_child(vb)
    var title := Label.new()
    title.text = "AMIR FANTASY  |  PETUALANG"
    vb.add_child(title)
    hp_bar = ProgressBar.new()
    hp_bar.max_value = 100
    hp_bar.show_percentage = false
    vb.add_child(hp_bar)
    xp_bar = ProgressBar.new()
    xp_bar.max_value = 100
    xp_bar.show_percentage = false
    vb.add_child(xp_bar)
    hud = Label.new()
    vb.add_child(hud)
    message = Label.new()
    message.position = Vector2(18,145)
    message.add_theme_color_override("font_color", Color(1,0.88,0.45))
    layer.add_child(message)
    _add_control(layer, "▲", Vector2(112, -174), "forward")
    _add_control(layer, "▼", Vector2(112, -70), "back")
    _add_control(layer, "◀", Vector2(8, -122), "left")
    _add_control(layer, "▶", Vector2(216, -122), "right")
    var attack := Button.new()
    attack.text = "SERANG"
    attack.position = Vector2(-164,-132)
    attack.size = Vector2(140,88)
    attack.anchor_left = 1
    attack.anchor_right = 1
    attack.anchor_top = 1
    attack.anchor_bottom = 1
    attack.add_theme_font_size_override("font_size",22)
    attack.pressed.connect(_attack)
    layer.add_child(attack)
    spell_label = Label.new()
    spell_label.text = "Elemen: API"
    spell_label.position = Vector2(-250, -245)
    spell_label.anchor_left = 1
    spell_label.anchor_right = 1
    spell_label.anchor_top = 1
    spell_label.anchor_bottom = 1
    layer.add_child(spell_label)
    character_label = Label.new()
    character_label.text = "Hero: Arthas"
    character_label.position = Vector2(-250, -220)
    character_label.anchor_left = 1
    character_label.anchor_right = 1
    character_label.anchor_top = 1
    character_label.anchor_bottom = 1
    layer.add_child(character_label)
    var spell_button := Button.new()
    spell_button.text = "SIHIR"
    spell_button.position = Vector2(-164, -232)
    spell_button.size = Vector2(140, 76)
    spell_button.anchor_left = 1
    spell_button.anchor_right = 1
    spell_button.anchor_top = 1
    spell_button.anchor_bottom = 1
    spell_button.pressed.connect(_cast_spell)
    layer.add_child(spell_button)
    var element_button := Button.new()
    element_button.text = "ELEMEN"
    element_button.position = Vector2(-314, -132)
    element_button.size = Vector2(130, 64)
    element_button.anchor_left = 1
    element_button.anchor_right = 1
    element_button.anchor_top = 1
    element_button.anchor_bottom = 1
    element_button.pressed.connect(_cycle_spell)
    layer.add_child(element_button)
    var character_button := Button.new()
    character_button.text = "KARAKTER"
    character_button.position = Vector2(-314, -62)
    character_button.size = Vector2(130, 56)
    character_button.anchor_left = 1
    character_button.anchor_right = 1
    character_button.anchor_top = 1
    character_button.anchor_bottom = 1
    character_button.pressed.connect(_cycle_character)
    layer.add_child(character_button)
    var hint := Label.new()
    hint.text = "Gerak: tombol layar / WASD    Serang: SERANG / Space"
    hint.position = Vector2(18, -30)
    hint.anchor_top = 1
    hint.anchor_bottom = 1
    layer.add_child(hint)

func _add_control(layer: CanvasLayer, caption: String, offset: Vector2, key: String):
    var b := Button.new()
    b.text = caption
    b.size = Vector2(88,78)
    b.position = offset
    b.anchor_left = 0
    b.anchor_right = 0
    b.anchor_top = 1
    b.anchor_bottom = 1
    b.add_theme_font_size_override("font_size",26)
    b.button_down.connect(func(): move_flags[key] = true)
    b.button_up.connect(func(): move_flags[key] = false)
    layer.add_child(b)

func _physics_process(delta):
    if not is_instance_valid(player): return
    attack_cooldown = maxf(0, attack_cooldown-delta)
    enemy_attack_cooldown = maxf(0, enemy_attack_cooldown-delta)
    spell_cooldown = maxf(0, spell_cooldown-delta)
    mana_regen_accum += 5.0 * delta
    if mana_regen_accum >= 1.0:
        var regen_points := int(mana_regen_accum)
        mana = mini(100, mana + regen_points)
        mana_regen_accum -= regen_points
    var dir := Vector3.ZERO
    if Input.is_action_pressed("ui_up") or move_flags.forward: dir.z -= 1
    if Input.is_action_pressed("ui_down") or move_flags.back: dir.z += 1
    if Input.is_action_pressed("ui_left") or move_flags.left: dir.x -= 1
    if Input.is_action_pressed("ui_right") or move_flags.right: dir.x += 1
    if dir.length() > 0:
        dir = dir.normalized()
        player.velocity.x = dir.x * 5.2
        player.velocity.z = dir.z * 5.2
        player.rotation.y = atan2(-dir.x, -dir.z)
    else:
        player.velocity.x = move_toward(player.velocity.x,0,22*delta)
        player.velocity.z = move_toward(player.velocity.z,0,22*delta)
    player.velocity.y -= 22*delta
    player.move_and_slide()
    camera.position = camera.position.lerp(player.global_position + Vector3(0,7,10), delta*4)
    camera.look_at(player.global_position + Vector3(0,1,0))
    if is_instance_valid(enemy):
        var distance = player.global_position.distance_to(enemy.global_position)
        if distance > 1.65 and distance < 13:
            var toward = (player.global_position-enemy.global_position).normalized()
            enemy.velocity.x = toward.x*2.0
            enemy.velocity.z = toward.z*2.0
            enemy.rotation.y = atan2(-toward.x,-toward.z)
        else:
            enemy.velocity.x = move_toward(enemy.velocity.x,0,8*delta)
            enemy.velocity.z = move_toward(enemy.velocity.z,0,8*delta)
        enemy.velocity.y -= 22*delta
        enemy.move_and_slide()
        if distance < 1.7 and enemy_attack_cooldown <= 0:
            hp = max(0,hp-8)
            enemy_attack_cooldown = 1.4
            message.text = "Slime menyerang! -8 HP"
            if hp == 0:
                hp = 100
                player.global_position = Vector3(0,0,5)
                message.text = "Kamu pingsan dan kembali ke titik awal."
    _update_hud()

func _unhandled_input(event):
    if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
        _attack()

func _attack():
    if attack_cooldown > 0: return
    attack_cooldown = 0.65
    if is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 3.0:
        enemy_hp -= 25
        message.text = "Serangan berhasil! Slime menerima 25 damage."
        if enemy_hp <= 0:
            enemy.queue_free()
            enemy = null
            xp += 35
            coins += 12
            message.text = "Slime dikalahkan! +35 EXP  +12 koin"
            if xp >= 100:
                xp -= 100
                level += 1
                message.text += "  LEVEL UP!"
            _update_hud()
    else:
        message.text = "Tidak ada monster dalam jangkauan."

func _cycle_spell():
    selected_spell = (selected_spell + 1) % spell_names.size()
    _update_hud()
    message.text = "Elemen dipilih: " + spell_names[selected_spell]

func _cycle_character():
    selected_character = (selected_character + 1) % character_names.size()
    var palette := [Color(0.12,0.48,0.85), Color(0.68,0.22,0.82), Color(0.18,0.68,0.42), Color(0.82,0.42,0.12), Color(0.72,0.72,0.82)]
    player_material.albedo_color = palette[selected_character % palette.size()]
    message.text = "Karakter: " + character_names[selected_character] + " (" + str(selected_character + 1) + "/30)"
    _update_hud()

func _cast_spell():
    if spell_cooldown > 0.0:
        message.text = "Sihir sedang cooldown."
        return
    var costs := [18,22,20,16,14,24,20,28]
    var damages := [38,32,28,25,0,42,35,48]
    var cost: int = costs[selected_spell]
    if mana < cost:
        message.text = "Mana tidak cukup!"
        return
    mana -= cost
    spell_cooldown = 1.1
    _spawn_spell_effect(spell_colors[selected_spell])
    if selected_spell == 4:
        hp = mini(100, hp + 35)
        message.text = "Sihir penyembuhan! +35 HP"
    elif is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 10.0:
        enemy_hp -= damages[selected_spell]
        message.text = spell_names[selected_spell] + " mengenai monster! -" + str(damages[selected_spell]) + " HP"
        if enemy_hp <= 0:
            enemy.queue_free()
            enemy = null
            xp += 45
            coins += 18
            message.text += " Monster dikalahkan! +45 EXP +18 koin"
            if xp >= 100:
                xp -= 100
                level += 1
                message.text += " LEVEL UP!"
    else:
        message.text = "Sihir " + spell_names[selected_spell] + " dilepaskan!"
    _update_hud()

func _spawn_spell_effect(effect_color: Color):
    var effect := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.65
    sphere.height = 1.3
    effect.mesh = sphere
    var material := StandardMaterial3D.new()
    material.albedo_color = effect_color
    material.emission_enabled = true
    material.emission = effect_color
    material.emission_energy_multiplier = 1.4
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color.a = 0.72
    effect.material_override = material
    effect.position = player.global_position + (-player.global_transform.basis.z * 2.0) + Vector3(0,1.0,0)
    add_child(effect)
    var tween := create_tween()
    tween.tween_property(effect, "scale", Vector3(2.2,2.2,2.2), 0.28)
    tween.tween_callback(effect.queue_free)

func _update_hud():
    if not is_instance_valid(hud): return
    hp_bar.value = hp
    xp_bar.value = xp
    hud.text = "HP: %d/100   MP: %d/100   LEVEL: %d   EXP: %d/100   KOIN: %d" % [hp,mana,level,xp,coins]
    if is_instance_valid(spell_label):
        spell_label.text = "Elemen: " + spell_names[selected_spell] + " | Sihir: tombol SIHIR"
    if is_instance_valid(character_label):
        character_label.text = "Hero: " + character_names[selected_character]
