extends Node3D

const PlayerScene := preload("res://scenes/player.tscn")
const DoorScene := preload("res://scenes/door.tscn")
const KeyScene := preload("res://scenes/key_item.tscn")
const EnemyScene := preload("res://scenes/enemy.tscn")
const UIScript := preload("res://scripts/ui.gd")
const FlickerLightScript := preload("res://scripts/flicker_light.gd")
const GameStateScript := preload("res://scripts/game_state.gd")
const AudioManagerScript := preload("res://scripts/audio_manager.gd")
const HorrorTriggerScript := preload("res://scripts/horror_trigger.gd")
const HidingSpotScript := preload("res://scripts/hiding_spot.gd")

var materials := {}
var game_state: Node
var audio_manager: Node
var exit_door: Node3D
var enemy: Node3D
var asset_materials := {}

func _ready() -> void:
	spawn_game_state()
	spawn_audio_manager()
	setup_world()
	build_level()
	spawn_player()
	spawn_ui()
	spawn_enemy()

func spawn_game_state() -> void:
	game_state = Node.new()
	game_state.name = "GameState"
	game_state.script = GameStateScript
	add_child(game_state)

func spawn_audio_manager() -> void:
	audio_manager = Node.new()
	audio_manager.name = "AudioManager"
	audio_manager.script = AudioManagerScript
	add_child(audio_manager)

func setup_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.005, 0.006, 0.008)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.035, 0.04, 0.048)
	environment.ambient_light_energy = 0.58
	environment.fog_enabled = true
	environment.fog_density = 0.028
	environment.fog_light_color = Color(0.07, 0.08, 0.09)
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

func build_level() -> void:
	materials["floor"] = make_material(Color(0.055, 0.062, 0.06))
	materials["wall"] = make_material(Color(0.085, 0.095, 0.092))
	materials["ceiling"] = make_material(Color(0.055, 0.06, 0.065))
	materials["metal"] = make_material(Color(0.22, 0.23, 0.24))
	materials["blood"] = make_material(Color(0.28, 0.02, 0.015))
	materials["wood"] = make_material(Color(0.2, 0.13, 0.08))
	materials["baseboard"] = make_material(Color(0.04, 0.045, 0.05))

	create_box("Floor", Vector3(0, -0.05, -8), Vector3(8, 0.1, 36), materials["floor"], true)
	create_box("Ceiling", Vector3(0, 3.05, -8), Vector3(8, 0.1, 36), materials["ceiling"], true)
	create_corridor_side_walls()
	create_box("BackWall", Vector3(0, 1.5, 10), Vector3(8, 3, 0.1), materials["wall"], true)
	create_box("ExitFrame", Vector3(-2.65, 1.5, -26), Vector3(2.7, 3, 0.1), materials["wall"], true)
	create_box("ExitFrame2", Vector3(2.65, 1.5, -26), Vector3(2.7, 3, 0.1), materials["wall"], true)
	create_box("ExitFrameTop", Vector3(0, 2.65, -26), Vector3(2.6, 0.8, 0.1), materials["wall"], true)

	create_rooms()
	create_modular_surfaces()
	create_baseboards()
	create_escape_boundaries()
	create_props()
	create_hiding_spots()
	create_lights()
	create_doors_and_items()
	create_horror_triggers()
	create_navigation()

func create_corridor_side_walls() -> void:
	create_box("LeftWallA", Vector3(-4.05, 1.5, 4.0), Vector3(0.1, 3, 12.0), materials["wall"], true)
	create_box("LeftWallB", Vector3(-4.05, 1.5, -13.5), Vector3(0.1, 3, 15.0), materials["wall"], true)
	create_box("LeftWallC", Vector3(-4.05, 1.5, -24.0), Vector3(0.1, 3, 4.0), materials["wall"], true)
	create_box("RightWallA", Vector3(4.05, 1.5, 1.0), Vector3(0.1, 3, 18.0), materials["wall"], true)
	create_box("RightWallB", Vector3(4.05, 1.5, -22.0), Vector3(0.1, 3, 8.0), materials["wall"], true)

func create_rooms() -> void:
	create_room("StorageRoom", Vector2(-7.8, -4.0), Vector2(7.4, 8.0), true)
	create_room("WardRoom", Vector2(7.8, -14.0), Vector2(7.4, 8.0), false)

