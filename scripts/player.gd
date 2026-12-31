extends CharacterBody3D

@export var move_speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var look_sensitivity: float = 0.0025
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_touch_id: int = -1
var last_touch_position := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var joystick_touch_id: int = -1
var joystick_origin := Vector2(105, 0)

var camera: Camera3D
var pitch: float = 0.0
var health: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0
var food_count: int = 0
var water_count: int = 0
var med_count: int = 0
var survival_clock: float = 0.0
var camera_ray_length: float = 3.2
var ammo: int = 12
var reserve_ammo: int = 48
var fire_cooldown: float = 0.0
var weapon_root: Node3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var recoil_offset := Vector3.ZERO
var recoil_rotation := Vector3.ZERO
var gunshot_audio: AudioStreamPlayer
var reload_audio: AudioStreamPlayer

func _ready() -> void:
	name = "Player"
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	camera = Camera3D.new()
	camera.position.y = 1.58
	camera.current = true
	add_child(camera)
	_build_weapon_viewmodel()
	_build_audio()
	_build_touch_controls()
	_update_hud()

func _process(delta: float) -> void:
	if is_instance_valid(weapon_root):
		recoil_offset = recoil_offset.lerp(Vector3.ZERO, minf(1.0, delta * 13.0))
		recoil_rotation = recoil_rotation.lerp(Vector3.ZERO, minf(1.0, delta * 15.0))
		weapon_root.position = Vector3(0.28, -0.25, -0.52) + recoil_offset
		weapon_root.rotation = recoil_rotation

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if Input.is_action_just_pressed("ui_accept"):
			velocity.y = jump_velocity
	var input_vector := Vector2.ZERO
	input_vector.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_vector.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	if joystick_vector.length() > 0.12:
		input_vector = joystick_vector
	input_vector = input_vector.limit_length(1.0)
	var direction := (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	if direction.length() > 0.001:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 5.0 * delta)
	move_and_slide()
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	survival_clock += delta
	if survival_clock >= 1.0:
		survival_clock = 0.0
		hunger = maxf(0.0, hunger - 0.18)
		thirst = maxf(0.0, thirst - 0.28)
		if hunger <= 0.0 or thirst <= 0.0:
			health = maxf(0.0, health - 0.6)
		_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_rotate_view(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_try_pickup()
		elif event.keycode == KEY_R:
			_reload()
		elif event.keycode == KEY_F:
			_shoot()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_shoot()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.42 and joystick_touch_id == -1:
				joystick_touch_id = event.index
				joystick_origin = event.position
			else:
				look_touch_id = event.index
				last_touch_position = event.position
		else:
			if event.index == joystick_touch_id:
				joystick_touch_id = -1
				joystick_vector = Vector2.ZERO
			if event.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch_id:
			joystick_vector = ((event.position - joystick_origin) / 65.0).limit_length(1.0)
		elif event.index == look_touch_id:
			_rotate_view(event.relative)

func _rotate_view(relative: Vector2) -> void:
	rotate_y(-relative.x * look_sensitivity)
	pitch = clampf(pitch - relative.y * look_sensitivity, deg_to_rad(-80), deg_to_rad(80))
	camera.rotation.x = pitch

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	add_child(layer)
	var jump_button := Button.new()
	jump_button.text = "JUMP"
	jump_button.custom_minimum_size = Vector2(92, 62)
	jump_button.anchor_left = 1.0
	jump_button.anchor_right = 1.0
	jump_button.anchor_top = 1.0
	jump_button.anchor_bottom = 1.0
	jump_button.offset_left = -118
	jump_button.offset_right = -20
	jump_button.offset_top = -95
	jump_button.offset_bottom = -25
	jump_button.add_theme_font_size_override("font_size", 18)
	jump_button.pressed.connect(_jump)
	layer.add_child(jump_button)
	var interact_button := Button.new()
	interact_button.text = "USE"
	interact_button.custom_minimum_size = Vector2(92, 62)
	interact_button.anchor_left = 1.0
	interact_button.anchor_right = 1.0
	interact_button.anchor_top = 1.0
	interact_button.anchor_bottom = 1.0
	interact_button.offset_left = -224
	interact_button.offset_right = -126
	interact_button.offset_top = -95
	interact_button.offset_bottom = -25
	interact_button.add_theme_font_size_override("font_size", 18)
	interact_button.pressed.connect(_try_pickup)
	layer.add_child(interact_button)
	var shoot_button := Button.new()
	shoot_button.text = "FIRE"
	shoot_button.custom_minimum_size = Vector2(92, 62)
	shoot_button.anchor_left = 1.0
	shoot_button.anchor_right = 1.0
	shoot_button.anchor_top = 1.0
	shoot_button.anchor_bottom = 1.0
	shoot_button.offset_left = -118
	shoot_button.offset_right = -20
	shoot_button.offset_top = -172
	shoot_button.offset_bottom = -102
	shoot_button.add_theme_font_size_override("font_size", 18)
	shoot_button.pressed.connect(_shoot)
	layer.add_child(shoot_button)
	var reload_button := Button.new()
	reload_button.text = "RELOAD"
	reload_button.custom_minimum_size = Vector2(92, 48)
	reload_button.anchor_left = 1.0
	reload_button.anchor_right = 1.0
	reload_button.anchor_top = 1.0
	reload_button.anchor_bottom = 1.0
	reload_button.offset_left = -224
	reload_button.offset_right = -126
	reload_button.offset_top = -164
	reload_button.offset_bottom = -112
	reload_button.add_theme_font_size_override("font_size", 15)
	reload_button.pressed.connect(_reload)
	layer.add_child(reload_button)
	var move_hint := Label.new()
	move_hint.text = "MOVE"
	move_hint.anchor_top = 1.0
	move_hint.anchor_bottom = 1.0
	move_hint.offset_left = 42
	move_hint.offset_top = -45
	move_hint.offset_bottom = -18
	move_hint.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8, 0.7))
	layer.add_child(move_hint)
	var look_hint := Label.new()
	look_hint.text = "DRAG RIGHT SIDE TO LOOK"
	look_hint.anchor_left = 1.0
	look_hint.anchor_right = 1.0
	look_hint.anchor_top = 1.0
	look_hint.anchor_bottom = 1.0
	look_hint.offset_left = -260
	look_hint.offset_right = -18
	look_hint.offset_top = -35
	look_hint.offset_bottom = -12
	look_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	look_hint.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8, 0.65))
	layer.add_child(look_hint)

