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
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_try_pickup()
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
		game_root.update_survival_hud(health, hunger, thirst, food_count, water_count, med_count)

func _jump_action() -> void:
	_jump()
