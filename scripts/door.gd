extends Node3D

@export var open_angle := 95.0
@export var required_item := ""
@export var locked_message := "门锁住了。"
@export var is_exit := false

var is_open := false
var target_rotation := 0.0

func _ready() -> void:
	$Body.set_meta("interactable", self)

func _physics_process(delta: float) -> void:
	rotation_degrees.y = lerp(rotation_degrees.y, target_rotation, delta * 8.0)

func get_prompt(player) -> String:
	if required_item != "" and not player.has_item(required_item):
		return "E 检查门锁"
	return "E 关门" if is_open else "E 开门"

func interact(player) -> void:
	if required_item != "" and not player.has_item(required_item):
		var game_state := get_tree().root.find_child("GameState", true, false)
		if is_exit and game_state and game_state.has_method("try_finish_game"):
			game_state.try_finish_game()
		else:
			player.show_message(locked_message)
		return
	if is_exit:
		var game_state := get_tree().root.find_child("GameState", true, false)
		if game_state and game_state.has_method("try_finish_game"):
			if game_state.try_finish_game():
				is_open = true
				target_rotation = open_angle
				play_audio("play_door")
			return
	is_open = not is_open
	target_rotation = open_angle if is_open else 0.0
	play_audio("play_door")

func play_audio(method_name: String) -> void:
	var audio := get_tree().get_first_node_in_group("audio")
	if audio and audio.has_method(method_name):
		audio.call(method_name)