func _jump() -> void:
	if is_on_floor():
		velocity.y = jump_velocity

func _try_pickup() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * camera_ray_length)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var target: Object = hit.get("collider")
	if target == null or not target is Node3D or not target.is_in_group("loot"):
		return
	var kind: String = str(target.get_meta("loot_type", ""))
	match kind:
		"food":
			food_count += 1
			print("Canned food collected")
		"water":
			water_count += 1
			print("Bottled water collected")
		"med":
			med_count += 1
			print("Medical kit collected")
	target.queue_free()
	_update_hud()

func _update_hud() -> void:
	var game_root := get_parent()
	if game_root and game_root.has_method("update_survival_hud"):
		game_root.update_survival_hud(health, hunger, thirst, food_count, water_count, med_count, ammo, reserve_ammo)

func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	_update_hud()

func _shoot() -> void:
	if fire_cooldown > 0.0 or ammo <= 0:
		return
	fire_cooldown = 0.22
	ammo -= 1
	recoil_offset = Vector3(0.0, 0.018, 0.095)
	recoil_rotation = Vector3(deg_to_rad(-3.8), 0.0, 0.0)
	if is_instance_valid(gunshot_audio):
		gunshot_audio.play()
	_show_muzzle_flash()
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * 65.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Object = hit.get("collider")
		if target != null and target.has_method("take_damage"):
			target.take_damage(35.0)
			_spawn_hit_effect(hit.position, true)
		else:
			_spawn_hit_effect(hit.position, false)
	_update_hud()

