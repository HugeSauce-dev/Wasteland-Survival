extends CharacterBody3D

var target: Node3D
var health: float = 70.0
var move_speed: float = 1.45
var attack_timer: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var anim_time: float = 0.0
var dead: bool = false
var attacking: bool = false
var torso: MeshInstance3D
var head: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var hit_reaction: float = 0.0
var original_torso_material: StandardMaterial3D

func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = 0.95
	add_child(collider)
	var sickly := _mat(Color(0.32, 0.39, 0.27))
	var shirt := _mat(Color(0.19, 0.22, 0.18))
	original_torso_material = shirt
	var torn_cloth := _mat(Color(0.11, 0.13, 0.11))
	torso = _capsule("Torn shirt torso", 0.38, 1.15, shirt, Vector3(0, 1.05, 0))
	head = MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head.mesh = head_mesh
	head.material_override = sickly
	head.position = Vector3(0, 1.78, 0)
	add_child(head)
	left_arm = _limb_pivot("Left arm", Vector3(-0.43, 1.48, -0.02), 0.12, 0.76, sickly)
	right_arm = _limb_pivot("Right arm", Vector3(0.43, 1.48, -0.02), 0.12, 0.76, sickly)
	left_leg = _limb_pivot("Left leg", Vector3(-0.19, 0.66, 0), 0.15, 0.82, torn_cloth)
	right_leg = _limb_pivot("Right leg", Vector3(0.19, 0.66, 0), 0.15, 0.82, torn_cloth)
	_add_detail("Left shoulder tear", Vector3(-0.43, 1.43, -0.08), Vector3(0.18, 0.2, 0.12), shirt)
	_add_detail("Right shoulder tear", Vector3(0.43, 1.43, -0.08), Vector3(0.18, 0.2, 0.12), shirt)

func _physics_process(delta: float) -> void:
	if dead:
		return
	anim_time += delta
	hit_reaction = maxf(0.0, hit_reaction - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	var moving := false
	if is_instance_valid(target):
		var offset := target.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > 1.35:
			var direction := offset.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(global_position + direction, Vector3.UP)
			moving = true
			attacking = false
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)
			attacking = true
			if attack_timer <= 0.0 and target.has_method("take_damage"):
				target.take_damage(7.0)
				attack_timer = 1.4
	_animate_body(moving)
	move_and_slide()

func _animate_body(moving: bool) -> void:
	var stride := sin(anim_time * 7.0) if moving else 0.0
	left_leg.rotation.x = stride * 0.55
	right_leg.rotation.x = -stride * 0.55
	left_arm.rotation.x = 0.42 + stride * 0.32
	right_arm.rotation.x = 0.42 - stride * 0.32
	if attacking:
		left_arm.rotation.x = lerpf(left_arm.rotation.x, 1.05, 0.18)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, 1.05, 0.18)
		torso.rotation.x = lerpf(torso.rotation.x, -0.12, 0.12)
	else:
		torso.rotation.x = lerpf(torso.rotation.x, 0.0, 0.12)
	torso.position.y = 1.05 + (absf(stride) * 0.035 if moving else 0.0)
	head.position.y = 1.78 + (sin(anim_time * 5.0) * 0.025 if moving else 0.0)

func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	hit_reaction = 0.18
	if is_instance_valid(torso):
		torso.rotation.x = -0.28
		# Brief red-tinted impact flash without changing the zombie's body type.
		var flash_mat := _mat(Color(0.42, 0.075, 0.055))
		torso.material_override = flash_mat
		get_tree().create_timer(0.12).timeout.connect(func():
			if is_instance_valid(torso) and not dead:
				torso.material_override = original_torso_material
		)
	if is_instance_valid(target):
		var away := global_position - target.global_position
		away.y = 0.0
		if away.length() > 0.01:
			velocity += away.normalized() * 1.8
	if health <= 0.0:
		_die()

func _die() -> void:
	dead = true
	velocity = Vector3.ZERO
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	var fall := create_tween()
	fall.set_parallel(true)
	fall.tween_property(self, "rotation:z", deg_to_rad(82.0), 0.55)
	fall.tween_property(self, "position:y", 0.12, 0.55)
	await fall.finished
	queue_free()

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.96
	return material

func _capsule(label: String, radius: float, height: float, material: Material, pos: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	add_child(part)
	return part

func _limb_pivot(label: String, pos: Vector3, radius: float, height: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = pos
	add_child(pivot)
	var limb := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	limb.mesh = mesh
	limb.material_override = material
	limb.position.y = -height * 0.38
	pivot.add_child(limb)
	return pivot

func _add_detail(label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var detail := MeshInstance3D.new()
	detail.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	detail.mesh = mesh
	detail.material_override = material
	detail.position = pos
	add_child(detail)
