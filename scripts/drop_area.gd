extends Control

var move_item_scene := preload("res://scenes/move-queue-item.tscn")

func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var ok: bool = typeof(data) == TYPE_DICTIONARY and data.has("move")
	print("_can_drop_data called with data:", data, " ok=", ok)
	return ok

func _ready() -> void:
	# Ensure drop area receives mouse events
	mouse_filter = Control.MOUSE_FILTER_STOP

func _drop_data(at_position: Vector2, data: Variant) -> void:
	var move_res = data.get("move", null)
	if move_res == null:
		return
	# If the drag payload included the original node, remove it from its parent
	var src = data.get("source", null)
	if src != null and src is Node and src.get_parent() != null:
		src.get_parent().remove_child(src)
		src.queue_free()

	var item = move_item_scene.instantiate()
	if item.has_method("set_move"):
		item.set_move(move_res)
	else:
		item.move_res = move_res
	add_child(item)
	# ensure move visuals render above other UI
	if item is CanvasItem:
		item.z_index = 100
		var parent = item.get_parent()
		if parent != null:
			parent.move_child(item, parent.get_child_count() - 1)
	# center the item in this drop area
	# use absolute positioning: set anchors to top-left and place at (parent_size - item_size)/2
	item.anchor_left = 0
	item.anchor_right = 0
	item.anchor_top = 0
	item.anchor_bottom = 0

	var parent_size: Vector2 = get_size()
	var item_size: Vector2 = item.get_minimum_size()
	if item_size == Vector2.ZERO:
		item_size = Vector2(64, 64)
	item.position = (parent_size - item_size) * 0.5

	# Notify main scene that a move was played (useful so AI can respond)
	var main = get_tree().get_current_scene()
	if main != null and main.has_method("on_player_move_played"):
		main.on_player_move_played(move_res)
	# debug overlay removed