func create_room(room_name: String, center: Vector2, size: Vector2, left_side: bool) -> void:
	var floor_position := Vector3(center.x, -0.04, center.y)
	create_box("%sFloor" % room_name, floor_position, Vector3(size.x, 0.08, size.y), materials["floor"], true)
	create_box("%sCeiling" % room_name, Vector3(center.x, 3.05, center.y), Vector3(size.x, 0.1, size.y), materials["ceiling"], true)

	var outer_x := center.x - size.x * 0.5 if left_side else center.x + size.x * 0.5
	create_box("%sOuterWall" % room_name, Vector3(outer_x, 1.5, center.y), Vector3(0.1, 3.0, size.y), materials["wall"], true)
	create_box("%sBackWallA" % room_name, Vector3(center.x, 1.5, center.y - size.y * 0.5), Vector3(size.x, 3.0, 0.1), materials["wall"], true)
	create_box("%sBackWallB" % room_name, Vector3(center.x, 1.5, center.y + size.y * 0.5), Vector3(size.x, 3.0, 0.1), materials["wall"], true)

	var doorway_x := -4.05 if left_side else 4.05
	var door_z := center.y
	create_box("%sInnerWallA" % room_name, Vector3(doorway_x, 1.5, center.y - size.y * 0.375), Vector3(0.1, 3.0, size.y * 0.25), materials["wall"], true)
	create_box("%sInnerWallB" % room_name, Vector3(doorway_x, 1.5, center.y + size.y * 0.375), Vector3(0.1, 3.0, size.y * 0.25), materials["wall"], true)
	create_box("%sDoorFrameTop" % room_name, Vector3(doorway_x, 2.65, door_z), Vector3(0.1, 0.7, 2.0), materials["wall"], true)

func create_modular_surfaces() -> void:
	create_floor_grid("CorridorFloorTile", Vector2(0, -8), Vector2(7.8, 35.6))
	create_ceiling_grid("CorridorCeilingTile", Vector2(0, -8), Vector2(7.8, 35.6))
	create_wall_strip_z("LeftCorridorWallTileA", -3.99, -2.0, 10.0, 90)
	create_wall_strip_z("LeftCorridorWallTileB", -3.99, -21.0, -6.0, 90)
	create_wall_strip_z("LeftCorridorWallTileC", -3.99, -26.0, -22.0, 90)
	create_wall_strip_z("RightCorridorWallTileA", 3.99, -8.0, 10.0, -90)
	create_wall_strip_z("RightCorridorWallTileB", 3.99, -26.0, -18.0, -90)
	create_wall_strip_x("BackWallTile", -4.0, 4.0, 9.94, 180)
	create_wall_strip_x("ExitWallLeftTile", -4.0, -1.35, -25.94, 0)
	create_wall_strip_x("ExitWallRightTile", 1.35, 4.0, -25.94, 0)

	create_room_surfaces("StorageSurface", Vector2(-7.8, -4.0), Vector2(7.4, 8.0), true)
	create_room_surfaces("WardSurface", Vector2(7.8, -14.0), Vector2(7.4, 8.0), false)

func create_room_surfaces(prefix: String, center: Vector2, size: Vector2, left_side: bool) -> void:
	create_floor_grid("%sFloorTile" % prefix, center, size)
	create_ceiling_grid("%sCeilingTile" % prefix, center, size)

	var outer_x := center.x - size.x * 0.5 if left_side else center.x + size.x * 0.5
	var inner_x := -3.99 if left_side else 3.99
	var side_rotation := -90 if left_side else 90
	var inner_rotation := 90 if left_side else -90
	create_wall_strip_z("%sOuterWallTile" % prefix, outer_x, center.y - size.y * 0.5, center.y + size.y * 0.5, side_rotation)
	create_wall_strip_x("%sBackWallTileA" % prefix, center.x - size.x * 0.5, center.x + size.x * 0.5, center.y - size.y * 0.5, 0)
	create_wall_strip_x("%sBackWallTileB" % prefix, center.x - size.x * 0.5, center.x + size.x * 0.5, center.y + size.y * 0.5, 180)
	create_wall_strip_z("%sInnerWallTileA" % prefix, inner_x, center.y - size.y * 0.5, center.y - 1.05, inner_rotation)
	create_wall_strip_z("%sInnerWallTileB" % prefix, inner_x, center.y + 1.05, center.y + size.y * 0.5, inner_rotation)

func create_floor_grid(prefix: String, center: Vector2, size: Vector2) -> void:
	var columns := int(ceil(size.x / 2.0))
	var rows := int(ceil(size.y / 2.0))
	var start_x := center.x - columns + 1.0
	var start_z := center.y - rows + 1.0
	for x_index in range(columns):
		for z_index in range(rows):
			create_model_prop(
				"%s_%s_%s" % [prefix, x_index, z_index],
				"res://assets/external/modular_hospital/fbx/floor_tile_1.fbx",
				"floor_tile",
				Vector3(start_x + x_index * 2.0, -0.012, start_z + z_index * 2.0),
				Vector3.ZERO,
				Vector3.ONE * 1.01,
				false
			)

