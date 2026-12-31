extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ZOMBIE_SCRIPT = preload("res://scripts/zombie.gd")
var status_label: Label
var inventory_label: Label
var texture_cache: Dictionary = {}

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()
	_build_loot()
	_build_zombies()

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)

	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.075, 0.105, 0.14)
	sky_mat.sky_horizon_color = Color(0.48, 0.39, 0.29)
	sky_mat.ground_bottom_color = Color(0.12, 0.11, 0.09)
	sky_mat.ground_horizon_color = Color(0.35, 0.29, 0.22)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.48, 0.42, 0.34)
	env.fog_density = 0.0018
	world_env.environment = env
	add_child(world_env)

	var dirt := _surface_material(Color(0.25, 0.22, 0.16), 1.0)
	# Surface terrain is split around the bunker stairwell so the entrance stays open.
	_make_box("Wasteland Ground West", Vector3(-46.5, -0.6, 0), Vector3(87, 1, 180), Color(0.25, 0.22, 0.16))
	_make_box("Wasteland Ground East", Vector3(46.5, -0.6, 0), Vector3(87, 1, 180), Color(0.25, 0.22, 0.16))
	_make_box("Wasteland Ground North", Vector3(0, -0.6, -40.75), Vector3(6, 1, 98.5), Color(0.25, 0.22, 0.16))
	_make_box("Wasteland Ground South", Vector3(0, -0.6, 56), Vector3(6, 1, 68), Color(0.25, 0.22, 0.16))
	# Cracked access road leading away from the bunker into the ruined district.
	_make_box("Broken Asphalt Road", Vector3(0, -0.055, 47), Vector3(8.5, 0.09, 92), Color(0.105, 0.11, 0.105))
	for z in range(8, 91, 12):
		_prop_box("Faded road marking", Vector3(0, 0.0, float(z)), Vector3(0.12, 0.012, 4.2), Color(0.62, 0.52, 0.32))
	_prop_box("Roadside left curb", Vector3(-4.45, -0.015, 47), Vector3(0.22, 0.18, 92), Color(0.31, 0.29, 0.25))
	_prop_box("Roadside right curb", Vector3(4.45, -0.015, 47), Vector3(0.22, 0.18, 92), Color(0.31, 0.29, 0.25))

	# Underground bunker: floor and room are fully below the wasteland surface.
	_make_box("Bunker reinforced floor", Vector3(0, -5.2, 0), Vector3(18, 0.35, 18), Color(0.32, 0.34, 0.35))
	_make_box("Bunker rear wall", Vector3(0, -2.85, -9), Vector3(18, 4.7, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Bunker left wall", Vector3(-9, -2.85, 0), Vector3(0.5, 4.7, 18), Color(0.24, 0.27, 0.29))
	_make_box("Bunker right wall", Vector3(9, -2.85, 0), Vector3(0.5, 4.7, 18), Color(0.24, 0.27, 0.29))
	_make_box("Bunker ceiling", Vector3(0, -0.35, 0), Vector3(18, 0.4, 18), Color(0.19, 0.21, 0.22))
	# Front wall is split to form a clear passage into the stairwell.
	_make_box("Bunker front left", Vector3(-6.2, -2.85, 9), Vector3(5.6, 4.7, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Bunker front right", Vector3(6.2, -2.85, 9), Vector3(5.6, 4.7, 0.5), Color(0.24, 0.27, 0.29))
	_make_box("Bunker entrance lintel", Vector3(0, -0.85, 9), Vector3(6.8, 0.6, 0.5), Color(0.24, 0.27, 0.29))
	_prop_box("Bunker blast door folded open", Vector3(3.65, -2.85, 8.72), Vector3(0.18, 3.5, 6.2), Color(0.12, 0.16, 0.16))
	_prop_box("Door warning stripe", Vector3(3.53, -4.55, 8.60), Vector3(0.025, 0.12, 5.8), Color(0.78, 0.48, 0.12))
	_prop_box("Bunker ventilation unit", Vector3(-7.2, -0.05, -6.8), Vector3(2.0, 0.55, 1.5), Color(0.17, 0.19, 0.18))
	for i in range(5):
		_prop_box("Vent grille", Vector3(-7.2, 0.24, -7.35 + float(i) * 0.25), Vector3(1.45, 0.035, 0.07), Color(0.055, 0.065, 0.06))

	# Concrete stairwell rises from the bunker entrance to an open surface exit.
	for i in range(10):
		var step_z := 9.65 + float(i) * 1.05
		var step_top := -4.65 + float(i) * 0.48
		# Use StaticBody3D stair treads so the player can physically walk up them.
		_make_box("Bunker stair tread", Vector3(0, step_top - 0.13, step_z), Vector3(4.2, 0.26, 1.18), Color(0.29, 0.30, 0.29))
		_make_box("Stair nosing", Vector3(0, step_top + 0.015, step_z - 0.48), Vector3(4.2, 0.045, 0.08), Color(0.42, 0.39, 0.31))
	# A solid top landing bridges the final stair to the outdoor ground level.
	_make_box("Bunker stair surface landing", Vector3(0, -0.20, 20.45), Vector3(4.2, 0.20, 1.8), Color(0.30, 0.31, 0.29))
	# Tall retaining walls follow the stair slope and keep the player on the steps.
	for i in range(5):
		var wall_z := 11.0 + float(i) * 2.0
		var wall_y := -3.85 + float(i) * 0.96
		_make_box("Stairwell left retaining wall", Vector3(-2.35, wall_y, wall_z), Vector3(0.28, 3.0, 2.2), Color(0.23, 0.25, 0.24))
		_make_box("Stairwell right retaining wall", Vector3(2.35, wall_y, wall_z), Vector3(0.28, 3.0, 2.2), Color(0.23, 0.25, 0.24))
	_prop_box("Surface stairwell rim left", Vector3(-2.65, 0.05, 19.8), Vector3(0.35, 0.35, 5.0), Color(0.30, 0.31, 0.29))
	_prop_box("Surface stairwell rim right", Vector3(2.65, 0.05, 19.8), Vector3(0.35, 0.35, 5.0), Color(0.30, 0.31, 0.29))
	_build_bunker_surface_entrance()
	# Ruined roadside buildings with actual open interiors, doors and windows.
	_build_ruined_house(Vector3(27, 0, -28), 0)
	_build_ruined_house(Vector3(-34, 0, -37), 1)
	_build_ruined_house(Vector3(43, 0, 42), 2)
	# Wrecked vehicles and roadside barricades.
	_build_wrecked_car(Vector3(8.5, 0, 29), -0.22)
	_build_wrecked_car(Vector3(-10, 0, 62), 0.16)
	_build_barricade(Vector3(-7, 0, 21), 0.12)
	_build_barricade(Vector3(7, 0, 52), -0.18)

	# Broken perimeter fencing around a deserted checkpoint.
	for x in range(-22, 24, 4):
		if absf(float(x)) > 7.0:
			_prop_box("Checkpoint fence post", Vector3(float(x), 1.0, 76), Vector3(0.16, 2.0, 0.16), Color(0.25, 0.24, 0.20))
	for x in range(-22, 23, 4):
		_prop_box("Checkpoint fence rail", Vector3(float(x), 1.55, 76), Vector3(4.0, 0.12, 0.12), Color(0.22, 0.23, 0.20))
	_prop_box("Checkpoint sign", Vector3(-15, 3.2, 75.7), Vector3(5.0, 1.3, 0.16), Color(0.18, 0.23, 0.19))
	_prop_box("Checkpoint sign lettering", Vector3(-15, 3.25, 75.58), Vector3(3.8, 0.08, 0.025), Color(0.78, 0.69, 0.46))

	# Rubble fields, rocks, dead trees and utility poles add silhouettes across the map.
	var rng := RandomNumberGenerator.new()
	rng.seed = 82461
	for i in range(46):
		var x := rng.randf_range(-78.0, 78.0)
		var z := rng.randf_range(-78.0, 88.0)
		if Vector2(x, z).length() < 13.0 or (absf(x) < 5.5 and z > 8.0 and z < 90.0):
			continue
		var rock_size := rng.randf_range(0.45, 1.7)
		_prop_rock(Vector3(x, -0.02, z), rock_size, rng.randf_range(0.7, 1.5))
	for i in range(18):
		var x := rng.randf_range(-75.0, 75.0)
		var z := rng.randf_range(-75.0, 85.0)
		if Vector2(x, z).length() < 16.0:
			continue
		_build_dead_tree(Vector3(x, 0, z), rng.randf_range(0.75, 1.25))
	for z in [18.0, 42.0, 66.0]:
		_build_power_pole(Vector3(-7.0, 0, z))
		_build_power_pole(Vector3(7.0, 0, z))

	# Small concrete drainage channel and scattered debris near the road.
	_prop_box("Drainage channel", Vector3(13, -0.02, 48), Vector3(1.1, 0.18, 56), Color(0.22, 0.23, 0.22))
	for i in range(12):
		var px := rng.randf_range(-17.0, 17.0)
		var pz := rng.randf_range(12.0, 88.0)
		if absf(px) > 5.5:
			_prop_box("Scattered concrete rubble", Vector3(px, 0.15, pz), Vector3(rng.randf_range(0.3, 1.2), rng.randf_range(0.2, 0.6), rng.randf_range(0.3, 1.0)), Color(0.34, 0.32, 0.27))

func _build_bunker_surface_entrance() -> void:
	# Medium-sized, partly buried apocalypse entrance inspired by the rusty double-blast-door concept.
	# The stairwell remains open and walkable; both door leaves are swung outward.
	_make_box("Bunker exterior landing", Vector3(0, -0.22, 23.35), Vector3(6.0, 0.24, 3.4), Color(0.27, 0.28, 0.26))

	# Reinforced concrete portal, roof cap and battered side wings.
	_make_box("Entrance left concrete pier", Vector3(-2.55, 1.45, 22.0), Vector3(0.62, 2.9, 0.9), Color(0.25, 0.27, 0.26))
	_make_box("Entrance right concrete pier", Vector3(2.55, 1.45, 22.0), Vector3(0.62, 2.9, 0.9), Color(0.25, 0.27, 0.26))
	_make_box("Entrance reinforced lintel", Vector3(0, 3.02, 22.0), Vector3(5.7, 0.62, 1.0), Color(0.22, 0.24, 0.23))
	_make_box("Entrance buried roof slab", Vector3(0, 3.35, 21.15), Vector3(6.5, 0.34, 2.7), Color(0.23, 0.25, 0.23))
	_make_box("Entrance left wing wall", Vector3(-3.25, 0.78, 20.45), Vector3(0.48, 1.55, 4.0), Color(0.25, 0.26, 0.24))
	_make_box("Entrance right wing wall", Vector3(3.25, 0.78, 20.45), Vector3(0.48, 1.55, 4.0), Color(0.25, 0.26, 0.24))
	_make_box("Left damaged portal brace", Vector3(-2.93, 1.45, 21.75), Vector3(0.22, 2.2, 1.1), Color(0.18, 0.20, 0.19))
	_make_box("Right damaged portal brace", Vector3(2.93, 1.45, 21.75), Vector3(0.22, 2.2, 1.1), Color(0.18, 0.20, 0.19))

	# Earthen shoulders help the structure look buried in the wasteland instead of freestanding.
	for side in [-1.0, 1.0]:
		var berm := MeshInstance3D.new()
		berm.name = "Overgrown earth berm"
		var berm_mesh := SphereMesh.new()
		berm_mesh.radius = 1.0
		berm_mesh.height = 2.0
		berm.mesh = berm_mesh
		berm.material_override = _surface_material(Color(0.20, 0.19, 0.13), 1.0)
		berm.position = Vector3(side * 4.0, 0.02, 20.9)
		berm.scale = Vector3(2.2, 0.72, 2.8)
		add_child(berm)

	# Two thick steel leaves on hinge pivots. They stand partly open so the stairwell stays usable.
	var bunker_steel := _make_bunker_steel_material()
	_add_bunker_blast_door("Left blast door", Vector3(-2.22, 1.38, 22.0), 1.02, -deg_to_rad(48.0), bunker_steel)
	_add_bunker_blast_door("Right blast door", Vector3(2.22, 1.38, 22.0), -1.02, deg_to_rad(48.0), bunker_steel)

	# Rusted frame plates, exposed bolts and battered warning markings.
	_prop_box("Left door frame steel", Vector3(-2.16, 1.42, 22.48), Vector3(0.16, 2.78, 0.12), Color(0.24, 0.13, 0.085))
	_prop_box("Right door frame steel", Vector3(2.16, 1.42, 22.48), Vector3(0.16, 2.78, 0.12), Color(0.24, 0.13, 0.085))
	for i in range(7):
		var stripe_x := -1.65 + float(i) * 0.55
		_prop_box("Lintel hazard stripe", Vector3(stripe_x, 3.02, 22.53), Vector3(0.24, 0.12, 0.045), Color(0.72, 0.39, 0.10) if i % 2 == 0 else Color(0.075, 0.08, 0.075))

	# Red emergency beacons on both sides of the entrance.
	for side in [-1.0, 1.0]:
		var beacon := MeshInstance3D.new()
		beacon.name = "Red bunker warning beacon"
		var beacon_mesh := SphereMesh.new()
		beacon_mesh.radius = 0.14
		beacon_mesh.height = 0.28
		beacon.mesh = beacon_mesh
		var beacon_mat := StandardMaterial3D.new()
		beacon_mat.albedo_color = Color(0.65, 0.035, 0.02)
		beacon_mat.emission_enabled = true
		beacon_mat.emission = Color(0.9, 0.025, 0.01)
		beacon_mat.emission_energy_multiplier = 1.8
		beacon.material_override = beacon_mat
		beacon.position = Vector3(side * 2.78, 2.72, 22.52)
		add_child(beacon)
		var warning_light := OmniLight3D.new()
		warning_light.name = "Red entrance warning light"
		warning_light.position = Vector3(side * 2.78, 2.72, 22.35)
		warning_light.light_color = Color(1.0, 0.045, 0.02)
		warning_light.light_energy = 1.1
		warning_light.omni_range = 4.5
		add_child(warning_light)

	# Small access keypad, conduit and a battered warning plaque.
	_prop_box("Entrance keypad housing", Vector3(-2.94, 1.42, 22.48), Vector3(0.32, 0.48, 0.12), Color(0.075, 0.09, 0.085))
	_prop_box("Keypad green status display", Vector3(-2.94, 1.53, 22.555), Vector3(0.18, 0.09, 0.025), Color(0.12, 0.48, 0.22))
	_prop_box("Keypad lower buttons", Vector3(-2.94, 1.34, 22.555), Vector3(0.20, 0.12, 0.025), Color(0.48, 0.43, 0.31))
	_prop_box("Warning plaque", Vector3(0, 3.02, 22.57), Vector3(1.65, 0.28, 0.08), Color(0.12, 0.13, 0.12))
	_prop_box("Warning plaque red stripe", Vector3(0, 2.91, 22.62), Vector3(1.25, 0.035, 0.025), Color(0.72, 0.055, 0.025))

	# Surface rubble, broken concrete and rusted debris around the threshold.
	var rubble_a := _prop_box("Entrance rubble left", Vector3(-3.45, 0.18, 22.9), Vector3(1.25, 0.34, 0.85), Color(0.31, 0.29, 0.25))
	rubble_a.rotation = Vector3(0.08, 0.42, 0.16)
	var rubble_b := _prop_box("Entrance rubble right", Vector3(3.55, 0.16, 22.75), Vector3(1.05, 0.28, 0.72), Color(0.29, 0.28, 0.24))
	rubble_b.rotation = Vector3(-0.12, -0.5, -0.18)
	var broken_slab := _prop_box("Broken concrete at entrance", Vector3(-2.75, 0.12, 19.5), Vector3(1.5, 0.22, 0.8), Color(0.34, 0.31, 0.26))
	broken_slab.rotation.y = 0.35
	for i in range(5):
		var weed := MeshInstance3D.new()
		weed.name = "Entrance dead weed"
		var weed_mesh := CylinderMesh.new()
		weed_mesh.top_radius = 0.012
		weed_mesh.bottom_radius = 0.035
		weed_mesh.height = 0.48 + float(i % 3) * 0.12
		weed.mesh = weed_mesh
		weed.material_override = _surface_material(Color(0.16, 0.18, 0.10), 1.0)
		weed.position = Vector3(-3.8 + float(i) * 1.8, 0.28, 24.1 + float(i % 2) * 0.45)
		weed.rotation.z = deg_to_rad(float(i % 3 - 1) * 18.0)
		add_child(weed)

func _make_bunker_steel_material() -> StandardMaterial3D:
	# Shared corroded-steel PBR material with worn paint, rust streaks, scratches and pitting.
	const TEX_SIZE := 128
	var albedo_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var roughness_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var height_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var rust_noise := FastNoiseLite.new()
	rust_noise.seed = 4817
	rust_noise.frequency = 0.055
	rust_noise.fractal_octaves = 4
	rust_noise.fractal_gain = 0.62
	var streak_noise := FastNoiseLite.new()
	streak_noise.seed = 991
	streak_noise.frequency = 0.018
	streak_noise.fractal_octaves = 3
	var pitting_noise := FastNoiseLite.new()
	pitting_noise.seed = 2603
	pitting_noise.frequency = 0.22
	pitting_noise.fractal_octaves = 2
	var scratch_noise := FastNoiseLite.new()
	scratch_noise.seed = 7109
	scratch_noise.frequency = 0.11
	scratch_noise.fractal_octaves = 1
	for y in range(TEX_SIZE):
		for x in range(TEX_SIZE):
			var rust_field := rust_noise.get_noise_2d(float(x), float(y))
			var streak_field := streak_noise.get_noise_2d(float(x) * 0.45, float(y) * 1.7)
			var pits := pitting_noise.get_noise_2d(float(x), float(y))
			var scratches := absf(scratch_noise.get_noise_2d(float(x) * 1.8, float(y) * 0.42))
			var rust_amount := clampf((0.12 - rust_field) * 1.25, 0.0, 0.78)
			rust_amount = clampf(rust_amount + maxf(0.0, -streak_field - 0.28) * 0.22, 0.0, 0.88)
			var steel := Color(0.105, 0.135, 0.125)
			var rust := Color(0.36, 0.155, 0.065)
			var pixel := steel.lerp(rust, rust_amount)
			if pits < -0.48:
				pixel = pixel.darkened(0.32)
			elif pits > 0.58:
				pixel = pixel.lightened(0.14)
			if scratches < 0.018:
				pixel = pixel.lerp(Color(0.48, 0.39, 0.27), 0.62)
			albedo_image.set_pixel(x, y, Color(pixel.r, pixel.g, pixel.b, 1.0))
			var rough := clampf(0.52 + rust_amount * 0.43 + absf(pits) * 0.08, 0.42, 1.0)
			roughness_image.set_pixel(x, y, Color(rough, rough, rough, 1.0))
			var height := clampf(0.55 - rust_amount * 0.16 - maxf(0.0, -pits) * 0.12, 0.0, 1.0)
			height_image.set_pixel(x, y, Color(height, height, height, 1.0))
	height_image.bump_map_to_normal_map(2.8)
	var steel_material := StandardMaterial3D.new()
	steel_material.albedo_color = Color.WHITE
	steel_material.albedo_texture = ImageTexture.create_from_image(albedo_image)
	steel_material.metallic = 0.58
	steel_material.roughness = 0.86
	steel_material.roughness_texture = ImageTexture.create_from_image(roughness_image)
	steel_material.normal_enabled = true
	steel_material.normal_texture = ImageTexture.create_from_image(height_image)
	steel_material.normal_scale = 0.9
	steel_material.uv1_scale = Vector3(2.2, 2.2, 2.2)
	return steel_material

func _add_bunker_blast_door(label: String, hinge_position: Vector3, panel_offset_x: float, open_angle: float, steel_material: StandardMaterial3D) -> void:
	var hinge := Node3D.new()
	hinge.name = label + " hinge"
	hinge.position = hinge_position
	hinge.rotation.y = open_angle
	add_child(hinge)

	var panel := MeshInstance3D.new()
	panel.name = label + " armored steel leaf"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(2.04, 2.72, 0.22)
	panel.mesh = panel_mesh
	panel.material_override = steel_material
	panel.position = Vector3(panel_offset_x, 0, 0)
	hinge.add_child(panel)

	# Raised reinforcement ribs and a central locking spine give each leaf real blast-door depth.
	for y in [-0.92, 0.0, 0.92]:
		var rib := MeshInstance3D.new()
		rib.name = "Rusted door reinforcement rib"
		var rib_mesh := BoxMesh.new()
		rib_mesh.size = Vector3(1.88, 0.13, 0.10)
		rib.mesh = rib_mesh
		rib.material_override = steel_material
		rib.position = Vector3(panel_offset_x, y, 0.16)
		hinge.add_child(rib)

	var lock_bar := MeshInstance3D.new()
	lock_bar.name = "Door locking bar"
	var lock_mesh := BoxMesh.new()
	lock_mesh.size = Vector3(0.14, 2.35, 0.13)
	lock_bar.mesh = lock_mesh
	lock_bar.material_override = steel_material
	lock_bar.position = Vector3(panel_offset_x, 0, 0.18)
	hinge.add_child(lock_bar)

	# Three large hinge barrels on the outer edge of each steel leaf.
	for y in [-0.92, 0.0, 0.92]:
		var hinge_barrel := MeshInstance3D.new()
		hinge_barrel.name = "Blast door hinge barrel"
		var barrel_mesh := CylinderMesh.new()
		barrel_mesh.top_radius = 0.095
		barrel_mesh.bottom_radius = 0.095
		barrel_mesh.height = 0.24
		hinge_barrel.mesh = barrel_mesh
		hinge_barrel.material_override = steel_material
		hinge_barrel.position = Vector3(0, y, 0.16)
		hinge.add_child(hinge_barrel)

	var handle := MeshInstance3D.new()
	handle.name = "Blast door locking handle"
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.22
	handle_mesh.bottom_radius = 0.22
	handle_mesh.height = 0.07
	handle.mesh = handle_mesh
	handle.material_override = steel_material
	handle.position = Vector3(panel_offset_x, 0, 0.25)
	handle.rotation.x = deg_to_rad(90.0)
	hinge.add_child(handle)

func _make_bunker_concrete_material(tint: Color) -> StandardMaterial3D:
	# Layered, weather-beaten poured concrete for bunker walls, floors and stairwell.
	var key := "bunker_concrete_%d_%d_%d" % [roundi(tint.r * 255.0), roundi(tint.g * 255.0), roundi(tint.b * 255.0)]
	if texture_cache.has(key):
		var cached: Dictionary = texture_cache[key]
		var reused := StandardMaterial3D.new()
		reused.albedo_color = Color.WHITE
		reused.albedo_texture = cached["albedo"]
		reused.roughness = 0.96
		reused.roughness_texture = cached["roughness"]
		reused.normal_enabled = true
		reused.normal_texture = cached["normal"]
		reused.normal_scale = 1.15
		reused.uv1_scale = Vector3(2.8, 2.8, 2.8)
		return reused

	const TEX_SIZE := 192
	var albedo_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var roughness_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var height_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var broad := FastNoiseLite.new()
	broad.seed = 18421
	broad.frequency = 0.026
	broad.fractal_octaves = 4
	broad.fractal_gain = 0.58
	var aggregate := FastNoiseLite.new()
	aggregate.seed = 7291
	aggregate.frequency = 0.19
	aggregate.fractal_octaves = 2
	var crack := FastNoiseLite.new()
	crack.seed = 9027
	crack.frequency = 0.047
	crack.fractal_octaves = 3
	var damp := FastNoiseLite.new()
	damp.seed = 441
	damp.frequency = 0.014
	damp.fractal_octaves = 2
	for y in range(TEX_SIZE):
		for x in range(TEX_SIZE):
			var large_variation := broad.get_noise_2d(float(x), float(y))
			var grain := aggregate.get_noise_2d(float(x), float(y))
			var fracture := absf(crack.get_noise_2d(float(x) + 31.0, float(y) - 17.0))
			var damp_stain := damp.get_noise_2d(float(x) * 0.55, float(y) * 1.6)
			var brightness := 0.76 + large_variation * 0.20 + grain * 0.075
			var pixel := tint * brightness
			pixel = pixel.lerp(Color(0.105, 0.115, 0.105), maxf(0.0, damp_stain - 0.34) * 0.30)
			pixel = pixel.lerp(Color(0.39, 0.31, 0.23), maxf(0.0, large_variation - 0.38) * 0.20)
			var depth := 0.0
			if fracture < 0.014:
				pixel = pixel.darkened(0.62)
				depth = 0.30
			elif fracture < 0.027:
				pixel = pixel.darkened(0.28)
				depth = 0.14
			if grain < -0.66:
				pixel = pixel.darkened(0.20)
			elif grain > 0.70:
				pixel = pixel.lightened(0.12)
			albedo_image.set_pixel(x, y, Color(pixel.r, pixel.g, pixel.b, 1.0))
			var rough := clampf(0.91 + absf(grain) * 0.08 + depth, 0.65, 1.0)
			roughness_image.set_pixel(x, y, Color(rough, rough, rough, 1.0))
			var height := clampf(0.52 + large_variation * 0.12 + grain * 0.09 - depth, 0.0, 1.0)
			height_image.set_pixel(x, y, Color(height, height, height, 1.0))
	height_image.bump_map_to_normal_map(3.2)
	var maps := {
		"albedo": ImageTexture.create_from_image(albedo_image),
		"roughness": ImageTexture.create_from_image(roughness_image),
		"normal": ImageTexture.create_from_image(height_image)
	}
	texture_cache[key] = maps
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color.WHITE
	concrete.albedo_texture = maps["albedo"]
	concrete.metallic = 0.02
	concrete.roughness = 0.96
	concrete.roughness_texture = maps["roughness"]
	concrete.normal_enabled = true
	concrete.normal_texture = maps["normal"]
	concrete.normal_scale = 1.15
	concrete.uv1_scale = Vector3(2.8, 2.8, 2.8)
	return concrete

func _surface_material(tint: Color, roughness: float) -> StandardMaterial3D:
	var maps := _get_weathered_maps(tint)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.albedo_texture = maps["albedo"]
	material.roughness = roughness
	material.roughness_texture = maps["roughness"]
	material.normal_enabled = true
	material.normal_texture = maps["normal"]
	material.normal_scale = 0.65
	material.uv1_scale = Vector3(5.0, 5.0, 5.0)
	return material

func _get_weathered_maps(tint: Color) -> Dictionary:
	var key := "%d_%d_%d" % [roundi(tint.r * 255.0), roundi(tint.g * 255.0), roundi(tint.b * 255.0)]
	if texture_cache.has(key):
		return texture_cache[key]
	const TEX_SIZE := 192
	var albedo_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var roughness_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var height_image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var broad_noise := FastNoiseLite.new()
	broad_noise.seed = 741
	broad_noise.frequency = 0.025
	broad_noise.fractal_octaves = 4
	broad_noise.fractal_gain = 0.58
	var fine_noise := FastNoiseLite.new()
	fine_noise.seed = 1984
	fine_noise.frequency = 0.12
	fine_noise.fractal_octaves = 2
	var crack_noise := FastNoiseLite.new()
	crack_noise.seed = 5521
	crack_noise.frequency = 0.052
	crack_noise.fractal_octaves = 3
	for y in range(TEX_SIZE):
		for x in range(TEX_SIZE):
			var broad := broad_noise.get_noise_2d(float(x), float(y))
			var fine := fine_noise.get_noise_2d(float(x), float(y))
			var crack := absf(crack_noise.get_noise_2d(float(x) + 91.0, float(y) - 37.0))
			var brightness := 0.78 + broad * 0.19 + fine * 0.075
			var pixel := tint * brightness
			var stain := maxf(0.0, broad - 0.28) * 0.22
			pixel = pixel.lerp(Color(0.37, 0.25, 0.15), stain)
			var fracture := 0.0
			if crack < 0.022:
				pixel = pixel.darkened(0.58)
				fracture = 0.24
			elif crack < 0.045:
				pixel = pixel.darkened(0.22)
				fracture = 0.10
			if fine < -0.62:
				pixel = pixel.darkened(0.18)
			elif fine > 0.68:
				pixel = pixel.lightened(0.10)
			albedo_image.set_pixel(x, y, Color(pixel.r, pixel.g, pixel.b, 1.0))
			var rough := clampf(0.88 + fine * 0.09 + fracture, 0.55, 1.0)
			roughness_image.set_pixel(x, y, Color(rough, rough, rough, 1.0))
			var height := clampf(0.52 + broad * 0.18 + fine * 0.10 - fracture, 0.0, 1.0)
			height_image.set_pixel(x, y, Color(height, height, height, 1.0))
	height_image.bump_map_to_normal_map(2.2)
	var maps := {
		"albedo": ImageTexture.create_from_image(albedo_image),
		"roughness": ImageTexture.create_from_image(roughness_image),
		"normal": ImageTexture.create_from_image(height_image)
	}
	texture_cache[key] = maps
	return maps

func _prop_box(label: String, pos: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.material_override = _surface_material(tint, 0.92)
	part.position = pos
	add_child(part)
	return part

func _prop_rock(pos: Vector3, size: float, height_scale: float) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 1.35 * height_scale
	rock.mesh = mesh
	rock.material_override = _surface_material(Color(0.30, 0.29, 0.26), 1.0)
	rock.position = pos + Vector3(0, size * 0.34, 0)
	rock.scale = Vector3(1.25, 0.72, 0.9)
	add_child(rock)

func _build_ruined_house(origin: Vector3, style: int) -> void:
	# Each ruin is assembled from separate architectural pieces, not one solid block.
	var wall := Color(0.34, 0.31, 0.26) if style == 0 else Color(0.28, 0.29, 0.27)
	var trim := Color(0.19, 0.20, 0.19)
	var concrete := Color(0.23, 0.25, 0.24)
	var interior := Color(0.20, 0.21, 0.20)

	# Raised foundation and a broken, walkable concrete floor.
	_make_box("Ruin foundation", origin + Vector3(0, 0.10, 0), Vector3(13.4, 0.20, 10.4), Color(0.20, 0.21, 0.20))
	_make_box("Ruin interior floor", origin + Vector3(0, 0.23, 0), Vector3(12.9, 0.12, 9.9), concrete)

	# Rear wall: a broad window opening is framed by separate masonry sections.
	_make_box("Rear wall left pier", origin + Vector3(-4.75, 2.0, -4.85), Vector3(3.1, 4.0, 0.42), wall)
	_make_box("Rear wall right pier", origin + Vector3(4.75, 2.0, -4.85), Vector3(3.1, 4.0, 0.42), wall)
	_make_box("Rear window sill", origin + Vector3(0, 1.0, -4.85), Vector3(6.4, 0.28, 0.42), trim)
	_make_box("Rear window lintel", origin + Vector3(0, 3.25, -4.85), Vector3(6.4, 1.5, 0.42), wall)
	_make_box("Rear window divider", origin + Vector3(0, 2.1, -4.85), Vector3(0.16, 2.2, 0.48), trim)

	# Side walls use low window openings and broken upper sections.
	_make_box("Left wall front section", origin + Vector3(-6.35, 1.45, 2.75), Vector3(0.42, 2.9, 4.2), wall)
	_make_box("Left wall rear section", origin + Vector3(-6.35, 2.0, -3.0), Vector3(0.42, 4.0, 3.4), wall)
	_make_box("Left wall window sill", origin + Vector3(-6.35, 1.05, -0.1), Vector3(0.42, 0.25, 2.8), trim)
	_make_box("Left wall window lintel", origin + Vector3(-6.35, 3.0, -0.1), Vector3(0.42, 1.8, 2.8), wall)
	_make_box("Left wall window jamb", origin + Vector3(-6.35, 2.0, -1.45), Vector3(0.48, 2.0, 0.16), trim)
	_make_box("Right wall front pier", origin + Vector3(6.35, 1.5, 2.7), Vector3(0.42, 3.0, 4.3), wall)
	_make_box("Right wall rear pier", origin + Vector3(6.35, 1.8, -3.4), Vector3(0.42, 3.6, 2.8), wall)
	_make_box("Right wall broken upper beam", origin + Vector3(6.35, 3.55, -0.25), Vector3(0.48, 0.35, 3.0), trim)

	# Front elevation: real doorway with jambs and a lintel, plus a separate window.
	_make_box("Front left wall", origin + Vector3(-4.9, 1.8, 4.85), Vector3(2.8, 3.6, 0.42), wall)
	_make_box("Front right wall", origin + Vector3(4.9, 1.8, 4.85), Vector3(2.8, 3.6, 0.42), wall)
	_make_box("Front door lintel", origin + Vector3(0, 3.25, 4.85), Vector3(6.8, 0.7, 0.42), wall)
	_make_box("Door left frame", origin + Vector3(-1.65, 1.45, 4.58), Vector3(0.16, 2.9, 0.16), trim)
	_make_box("Door right frame", origin + Vector3(1.65, 1.45, 4.58), Vector3(0.16, 2.9, 0.16), trim)
	_make_box("Front window sill", origin + Vector3(4.9, 1.05, 4.58), Vector3(2.2, 0.2, 0.2), trim)
	_make_box("Front window lintel", origin + Vector3(4.9, 2.75, 4.58), Vector3(2.2, 0.2, 0.2), trim)

	# Interior partition and doorway make the room feel like a damaged house layout.
	_make_box("Interior partition", origin + Vector3(-1.0, 1.45, -1.7), Vector3(0.22, 2.9, 4.8), interior)
	_make_box("Partition doorway lintel", origin + Vector3(-1.0, 2.85, 0.8), Vector3(0.3, 0.2, 1.5), trim)
	_prop_box("Interior door remnant", origin + Vector3(-1.0, 1.05, 2.0), Vector3(0.08, 2.1, 1.0), Color(0.19, 0.13, 0.08))

	# Partial roof: two offset slabs leave a large collapsed section open to the sky.
	var roof_a := _prop_box("Remaining roof slab", origin + Vector3(-3.8, 4.05, -2.9), Vector3(5.0, 0.24, 4.0), concrete)
	roof_a.rotation.z = deg_to_rad(-3.0)
	var roof_b := _prop_box("Broken roof slab", origin + Vector3(2.6, 3.85, -3.7), Vector3(4.4, 0.22, 2.6), wall)
	roof_b.rotation = Vector3(deg_to_rad(2.0), deg_to_rad(8.0), deg_to_rad(7.0))
	var beam := _prop_box("Collapsed roof beam", origin + Vector3(1.5, 2.8, -0.7), Vector3(0.24, 0.24, 7.2), Color(0.20, 0.15, 0.10))
	beam.rotation.x = deg_to_rad(8.0)
	beam.rotation.z = deg_to_rad(13.0)
	_prop_box("Exposed roof joist", origin + Vector3(-4.6, 3.65, 0.0), Vector3(0.18, 0.18, 7.0), Color(0.19, 0.14, 0.10))

	# Exterior trim, steps, broken masonry and exposed reinforcement.
	_prop_box("Front concrete step", origin + Vector3(0, 0.20, 5.55), Vector3(3.8, 0.22, 1.0), concrete)
	_prop_box("Corner trim left", origin + Vector3(-6.58, 2.0, 4.4), Vector3(0.12, 4.0, 0.8), trim)
	_prop_box("Corner trim right", origin + Vector3(6.58, 1.7, 4.5), Vector3(0.12, 3.4, 0.8), trim)
	var rubble_a := _prop_box("Ruin masonry chunk", origin + Vector3(-5.4, 0.28, 5.7), Vector3(1.8, 0.42, 1.1), Color(0.31, 0.29, 0.25))
	rubble_a.rotation = Vector3(0.08, 0.34, 0.19)
	var rubble_b := _prop_box("Ruin masonry chunk", origin + Vector3(5.8, 0.22, -3.8), Vector3(1.3, 0.34, 0.8), concrete)
	rubble_b.rotation = Vector3(-0.12, 0.7, -0.16)
	var rubble_c := _prop_box("Ruin fallen slab", origin + Vector3(2.6, 0.18, 5.5), Vector3(2.2, 0.28, 0.9), wall)
	rubble_c.rotation = Vector3(0.04, -0.28, 0.11)
	for i in range(3):
		var rebar := _prop_box("Exposed rusted rebar", origin + Vector3(-4.8 + float(i) * 0.24, 0.66, 5.7), Vector3(0.045, 0.85, 0.045), Color(0.25, 0.12, 0.075))
		rebar.rotation.z = deg_to_rad(24.0 + float(i) * 8.0)

func _build_wrecked_car(origin: Vector3, angle: float) -> void:
	var car := Node3D.new()
	car.name = "Abandoned wrecked car"
	car.position = origin
	car.rotation.y = angle
	add_child(car)
	_add_car_part(car, "Rusty chassis", Vector3(0, 0.72, 0), Vector3(2.1, 0.72, 4.0), Color(0.25, 0.18, 0.13))
	_add_car_part(car, "Crushed cabin", Vector3(0, 1.35, -0.15), Vector3(1.75, 0.72, 1.9), Color(0.17, 0.19, 0.18))
	_add_car_part(car, "Hood", Vector3(0, 1.0, -1.45), Vector3(1.9, 0.18, 1.0), Color(0.29, 0.22, 0.15))
	_add_car_part(car, "Broken windshield", Vector3(0, 1.72, -0.95), Vector3(1.45, 0.035, 0.72), Color(0.10, 0.15, 0.15))
	for x in [-1.0, 1.0]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.material_override = _surface_material(Color(0.045, 0.05, 0.05), 1.0)
			wheel.position = Vector3(x, 0.38, z)
			wheel.rotation.z = deg_to_rad(90)
			car.add_child(wheel)

func _add_car_part(parent: Node3D, label: String, pos: Vector3, size: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = _surface_material(tint, 0.88)
	part.position = pos
	parent.add_child(part)

func _build_barricade(origin: Vector3, angle: float) -> void:
	var barrier := Node3D.new()
	barrier.position = origin
	barrier.rotation.y = angle
	add_child(barrier)
	_add_car_part(barrier, "Concrete road barrier", Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 0.7), Color(0.34, 0.32, 0.27))
	for x in [-0.9, 0.0, 0.9]:
		_add_car_part(barrier, "Warning stripe", Vector3(x, 0.47, -0.36), Vector3(0.28, 0.72, 0.035), Color(0.78, 0.49, 0.12))

func _build_dead_tree(origin: Vector3, scale_factor: float) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12 * scale_factor
	trunk_mesh.bottom_radius = 0.28 * scale_factor
	trunk_mesh.height = 3.2 * scale_factor
	trunk.mesh = trunk_mesh
	trunk.material_override = _surface_material(Color(0.18, 0.14, 0.10), 1.0)
	trunk.position = origin + Vector3(0, 1.6 * scale_factor, 0)
	trunk.rotation.z = 0.12
	add_child(trunk)
	for i in range(3):
		var branch := MeshInstance3D.new()
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.045 * scale_factor
		branch_mesh.bottom_radius = 0.11 * scale_factor
		branch_mesh.height = 1.65 * scale_factor
		branch.mesh = branch_mesh
		branch.material_override = trunk.material_override
		branch.position = origin + Vector3((float(i) - 1.0) * 0.52 * scale_factor, (2.0 + float(i) * 0.34) * scale_factor, 0)
		branch.rotation.z = deg_to_rad(-42.0 + float(i) * 38.0)
		add_child(branch)

func _build_power_pole(origin: Vector3) -> void:
	_prop_box("Power pole", origin + Vector3(0, 3.0, 0), Vector3(0.22, 6.0, 0.22), Color(0.19, 0.16, 0.12))
	_prop_box("Power crossbar", origin + Vector3(0, 5.6, 0), Vector3(2.0, 0.16, 0.16), Color(0.18, 0.17, 0.14))
	for x in [-0.7, 0.0, 0.7]:
		_prop_box("Power insulator", origin + Vector3(x, 5.85, 0), Vector3(0.16, 0.35, 0.16), Color(0.25, 0.27, 0.24))


func _make_box(label: String, pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var lower_label := label.to_lower()
	if lower_label.contains("bunker") or lower_label.contains("stairwell") or lower_label.contains("entrance"):
		mesh_instance.material_override = _make_bunker_concrete_material(tint)
	else:
		mesh_instance.material_override = _surface_material(tint, 0.96)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, -5.0, 3.5)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var title := Label.new()
	title.text = "WASTELAND SURVIVAL  |  BUNKER SAFE ZONE"
	title.position = Vector2(18, 12)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.9, 0.85, 0.72))
	layer.add_child(title)
	status_label = Label.new()
	status_label.position = Vector2(18, 42)
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(0.8, 0.9, 0.78))
	layer.add_child(status_label)
	inventory_label = Label.new()
	inventory_label.position = Vector2(18, 70)
	inventory_label.add_theme_font_size_override("font_size", 16)
	inventory_label.add_theme_color_override("font_color", Color(0.9, 0.84, 0.68))
	layer.add_child(inventory_label)
	var hint := Label.new()
	hint.text = "Find supplies. Keep hunger and thirst above zero."
	hint.position = Vector2(18, 100)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.72, 0.75, 0.72))
	layer.add_child(hint)
	update_survival_hud(100.0, 100.0, 100.0, 0, 0, 0, 12, 48)

