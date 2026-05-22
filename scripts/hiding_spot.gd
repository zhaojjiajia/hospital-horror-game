extends Node3D

@export var display_name := "躲藏点"
@export var hide_offset := Vector3.ZERO
@export var exit_offset := Vector3.ZERO

var occupant: Node

func _ready() -> void:
	var area := get_node_or_null("InteractArea")
	if area:
		area.set_meta("interactable", self)

func get_prompt(player) -> String:
	if occupant == player:
		return "E 离开%s" % display_name
	if occupant != null:
		return "%s里已经没有空间了" % display_name
	return "E 躲进%s" % display_name

func interact(player) -> void:
	if occupant == player:
		leave(player)
		return
	if occupant != null:
		if player.has_method("show_message"):
			player.show_message("%s里已经没有空间了。" % display_name)
		return
	occupant = player
	if player.has_method("enter_hide_spot"):
		player.enter_hide_spot(self, global_position + hide_offset)

func leave(player) -> void:
	if occupant != player:
		return
	occupant = null
	if player.has_method("exit_hide_spot"):
		player.exit_hide_spot(global_position + exit_offset)

func clear_occupant(player) -> void:
	if occupant == player:
		occupant = null