func create_ceiling_grid(prefix: String, center: Vector2, size: Vector2) -> void:
	var columns := int(ceil(size.x / 2.0))
	var rows := int(ceil(size.y / 2.0))
	var start_x := center.x - columns + 1.0
	var start_z := center.y - rows + 1.0
	for x_index in range(columns):
		for z_index in range(rows):
			create_model_prop(
				"%s_%s_%s" % [prefix, x_index, z_index],
				"res://assets/external/modular_hospital/fbx/ceiling_tile.fbx",
				"ceiling_tile",
				Vector3(start_x + x_index * 2.0, 2.98, start_z + z_index * 2.0),
				Vector3.ZERO,
				Vector3.ONE * 1.01,
				false
			)

func create_wall_strip_z(prefix: String, x: float, z_min: float, z_max: float, rotation_y: float) -> void:
	var count := int(ceil((z_max - z_min) / 2.0))
	for index in range(count):
		create_model_prop(
			"%s_%s" % [prefix, index],
			"res://assets/external/modular_hospital/fbx/tile_wall.fbx",
			"wall_tile",
			Vector3(x, 0.02, z_min + 1.0 + index * 2.0),
			Vector3(0, rotation_y, 0),
			Vector3.ONE * 1.01,
			false
		)

func create_wall_strip_x(prefix: String, x_min: float, x_max: float, z: float, rotation_y: float) -> void:
	var count := int(ceil((x_max - x_min) / 2.0))
	for index in range(count):
		create_model_prop(
			"%s_%s" % [prefix, index],
			"res://assets/external/modular_hospital/fbx/tile_wall.fbx",
			"wall_tile",
			Vector3(x_min + 1.0 + index * 2.0, 0.02, z),
			Vector3(0, rotation_y, 0),
			Vector3.ONE * 1.01,
			false
		)

func create_baseboards() -> void:
	create_box("LeftBaseboardA", Vector3(-3.98, 0.14, 4.0), Vector3(0.08, 0.28, 12.0), materials["baseboard"], false)
	create_box("LeftBaseboardB", Vector3(-3.98, 0.14, -13.5), Vector3(0.08, 0.28, 15.0), materials["baseboard"], false)
	create_box("LeftBaseboardC", Vector3(-3.98, 0.14, -24.0), Vector3(0.08, 0.28, 4.0), materials["baseboard"], false)
	create_box("RightBaseboardA", Vector3(3.98, 0.14, 1.0), Vector3(0.08, 0.28, 18.0), materials["baseboard"], false)
	create_box("RightBaseboardB", Vector3(3.98, 0.14, -22.0), Vector3(0.08, 0.28, 8.0), materials["baseboard"], false)
	create_box("BackBaseboard", Vector3(0, 0.14, 9.95), Vector3(7.8, 0.28, 0.08), materials["baseboard"], false)

	create_room_baseboards("StorageBaseboard", Vector2(-7.8, -4.0), Vector2(7.4, 8.0), true)
	create_room_baseboards("WardBaseboard", Vector2(7.8, -14.0), Vector2(7.4, 8.0), false)

func create_room_baseboards(prefix: String, center: Vector2, size: Vector2, left_side: bool) -> void:
	var outer_x := center.x - size.x * 0.5 if left_side else center.x + size.x * 0.5
	var inner_x := -4.0 if left_side else 4.0
	create_box("%sOuter" % prefix, Vector3(outer_x, 0.14, center.y), Vector3(0.08, 0.28, size.y), materials["baseboard"], false)
	create_box("%sBackA" % prefix, Vector3(center.x, 0.14, center.y - size.y * 0.5), Vector3(size.x, 0.28, 0.08), materials["baseboard"], false)
	create_box("%sBackB" % prefix, Vector3(center.x, 0.14, center.y + size.y * 0.5), Vector3(size.x, 0.28, 0.08), materials["baseboard"], false)
	create_box("%sInnerA" % prefix, Vector3(inner_x, 0.14, center.y - size.y * 0.375), Vector3(0.08, 0.28, size.y * 0.25), materials["baseboard"], false)
	create_box("%sInnerB" % prefix, Vector3(inner_x, 0.14, center.y + size.y * 0.375), Vector3(0.08, 0.28, size.y * 0.25), materials["baseboard"], false)

func create_escape_boundaries() -> void:
	create_invisible_collision_box("InvisibleRoof", Vector3(0, 3.45, -8), Vector3(28, 0.35, 38))
	create_invisible_collision_box("InvisibleWestBoundary", Vector3(-12.0, 2.0, -8), Vector3(0.5, 4.0, 38))
	create_invisible_collision_box("InvisibleEastBoundary", Vector3(12.0, 2.0, -8), Vector3(0.5, 4.0, 38))
	create_invisible_collision_box("InvisibleNorthBoundary", Vector3(0, 2.0, 10.4), Vector3(28, 4.0, 0.5))
	create_invisible_collision_box("InvisibleSouthBoundary", Vector3(0, 2.0, -26.8), Vector3(28, 4.0, 0.5))