func _reload() -> void:
	if ammo >= 12 or reserve_ammo <= 0:
		return
	var needed := 12 - ammo
	var loaded := mini(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	if is_instance_valid(reload_audio):
		reload_audio.play()
	_update_hud()

func _show_muzzle_flash() -> void:
	if not is_instance_valid(muzzle_flash):
		return
	muzzle_flash.visible = true
	muzzle_light.visible = true
	muzzle_light.light_energy = 2.8
	get_tree().create_timer(0.055).timeout.connect(func():
		if is_instance_valid(muzzle_flash):
			muzzle_flash.visible = false
			muzzle_light.visible = false
	)

func _spawn_hit_effect(world_position: Vector3, is_zombie: bool) -> void:
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.075 if is_zombie else 0.045
	sphere.height = sphere.radius * 2.0
	effect.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.42, 0.055, 0.035) if is_zombie else Color(1.0, 0.62, 0.2)
	effect.material_override = mat
	get_tree().current_scene.add_child(effect)
	effect.global_position = world_position
	var tween := create_tween()
	tween.tween_property(effect, "scale", Vector3.ONE * 2.4, 0.16)
	tween.tween_callback(effect.queue_free)

func _build_audio() -> void:
	gunshot_audio = AudioStreamPlayer.new()
	gunshot_audio.name = "GunshotAudio"
	gunshot_audio.volume_db = -3.0
	gunshot_audio.stream = _make_effect_sound(0.14, true)
	camera.add_child(gunshot_audio)
	reload_audio = AudioStreamPlayer.new()
	reload_audio.name = "ReloadAudio"
	reload_audio.volume_db = -7.0
	reload_audio.stream = _make_effect_sound(0.20, false)
	camera.add_child(reload_audio)

