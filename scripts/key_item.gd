extends Area3D

@export var item_id := "exit_key"
@export var display_name := "旧钥匙"

func _ready() -> void:
	set_meta("interactable", self)

func _process(delta: float) -> void:
	rotate_y(delta * 1.8)

func get_prompt(_player) -> String:
	return "E 拾取%s" % display_name

func interact(player) -> void:
	player.add_item(item_id)
	player.show_message("获得：%s" % display_name)
	var game_state := get_tree().root.find_child("GameState", true, false)
	if game_state and game_state.has_method("collect_key"):
		game_state.collect_key()
	queue_free()