func create_props() -> void:
	create_box("HideLockerA", Vector3(-3.45, 1.05, 6.7), Vector3(0.8, 2.1, 0.9), materials["metal"], true)
	for i in range(5):
		var cabinet_z := 5 - i * 4.5
		create_collision_box("Cabinet%sCollision" % i, Vector3(-3.35, 0.65, cabinet_z), Vector3(0.95, 1.3, 1.25))
		create_model_prop(
			"Cabinet%s" % i,
			"res://assets/external/modular_hospital/fbx/cabinet_2.fbx",
			"chairs_table",
			Vector3(-3.35, 0.0, cabinet_z),
			Vector3(0, 90, 0),
			Vector3.ONE * 1.05
		)
	for i in range(4):
		var bed_z := 4 - i * 5.0
		create_collision_box("Bed%sCollision" % i, Vector3(2.8, 0.45, bed_z), Vector3(2.1, 0.9, 1.15))
		create_model_prop(
			"Bed%s" % i,
			"res://assets/external/modular_hospital/fbx/bed.fbx",
			"bed",
			Vector3(2.8, 0.0, bed_z),
			Vector3(0, 90, 0),
			Vector3.ONE * 0.72
		)
	create_collision_box("StorageTableCollision", Vector3(-8.7, 0.55, -6.2), Vector3(1.85, 1.1, 1.05))
	create_model_prop("StorageTable", "res://assets/external/modular_hospital/fbx/table.fbx", "chairs_table", Vector3(-8.7, 0.0, -6.2), Vector3.ZERO, Vector3.ONE * 1.05)
	create_model_prop("StorageChair", "res://assets/external/modular_hospital/fbx/chair.fbx", "chairs_table", Vector3(-7.6, 0.0, -5.8), Vector3(0, -35, 0), Vector3.ONE * 1.05)
	create_model_prop("StorageMagazine", "res://assets/external/modular_hospital/fbx/Magazine1.fbx", "magazine", Vector3(-8.35, 1.16, -6.0), Vector3(0, 25, 0), Vector3.ONE * 0.95, false)
	create_model_prop("StorageTools", "res://assets/external/cgtrader_hospital/Hospital/Tools/Tools.fbx", "cg_tools", Vector3(-9.05, 1.08, -6.3), Vector3(0, -15, 0), Vector3.ONE * 0.42, false)
	create_collision_box("StorageShelfCollision", Vector3(-10.8, 1.05, -2.6), Vector3(0.5, 2.1, 2.6))
	create_model_prop("StorageShelf", "res://assets/external/modular_hospital/fbx/cabinet_1.fbx", "chairs_table", Vector3(-10.8, 0.0, -2.6), Vector3(0, 90, 0), Vector3.ONE * 1.15)
	create_collision_box("WardBedACollision", Vector3(7.5, 0.45, -16.2), Vector3(2.2, 0.9, 1.15))
	create_model_prop("WardBedA", "res://assets/external/modular_hospital/fbx/bed.fbx", "bed", Vector3(7.5, 0.0, -16.2), Vector3(0, 90, 0), Vector3.ONE * 0.76)
	create_model_prop("WardNightstandA", "res://assets/external/cgtrader_hospital/Hospital/nightstand/nightstand.fbx", "cg_nightstand", Vector3(6.1, 0.0, -15.35), Vector3(0, 15, 0), Vector3.ONE * 0.38)
	create_collision_box("WardBedBCollision", Vector3(9.8, 0.45, -12.0), Vector3(2.2, 0.9, 1.15))
	create_model_prop("WardBedB", "res://assets/external/modular_hospital/fbx/bed.fbx", "bed", Vector3(9.8, 0.0, -12.0), Vector3(0, -90, 0), Vector3.ONE * 0.76)
	create_model_prop("WardNightstandB", "res://assets/external/cgtrader_hospital/Hospital/nightstand/nightstand.fbx", "cg_nightstand", Vector3(8.55, 0.0, -11.0), Vector3(0, -25, 0), Vector3.ONE * 0.38)
	create_collision_box("WheelChairCollision", Vector3(5.4, 0.55, -15.5), Vector3(1.2, 1.1, 1.0))
	create_model_prop("WheelChair", "res://assets/external/modular_hospital/fbx/wheel_chair.fbx", "wheel_chair", Vector3(5.4, 0.0, -15.5), Vector3(0, 45, 0), Vector3.ONE * 0.9)
	create_model_prop("WardIvPole", "res://assets/external/modular_hospital/fbx/IV_Bag_holder.fbx", "iv_pole", Vector3(6.25, 0.0, -16.9), Vector3.ZERO, Vector3.ONE * 1.05)
	create_model_prop("WardIvBag", "res://assets/external/modular_hospital/fbx/IV_Bag.fbx", "iv_bag", Vector3(6.25, 1.55, -16.9), Vector3.ZERO, Vector3.ONE * 1.05, false)
	create_box("BloodTrail", Vector3(0.6, 0.01, -10), Vector3(0.55, 0.025, 4.5), materials["blood"], false)
	create_model_prop("ExitSign", "res://assets/external/modular_hospital/fbx/Exit_sign.fbx", "exit_sign", Vector3(0, 2.16, -25.82), Vector3(0, 180, 0), Vector3.ONE * 0.75, false)