func update_survival_hud(health: float, hunger: float, thirst: float, food: int, water: int, meds: int, ammo: int, reserve: int) -> void:
	if is_instance_valid(status_label):
		status_label.text = "HEALTH %d   HUNGER %d   THIRST %d" % [roundi(health), roundi(hunger), roundi(thirst)]
	if is_instance_valid(inventory_label):
		inventory_label.text = "PACK | Food: %d  Water: %d  Medkits: %d  Ammo: %d/%d" % [food, water, meds, ammo, reserve]

func _build_zombies() -> void:
	var player := get_node("Player")
	_spawn_zombie(Vector3(18, 0, 12), player)
	_spawn_zombie(Vector3(29, 0, -12), player)
	_spawn_zombie(Vector3(-22, 0, -18), player)

func _spawn_zombie(pos: Vector3, target: Node3D) -> void:
	var zombie := CharacterBody3D.new()
	zombie.name = "Wasteland Zombie"
	zombie.set_script(ZOMBIE_SCRIPT)
	zombie.position = pos
	zombie.set("target", target)
	add_child(zombie)

func _build_loot() -> void:
	_add_loot("Bottled Water", "water", Vector3(-3, -4.35, 1), Color(0.12, 0.48, 0.85))
	_add_loot("Canned Food", "food", Vector3(3, -4.35, -2), Color(0.68, 0.48, 0.18))
	_add_loot("Medical Kit", "med", Vector3(5, -4.35, 4), Color(0.72, 0.18, 0.16))
	_add_loot("Wasteland Water", "water", Vector3(20, 0.65, 18), Color(0.12, 0.48, 0.85))
	_add_loot("Wasteland Rations", "food", Vector3(25, 0.65, 15), Color(0.68, 0.48, 0.18))

func _add_loot(label: String, kind: String, pos: Vector3, tint: Color) -> void:
	var item := StaticBody3D.new()
	item.name = label
	item.position = pos
	item.add_to_group("loot")
	item.set_meta("loot_type", kind)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.55, 0.65, 0.55)
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.18
	material.roughness = 0.48
	mesh_instance.material_override = material
	item.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 0.7, 0.6)
	collision.shape = shape
	item.add_child(collision)
	add_child(item)
