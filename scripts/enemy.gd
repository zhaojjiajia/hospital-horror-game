extends CharacterBody3D

@export var patrol_speed := 1.2
@export var chase_speed := 4.2
@export var sight_distance := 16.0
@export var sight_fov_degrees := 82.0
@export var hearing_distance := 10.0
@export var attack_distance := 1.25
@export var lose_sight_time := 1.3
@export var investigate_wait_time := 2.2
@export var target_refresh_distance := 0.45

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

enum State { PATROL, INVESTIGATE, CHASE }

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var player: Node3D
var spawn_position := Vector3.ZERO
var patrol_points := [
	Vector3(0, 0, -23),
	Vector3(2.6, 0, -14),
	Vector3(-2.6, 0, -4),
	Vector3(0, 0, 4),
]
var patrol_index := 0
var active := false
var state := State.PATROL
var last_known_position := Vector3.ZERO
var lost_sight_timer := 0.0
var investigate_timer := 0.0
var navigation_target := Vector3.ZERO
var has_navigation_target := false

func _ready() -> void:
	spawn_position = global_position
	player = get_tree().get_first_node_in_group("player")
	nav_agent.path_desired_distance = 0.35
	nav_agent.target_desired_distance = 0.65
	nav_agent.radius = 0.42
	visible = false

func _physics_process(delta: float) -> void:
	if not active:
		velocity = Vector3.ZERO
		return
	if not is_on_floor():
		velocity.y -= gravity * delta

	if player == null:
		move_and_slide()
		return

	var distance := global_position.distance_to(player.global_position)
	if distance < attack_distance and not is_player_hidden() and player.has_method("kill"):
		player.kill()
		reset()
		return

	update_awareness(delta)

	match state:
		State.CHASE:
			var chase_target := player.global_position if lost_sight_timer <= 0.0 else last_known_position
			move_to(chase_target, chase_speed)
		State.INVESTIGATE:
			investigate(delta)
		_:
			patrol()

	move_and_slide()

func update_awareness(delta: float) -> void:
	if can_see_player():
		state = State.CHASE
		last_known_position = player.global_position
		lost_sight_timer = 0.0
		investigate_timer = 0.0
		return

	if state == State.CHASE:
		lost_sight_timer += delta
		if lost_sight_timer >= lose_sight_time:
			state = State.INVESTIGATE
			investigate_timer = 0.0

func move_to(target: Vector3, speed: float) -> void:
	var flat_target := Vector3(target.x, global_position.y, target.z)
	if not has_navigation_target or navigation_target.distance_to(flat_target) > target_refresh_distance:
		navigation_target = flat_target
		has_navigation_target = true
		nav_agent.target_position = flat_target

	var next_position := nav_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0
	if direction.length() < 0.08 and global_position.distance_to(flat_target) > nav_agent.target_desired_distance:
		direction = flat_target - global_position
		direction.y = 0
	if direction.length() < 0.08:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
		return
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	var look_position := next_position
	if global_position.distance_to(look_position) < 0.08:
		look_position = flat_target
	if global_position.distance_to(look_position) > 0.08:
		look_at(Vector3(look_position.x, global_position.y, look_position.z), Vector3.UP)

func patrol() -> void:
	var target: Vector3 = patrol_points[patrol_index]
	if global_position.distance_to(target) < 0.7:
		patrol_index = (patrol_index + 1) % patrol_points.size()
		target = patrol_points[patrol_index]
	move_to(target, patrol_speed)

func investigate(delta: float) -> void:
	if global_position.distance_to(last_known_position) > 0.8:
		move_to(last_known_position, patrol_speed * 1.45)
		return
	velocity.x = move_toward(velocity.x, 0.0, patrol_speed)
	velocity.z = move_toward(velocity.z, 0.0, patrol_speed)
	investigate_timer += delta
	if investigate_timer >= investigate_wait_time:
		state = State.PATROL
		investigate_timer = 0.0

func hear_noise(position: Vector3, strength: float) -> void:
	if not active or player == null or state == State.CHASE:
		return
	var distance := global_position.distance_to(position)
	if distance <= hearing_distance * clamp(strength, 0.0, 1.4):
		last_known_position = position
		state = State.INVESTIGATE
		investigate_timer = 0.0

func force_chase(position: Vector3) -> void:
	last_known_position = position
	state = State.CHASE
	lost_sight_timer = 0.0
	investigate_timer = 0.0

func can_see_player() -> bool:
	if player == null:
		return false
	if is_player_hidden():
		return false
	var from := global_position + Vector3.UP * 1.35
	var to: Vector3
	if player.has_method("get_eye_position"):
		to = player.get_eye_position()
	else:
		to = player.global_position + Vector3.UP * 1.3
	var to_player := to - from
	var distance := to_player.length()
	if distance > sight_distance:
		return false
	var forward := -global_transform.basis.z.normalized()
	var angle_cos := cos(deg_to_rad(sight_fov_degrees * 0.5))
	if forward.dot(to_player.normalized()) < angle_cos:
		return false

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return true
	return result.get("collider") == player

func is_player_hidden() -> bool:
	return player != null and player.has_method("is_hidden_from_enemy") and player.is_hidden_from_enemy()

func reset() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	active = false
	visible = false
	state = State.PATROL
	lost_sight_timer = 0.0
	investigate_timer = 0.0
	has_navigation_target = false

func set_active(value: bool) -> void:
	active = value
	visible = value
	if value:
		state = State.PATROL
		has_navigation_target = false

func teleport_to(position: Vector3) -> void:
	global_position = position
	spawn_position = position
	velocity = Vector3.ZERO
	has_navigation_target = false