func create_hiding_spots() -> void:
	create_hiding_spot("LockerHideSpot", Vector3(-2.75, 0.05, 6.7), Vector3(1.0, 1.8, 1.2), Vector3.ZERO, Vector3(0.65, 0, 0), "铁柜")
	create_hiding_spot("WardBedHideSpot", Vector3(2.0, 0.05, 4.0), Vector3(1.2, 1.0, 1.4), Vector3.ZERO, Vector3(-0.85, 0, 0), "病床旁")
	create_hiding_spot("StorageShelfHideSpot", Vector3(-9.9, 0.05, -2.4), Vector3(1.3, 1.6, 1.8), Vector3.ZERO, Vector3(0.9, 0, 0), "货架后")

func create_hiding_spot(
	spot_name: String,
	position: Vector3,
	size: Vector3,
	hide_offset: Vector3,
	exit_offset: Vector3,
	display_name: String
) -> void:
	var spot := Node3D.new()
	spot.name = spot_name
	spot.position = position
	spot.script = HidingSpotScript
	spot.hide_offset = hide_offset
	spot.exit_offset = exit_offset
	spot.display_name = display_name

	var area := Area3D.new()
	area.name = "InteractArea"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	area.add_child(collision)
	spot.add_child(area)
	add_child(spot)

func create_lights() -> void:
	for z in [6, 0, -6, -12, -18, -24]:
		create_model_prop("CeilingLightModel%s" % z, "res://assets/external/modular_hospital/fbx/ceiling_light.fbx", "ceiling_light", Vector3(0, 2.92, z), Vector3.ZERO, Vector3.ONE * 0.75, false)
		create_hospital_light("CorridorLight%s" % z, Vector3(0, 2.7, z), 9.5, 1.55, Color(0.72, 0.82, 1.0))

	create_model_prop("StorageCeilingLightModel", "res://assets/external/modular_hospital/fbx/ceiling_light.fbx", "ceiling_light", Vector3(-7.8, 2.92, -4.0), Vector3.ZERO, Vector3.ONE * 0.75, false)
	create_hospital_light("StorageRoomLight", Vector3(-7.8, 2.65, -4.0), 7.0, 1.7, Color(0.95, 0.82, 0.58))
	create_model_prop("WardCeilingLightModel", "res://assets/external/modular_hospital/fbx/ceiling_light.fbx", "ceiling_light", Vector3(7.8, 2.92, -14.0), Vector3.ZERO, Vector3.ONE * 0.75, false)
	create_hospital_light("WardRoomLight", Vector3(7.8, 2.65, -14.0), 7.5, 1.9, Color(0.75, 0.84, 1.0))