func _make_effect_sound(duration: float, gunshot: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var envelope := exp(-t * (34.0 if gunshot else 17.0))
		var noise := sin(float(i) * 12.9898) * sin(float(i) * 0.173)
		var wave := (noise * (0.78 if gunshot else 0.22) + sin(TAU * (72.0 if gunshot else 920.0) * t) * (0.85 if gunshot else 0.78)) * envelope
		var sample := int(clampf(wave, -1.0, 1.0) * 24500.0)
		bytes.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream

func _build_weapon_viewmodel() -> void:
	weapon_root = Node3D.new()
	weapon_root.name = "FirstPersonWeapon"
	weapon_root.position = Vector3(0.28, -0.25, -0.52)
	camera.add_child(weapon_root)
	muzzle_flash = MeshInstance3D.new()
	muzzle_flash.name = "MuzzleFlash"
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.055
	flash_mesh.height = 0.11
	muzzle_flash.mesh = flash_mesh
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = Color(1.0, 0.58, 0.12)
	muzzle_flash.material_override = flash_mat
	muzzle_flash.position = Vector3(0, 0.025, -0.96)
	muzzle_flash.visible = false
	weapon_root.add_child(muzzle_flash)
	muzzle_light = OmniLight3D.new()
	muzzle_light.position = muzzle_flash.position
	muzzle_light.light_color = Color(1.0, 0.55, 0.18)
	muzzle_light.omni_range = 4.0
	muzzle_light.light_energy = 2.8
	muzzle_light.visible = false
	weapon_root.add_child(muzzle_light)
	var steel := _weapon_material(Color(0.075, 0.085, 0.08), 0.82, 0.28)
	var black_polymer := _weapon_material(Color(0.105, 0.095, 0.075), 0.05, 0.72)
	var wood := _weapon_material(Color(0.25, 0.16, 0.085), 0.0, 0.82)
	var brass := _weapon_material(Color(0.48, 0.34, 0.13), 0.65, 0.32)
	var cloth := _weapon_material(Color(0.20, 0.23, 0.19), 0.0, 0.96)
	var glove := _weapon_material(Color(0.12, 0.13, 0.105), 0.0, 0.94)
	# AK-style receiver, wooden furniture and curved magazine.
	_add_weapon_box("Steel receiver", Vector3(0, 0, 0), Vector3(0.17, 0.14, 0.34), steel)
	_add_weapon_box("Dust cover", Vector3(0, 0.078, 0.015), Vector3(0.155, 0.035, 0.29), black_polymer)
	_add_weapon_box("Wood handguard", Vector3(0, 0.012, -0.265), Vector3(0.145, 0.105, 0.27), wood)
	_add_weapon_box("Upper handguard", Vector3(0, 0.078, -0.265), Vector3(0.12, 0.025, 0.25), black_polymer)
	_add_weapon_box("Wood stock", Vector3(0, -0.012, 0.31), Vector3(0.13, 0.13, 0.31), wood)
	_add_weapon_box("Butt plate", Vector3(0, -0.012, 0.47), Vector3(0.135, 0.14, 0.025), steel)
	_add_weapon_box("Pistol grip", Vector3(0, -0.145, 0.095), Vector3(0.085, 0.20, 0.105), black_polymer)
	_add_weapon_box("Magazine body", Vector3(0, -0.17, -0.025), Vector3(0.105, 0.23, 0.14), steel)
	_add_weapon_box("Magazine base", Vector3(0, -0.292, -0.025), Vector3(0.11, 0.025, 0.145), black_polymer)
	# Barrel, gas tube, front sight and muzzle.
	_add_weapon_cylinder("Barrel", Vector3(0, 0.025, -0.56), 0.022, 0.62, steel, 90)
	_add_weapon_cylinder("Gas tube", Vector3(0, 0.095, -0.31), 0.018, 0.36, steel, 90)
	_add_weapon_cylinder("Muzzle brake", Vector3(0, 0.025, -0.89), 0.035, 0.105, steel, 90)
	_add_weapon_box("Front sight post", Vector3(0, 0.13, -0.68), Vector3(0.035, 0.09, 0.035), steel)
	_add_weapon_box("Rear sight", Vector3(0, 0.12, -0.10), Vector3(0.075, 0.055, 0.06), steel)
	_add_weapon_box("Top rail", Vector3(0, 0.105, -0.12), Vector3(0.055, 0.018, 0.27), black_polymer)
	_add_weapon_box("Trigger guard", Vector3(0, -0.105, 0.055), Vector3(0.09, 0.018, 0.12), steel)
	_add_weapon_box("Trigger", Vector3(0, -0.13, 0.02), Vector3(0.018, 0.055, 0.025), brass)
	_add_weapon_box("Safety lever", Vector3(0.092, 0.015, 0.045), Vector3(0.012, 0.065, 0.12), steel)
	_add_weapon_box("Charging handle", Vector3(0.105, 0.075, -0.035), Vector3(0.045, 0.025, 0.035), steel)
	# Forearms extend from the lower screen edges toward the rifle.
	_add_weapon_box("Left forearm sleeve", Vector3(-0.24, -0.34, -0.22), Vector3(0.17, 0.16, 0.34), cloth)
	_add_weapon_box("Right forearm sleeve", Vector3(0.25, -0.34, 0.13), Vector3(0.17, 0.16, 0.32), cloth)
	# Gloved support hand wraps around the handguard.
	_add_weapon_box("Support palm", Vector3(-0.16, -0.155, -0.245), Vector3(0.14, 0.105, 0.15), glove)
	for i in range(4):
		_add_weapon_box("Support finger " + str(i), Vector3(-0.105 + i * 0.018, -0.205, -0.30 + i * 0.025), Vector3(0.025, 0.045, 0.13), glove)
	_add_weapon_box("Support thumb", Vector3(-0.235, -0.115, -0.19), Vector3(0.045, 0.055, 0.15), glove)
	# Firing hand grips the pistol grip; fingers curl around its front.
	_add_weapon_box("Firing palm", Vector3(0.135, -0.15, 0.105), Vector3(0.13, 0.11, 0.14), glove)
	for i in range(4):
		_add_weapon_box("Firing finger " + str(i), Vector3(0.09 + i * 0.022, -0.205, 0.045 + i * 0.018), Vector3(0.024, 0.045, 0.085), glove)
	_add_weapon_box("Firing thumb", Vector3(0.205, -0.12, 0.13), Vector3(0.045, 0.055, 0.13), glove)

func _weapon_material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	return mat

func _add_weapon_cylinder(label: String, pos: Vector3, radius: float, length: float, material: Material, angle: float) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	part.rotation.x = deg_to_rad(angle)
	weapon_root.add_child(part)

func _add_weapon_box(label: String, pos: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	weapon_root.add_child(part)

func _jump_action() -> void:
	_jump()
