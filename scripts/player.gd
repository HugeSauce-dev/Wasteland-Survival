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
	_build_touch_controls()
	_update_hud()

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
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * 65.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Object = hit.get("collider")
		if target != null and target.has_method("take_damage"):
			target.take_damage(35.0)
	_update_hud()

func _reload() -> void:
	if ammo >= 12 or reserve_ammo <= 0:
		return
	var needed := 12 - ammo
	var loaded := mini(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	_update_hud()

func _build_weapon_viewmodel() -> void:
	weapon_root = Node3D.new()
	weapon_root.name = "FirstPersonWeapon"
	weapon_root.position = Vector3(0.28, -0.25, -0.52)
	camera.add_child(weapon_root)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.075, 0.085, 0.08)
	dark.metallic = 0.72
	dark.roughness = 0.38
	var polymer := StandardMaterial3D.new()
	polymer.albedo_color = Color(0.16, 0.13, 0.095)
	polymer.roughness = 0.78
	_add_weapon_box("Receiver", Vector3(0, 0, 0), Vector3(0.16, 0.13, 0.34), dark)
	_add_weapon_box("Handguard", Vector3(0, 0.015, -0.27), Vector3(0.13, 0.11, 0.25), polymer)
	_add_weapon_box("Stock", Vector3(0, -0.015, 0.28), Vector3(0.12, 0.12, 0.28), polymer)
	_add_weapon_box("Grip", Vector3(0, -0.14, 0.08), Vector3(0.09, 0.2, 0.1), polymer)
	_add_weapon_box("Magazine", Vector3(0, -0.18, -0.02), Vector3(0.11, 0.24, 0.13), dark)
	var barrel := MeshInstance3D.new()
	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.025
	barrel_mesh.bottom_radius = 0.025
	barrel_mesh.height = 0.48
	barrel.mesh = barrel_mesh
	barrel.material_override = dark
	barrel.position = Vector3(0, 0.025, -0.53)
	barrel.rotation.x = deg_to_rad(90)
	weapon_root.add_child(barrel)
	var sleeve_mat := StandardMaterial3D.new()
	sleeve_mat.albedo_color = Color(0.22, 0.25, 0.21)
	sleeve_mat.roughness = 0.95
	_add_weapon_box("Right Sleeve", Vector3(0.23, -0.31, 0.13), Vector3(0.16, 0.13, 0.32), sleeve_mat)
	_add_weapon_box("Left Sleeve", Vector3(-0.18, -0.28, -0.2), Vector3(0.15, 0.13, 0.3), sleeve_mat)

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