func create_hospital_light(light_name: String, position: Vector3, omni_range: float, energy: float, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = position
	light.omni_range = omni_range
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = true
	light.script = FlickerLightScript
	add_child(light)
	game_state.register_horror_light(light)
	return light

func create_doors_and_items() -> void:
	var side_door := DoorScene.instantiate()
	side_door.position = Vector3(-4.0, 0, -4)
	side_door.rotation_degrees.y = 90
	add_child(side_door)

	var ward_door := DoorScene.instantiate()
	ward_door.position = Vector3(4.0, 0, -14)
	ward_door.rotation_degrees.y = -90
	add_child(ward_door)

	exit_door = DoorScene.instantiate()
	exit_door.position = Vector3(-0.5, 0, -26)
	exit_door.required_item = "exit_key"
	exit_door.locked_message = "门被旧锁链缠住了，需要钥匙。"
	exit_door.is_exit = true
	add_child(exit_door)

	var key := KeyScene.instantiate()
	key.position = Vector3(-8.7, 0.85, -6.2)
	key.item_id = "exit_key"
	key.display_name = "出口钥匙"
	add_child(key)
	game_state.register_key_position(key.position)

func spawn_player() -> void:
	var player := PlayerScene.instantiate()
	player.position = Vector3(0, 0.05, 7)
	player.add_to_group("player")
	add_child(player)
	game_state.register_player(player)

func spawn_enemy() -> void:
	enemy = EnemyScene.instantiate()
	enemy.position = Vector3(0, 0.05, -21)
	add_child(enemy)
	game_state.register_enemy(enemy)

func spawn_ui() -> void:
	var ui := CanvasLayer.new()
	ui.script = UIScript
	add_child(ui)
	game_state.register_ui(ui)

func create_horror_triggers() -> void:
	create_trigger("first_noise", Vector3(0, 1.0, -2.5), Vector3(7.2, 2.0, 0.6), "右侧病房里有什么东西撞到了柜子。")
	create_trigger("far_shadow", Vector3(0, 1.0, -13.5), Vector3(7.2, 2.0, 0.6), "手电筒照到尽头时，一个黑影缩回了门后。")
	create_trigger("storage_breath", Vector3(-7.8, 1.0, -4.0), Vector3(5.6, 2.0, 4.2), "你听见货架后面有很轻的呼吸声。")

func create_navigation() -> void:
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"

	var nav_mesh := NavigationMesh.new()
	var vertices := PackedVector3Array()
	var polygons: Array[PackedInt32Array] = []

	add_navigation_rect(vertices, polygons, -3.55, 3.55, -25.3, -14.9)
	add_navigation_rect(vertices, polygons, -3.55, 3.55, -14.9, -13.1)
	add_navigation_rect(vertices, polygons, -3.55, 3.55, -13.1, -4.9)
	add_navigation_rect(vertices, polygons, -3.55, 3.55, -4.9, -3.1)
	add_navigation_rect(vertices, polygons, -3.55, 3.55, -3.1, 9.3)

	add_navigation_rect(vertices, polygons, -4.35, -3.55, -4.9, -3.1)
	add_navigation_rect(vertices, polygons, -11.05, -4.35, -7.55, -4.9)
	add_navigation_rect(vertices, polygons, -11.05, -4.35, -4.9, -3.1)
	add_navigation_rect(vertices, polygons, -11.05, -4.35, -3.1, -0.45)

	add_navigation_rect(vertices, polygons, 3.55, 4.35, -14.9, -13.1)
	add_navigation_rect(vertices, polygons, 4.35, 11.05, -17.55, -14.9)
	add_navigation_rect(vertices, polygons, 4.35, 11.05, -14.9, -13.1)
	add_navigation_rect(vertices, polygons, 4.35, 11.05, -13.1, -10.45)

	nav_mesh.set_vertices(vertices)
	for polygon in polygons:
		nav_mesh.add_polygon(polygon)

	region.navigation_mesh = nav_mesh
	add_child(region)

func add_navigation_rect(
	vertices: PackedVector3Array,
	polygons: Array[PackedInt32Array],
	min_x: float,
	max_x: float,
	min_z: float,
	max_z: float
) -> void:
	var base_index := vertices.size()
	vertices.append(Vector3(min_x, 0.02, min_z))
	vertices.append(Vector3(min_x, 0.02, max_z))
	vertices.append(Vector3(max_x, 0.02, max_z))
	vertices.append(Vector3(max_x, 0.02, min_z))
	polygons.append(PackedInt32Array([base_index, base_index + 1, base_index + 2, base_index + 3]))

func create_trigger(trigger_id: String, position: Vector3, size: Vector3, message: String) -> Area3D:
	var trigger := Area3D.new()
	trigger.name = "Trigger_%s" % trigger_id
	trigger.position = position
	trigger.script = HorrorTriggerScript
	trigger.trigger_id = trigger_id
	trigger.message = message
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	trigger.add_child(collision)
	add_child(trigger)
	return trigger

func create_box(name: String, position: Vector3, size: Vector3, material: Material, collide := true) -> Node3D:
	var root: Node3D
	if collide:
		root = StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		root.add_child(collision)
	else:
		root = Node3D.new()
	root.name = name
	root.position = position

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.set_surface_override_material(0, material)
	root.add_child(mesh_instance)
	add_child(root)
	return root

func create_collision_box(name: String, position: Vector3, size: Vector3) -> StaticBody3D:
	var root := StaticBody3D.new()
	root.name = name
	root.position = position
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	root.add_child(collision)
	add_child(root)
	return root

func create_invisible_collision_box(name: String, position: Vector3, size: Vector3) -> StaticBody3D:
	return create_collision_box(name, position, size)

func create_model_prop(
	prop_name: String,
	scene_path: String,
	material_key: String,
	position: Vector3,
	rotation_degrees_value := Vector3.ZERO,
	scale_value := Vector3.ONE,
	snap_to_floor := true
) -> Node3D:
	var scene: PackedScene = load(scene_path)
	if scene == null:
		return Node3D.new()

	var model := scene.instantiate() as Node3D
	model.name = prop_name
	model.position = position
	model.rotation_degrees = rotation_degrees_value
	model.scale = scale_value
	apply_model_material(model, material_key)
	add_child(model)
	if snap_to_floor:
		snap_model_to_floor(model, position.y)
	return model

func snap_model_to_floor(model: Node3D, floor_y: float) -> void:
	var aabb := get_model_aabb(model)
	if aabb.size == Vector3.ZERO:
		return
	model.global_position.y += floor_y - aabb.position.y

func get_model_aabb(model: Node3D) -> AABB:
	var found := false
	var result := AABB()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var child_aabb := mesh_instance.global_transform * mesh_instance.mesh.get_aabb()
		if found:
			result = result.merge(child_aabb)
		else:
			result = child_aabb
			found = true
	return result

func apply_model_material(model: Node3D, material_key: String) -> void:
	var material := get_asset_material(material_key)
	if material == null:
		return
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			mesh_instance.set_surface_override_material(surface_index, material)

func get_asset_material(material_key: String) -> Material:
	if asset_materials.has(material_key):
		return asset_materials[material_key]

	var material: Material
	match material_key:
		"floor_tile":
			material = make_surface_pbr_material(
				"res://assets/external/modular_hospital/textures/Floors_1/Floors_1_BaseColor.png",
				"res://assets/external/modular_hospital/textures/Floors_1/Floors_1_Normal.png",
				"res://assets/external/modular_hospital/textures/Floors_1/Floors_1_Roughness.png",
				Color(0.16, 0.17, 0.16),
				0.08
			)
		"wall_tile":
			material = make_surface_pbr_material(
				"res://assets/external/modular_hospital/textures/Walls_1/Walls_1_BaseColor.png",
				"res://assets/external/modular_hospital/textures/Walls_1/Walls_1_Normal.png",
				"res://assets/external/modular_hospital/textures/Walls_1/Walls_1_Roughness.png",
				Color(0.14, 0.15, 0.145),
				0.14
			)
		"ceiling_tile":
			material = make_surface_pbr_material(
				"res://assets/external/modular_hospital/textures/ceiling_1/Ceiling_1_BaseColor.png",
				"res://assets/external/modular_hospital/textures/ceiling_1/Ceiling_1_Normal.png",
				"res://assets/external/modular_hospital/textures/ceiling_1/Ceiling_1_Roughness.png",
				Color(0.09, 0.095, 0.1),
				0.12
			)
		"bed":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/bed/Bed_BaseColor.png",
				"res://assets/external/modular_hospital/textures/bed/Bed_Normal.png",
				"res://assets/external/modular_hospital/textures/bed/Bed_Roughness.png",
				"res://assets/external/modular_hospital/textures/bed/Bed_Metallic.png",
				Color(0.68, 0.68, 0.62)
			)
		"chairs_table":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/Chairs_table_1/Chairs_tables_1_BaseColor.png",
				"res://assets/external/modular_hospital/textures/Chairs_table_1/Chairs_tables_1_Normal.png",
				"res://assets/external/modular_hospital/textures/Chairs_table_1/Chairs_tables_1_Roughness.png",
				"res://assets/external/modular_hospital/textures/Chairs_table_1/Chairs_tables_1_Metallic.png",
				Color(0.24, 0.22, 0.2)
			)
		"ceiling_light":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/Ceiling_light/Ceiling_light_BaseColor.png",
				"res://assets/external/modular_hospital/textures/Ceiling_light/Ceiling_light_Normal.png",
				"res://assets/external/modular_hospital/textures/Ceiling_light/Ceiling_light_Roughness.png",
				"res://assets/external/modular_hospital/textures/Ceiling_light/Ceiling_light_Metallic.png",
				Color(0.85, 0.86, 0.82)
			)
		"exit_sign":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/exit_sign/Exit_sign_Base_color.png",
				"res://assets/external/modular_hospital/textures/exit_sign/Exit_sign_Normal.png",
				"res://assets/external/modular_hospital/textures/exit_sign/Exit_sign_Roughness.png",
				"res://assets/external/modular_hospital/textures/exit_sign/Exit_sign_Metallic.png",
				Color(0.0, 0.35, 0.14)
			)
		"iv_bag":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/Iv_bag/IV_Bag_IV_pole_bag_BaseColor.png",
				"res://assets/external/modular_hospital/textures/Iv_bag/IV_Bag_IV_pole_bag_Normal.png",
				"res://assets/external/modular_hospital/textures/Iv_bag/IV_Bag_IV_pole_bag_Roughness.png",
				"res://assets/external/modular_hospital/textures/Iv_bag/IV_Bag_IV_pole_bag_Metallic.png",
				Color(0.8, 0.85, 0.82)
			)
		"iv_pole":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/Iv_pole/IV_pole_bag_Base_color.png",
				"res://assets/external/modular_hospital/textures/Iv_pole/IV_pole_bag_Normal.png",
				"res://assets/external/modular_hospital/textures/Iv_pole/IV_pole_bag_Roughness.png",
				"res://assets/external/modular_hospital/textures/Iv_pole/IV_pole_bag_Metallic.png",
				Color(0.6, 0.62, 0.63)
			)
		"magazine":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/Magazine/Magazine_Base_color.png",
				"res://assets/external/modular_hospital/textures/Magazine/Magazine_Normal.png",
				"res://assets/external/modular_hospital/textures/Magazine/Magazine_Roughness.png",
				"res://assets/external/modular_hospital/textures/Magazine/Magazine_Metallic.png",
				Color(0.5, 0.46, 0.4)
			)
		"wheel_chair":
			material = make_pbr_material(
				"res://assets/external/modular_hospital/textures/wheel_chair/Wheel_chair_BaseColor.png",
				"res://assets/external/modular_hospital/textures/wheel_chair/Wheel_chair_Normal.png",
				"res://assets/external/modular_hospital/textures/wheel_chair/Wheel_chair_Roughness.png",
				"res://assets/external/modular_hospital/textures/wheel_chair/Wheel_chair_Metallic.png",
				Color(0.18, 0.2, 0.22)
			)
		"cg_nightstand":
			material = make_pbr_material(
				"res://assets/external/cgtrader_hospital/Hospital/nightstand/nightstand_color.png",
				"res://assets/external/cgtrader_hospital/Hospital/nightstand/nightstand_nmap.png",
				"res://assets/external/cgtrader_hospital/Hospital/nightstand/nightstand_rough.png",
				"res://assets/external/cgtrader_hospital/Hospital/nightstand/nightstand_metalness.png",
				Color(0.28, 0.22, 0.17)
			)
		"cg_tools":
			material = make_pbr_material(
				"res://assets/external/cgtrader_hospital/Hospital/Tools/Tools_color.png",
				"res://assets/external/cgtrader_hospital/Hospital/Tools/Tools_nmap.png",
				"res://assets/external/cgtrader_hospital/Hospital/Tools/Tools_rough.png",
				"res://assets/external/cgtrader_hospital/Hospital/Tools/Tools_metalness.png",
				Color(0.42, 0.42, 0.4)
			)
		_:
			material = make_material(Color(0.4, 0.4, 0.4))

	asset_materials[material_key] = material
	return material

func make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material

func make_tiled_pbr_material(
	albedo_path: String,
	normal_path: String,
	roughness_path: String,
	fallback_color: Color,
	texture_scale: float,
	normal_scale: float
) -> StandardMaterial3D:
	var material := make_material(fallback_color)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_scale = Vector3(texture_scale, texture_scale, texture_scale)
	material.roughness = 0.96
	material.metallic = 0.0

	var albedo := load(albedo_path)
	if albedo is Texture2D:
		material.albedo_texture = albedo

	var normal := load(normal_path)
	if normal is Texture2D:
		material.normal_enabled = true
		material.normal_texture = normal
		material.normal_scale = normal_scale

	var roughness := load(roughness_path)
	if roughness is Texture2D:
		material.roughness_texture = roughness

	return material

func make_surface_pbr_material(
	albedo_path: String,
	normal_path: String,
	roughness_path: String,
	fallback_color: Color,
	normal_scale: float
) -> StandardMaterial3D:
	var material := make_material(fallback_color)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness = 0.94
	material.metallic = 0.0

	var albedo := load(albedo_path)
	if albedo is Texture2D:
		material.albedo_texture = albedo

	var normal := load(normal_path)
	if normal is Texture2D:
		material.normal_enabled = true
		material.normal_texture = normal
		material.normal_scale = normal_scale

	var roughness := load(roughness_path)
	if roughness is Texture2D:
		material.roughness_texture = roughness

	return material

func make_pbr_material(
	albedo_path: String,
	normal_path: String,
	roughness_path: String,
	metallic_path: String,
	fallback_color: Color
) -> StandardMaterial3D:
	var material := make_material(fallback_color)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var albedo := load(albedo_path)
	if albedo is Texture2D:
		material.albedo_texture = albedo

	var normal := load(normal_path)
	if normal is Texture2D:
		material.normal_enabled = true
		material.normal_texture = normal
		material.normal_scale = 0.45

	var roughness := load(roughness_path)
	if roughness is Texture2D:
		material.roughness_texture = roughness

	var metallic := load(metallic_path)
	if metallic is Texture2D:
		material.metallic = 0.55
		material.metallic_texture = metallic

	return material
