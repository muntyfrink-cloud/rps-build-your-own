extends Control
class_name Main

@onready var player_move_queue: Control = $ColorRect/HBoxContainer/playerside/inqueue
@onready var enemy_move_queue: Control = $ColorRect/HBoxContainer/enemyside/inqueue

@onready var player_score_area: HBoxContainer = $score/HBoxContainer/player_score
@onready var enemy_score_area: HBoxContainer = $score/HBoxContainer/enemy_score

@onready var ai_drop_area: Control = $ColorRect/HBoxContainer/enemyside/playarea/ColorRect
@onready var player_drop_area: Control = $ColorRect/HBoxContainer/playerside/playarea/ColorRect

@onready var info: Label = $Control/ColorRect/info


@onready var camera := $Camera2D


var moves: Array = []
var rng := RandomNumberGenerator.new()
var move_item_scene = preload("res://scenes/move-queue-item.tscn")
var x_scene = preload("res://scenes/x.tscn")
var MoveScript = preload("res://data/move.gd")

var AIHandler: Script = null
var ai_handler: RefCounted = null
var player_score: int = 0
var ai_score: int = 0

@export var player_start_pos: Vector2 = Vector2(8, 8)
@export var enemy_start_pos: Vector2 = Vector2(8, 8)
@export var player_spacing: Vector2 = Vector2(0, 64)
@export var enemy_spacing: Vector2 = Vector2(0, 64)

func _ready():
	rng.randomize()
	_load_move_resources()
	populate_queues()
	# initialize AI handler with default easy level if available
	var ai_level = ResourceLoader.load("res://data/ai/easy.tres")
	if ai_level == null:
		ai_level = ResourceLoader.load("res://data/ai/hard.tres")

	# Load AI handler script at runtime to avoid editor parse errors
	var ai_script = ResourceLoader.load("res://scripts/ai/ai_handler.gd")
	if ai_script != null:
		AIHandler = ai_script
		ai_handler = AIHandler.new(ai_level)
	else:
		push_error("AIHandler script not found: res://scripts/ai/ai_handler.gd")

	# # Resolve score containers if paths provided
	# if player_score_container_path != null and player_score_container_path != NodePath("") and has_node(player_score_container_path):
	# 	player_score_container = get_node(player_score_container_path)
	# if ai_score_container_path != null and ai_score_container_path != NodePath("") and has_node(ai_score_container_path):
	# 	ai_score_container = get_node(ai_score_container_path)

func shake_camera(magnitude: float = 12.0, duration: float = 0.28) -> void:
	if camera == null:
		return
	var orig_pos: Vector2 = camera.position
	var elapsed: float = 0.0
	var step: float = 0.035
	while elapsed < duration:
		var t: float = elapsed / duration
		var strength: float = magnitude * (1.0 - t)
		var offset_dir := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		if offset_dir.length() > 0:
			offset_dir = offset_dir.normalized()
		var offset: Vector2 = offset_dir * strength
		camera.position = orig_pos + offset
		await get_tree().create_timer(step).timeout
		elapsed += step
	camera.position = orig_pos

func _load_move_resources() -> void:
	# Explicitly load known move resource files. Using DirAccess/Directory APIs
	# may vary between Godot versions, so load the common move files directly.
	moves.clear()
	var base := "res://data/move-data"
	var files := ["rock.tres", "paper.tres", "scissors.tres"]
	for f in files:
		var p = "%s/%s" % [base, f]
		var r = ResourceLoader.load(p)
		if r != null:
			moves.append(r)

func _pick_random_move() -> Resource:
	if moves.size() == 0:
		return null
	return moves[rng.randi_range(0, moves.size() - 1)]

func populate_queues():
	# clear existing
	for child in player_move_queue.get_children():
		child.queue_free()
	for child in enemy_move_queue.get_children():
		child.queue_free()

	for i in range(8):
		var pm = _pick_random_move()
		var em = _pick_random_move()
		if pm != null:
			var p_item = move_item_scene.instantiate()
			if p_item.has_method("set_move"):
				p_item.set_move(pm)
			else:
				p_item.move_res = pm
			player_move_queue.add_child(p_item)
			p_item.position = player_start_pos + player_spacing * i
		if em != null:
			var e_item = move_item_scene.instantiate()
			if e_item.has_method("set_move"):
				e_item.set_move(em)
			else:
				e_item.move_res = em
			enemy_move_queue.add_child(e_item)
			e_item.position = enemy_start_pos + enemy_spacing * i

func on_player_move_played(player_move: Resource) -> void:
	# Build pool of enemy move resources
	var pool := []
	for child in enemy_move_queue.get_children():
		if child == null:
			continue
		if child.has_method("get") or true:
			# assume MoveQueueItem has `move_res` property
			if "move_res" in child:
				pool.append(child.move_res)
			elif child.has_method("get_move"):
				pool.append(child.get_move())

	var chosen: Resource = null
	if ai_handler != null:
		chosen = ai_handler.choose_move(pool, player_move)
	else:
		if pool.size() > 0:
			chosen = pool[rng.randi_range(0, pool.size() - 1)]

	if chosen == null:
		return

	# Try to find and remove the corresponding enemy queue item
	var removed_node: Node = null
	for child in enemy_move_queue.get_children():
		if child == null:
			continue
		if "move_res" in child and child.move_res == chosen:
			removed_node = child
			break

	if removed_node != null and removed_node.get_parent() != null:
		removed_node.get_parent().remove_child(removed_node)
		removed_node.queue_free()

	# Instantiate a new visual item in the AI drop area and center it (like drop_area)
	var item = move_item_scene.instantiate()
	if item.has_method("set_move"):
		item.set_move(chosen)
	else:
		item.move_res = chosen
	ai_drop_area.add_child(item)
	# ensure AI play visual is on top
	if item is CanvasItem:
		item.z_index = 100
		var parent = item.get_parent()
		if parent != null:
			parent.move_child(item, parent.get_child_count() - 1)
	item.anchor_left = 0
	item.anchor_right = 0
	item.anchor_top = 0
	item.anchor_bottom = 0
	var parent_size: Vector2 = ai_drop_area.get_size()
	var item_size: Vector2 = item.get_minimum_size()
	if item_size == Vector2.ZERO:
		item_size = Vector2(64, 64)
	item.position = (parent_size - item_size) * 0.5

	# Animate the two played items to collide visually, then resolve the moves
	var result: int = 0
	# find the player's visual item (assume one child in player_drop_area)
	var player_item: Node = null
	if player_drop_area != null and player_drop_area.get_child_count() > 0:
		player_item = player_drop_area.get_child(0)

	# compute result immediately (avoid closure/timing issues)
	if player_move != null and chosen != null:
		if typeof(player_move) == TYPE_OBJECT and player_move.has_method("compare_to"):
			result = int(player_move.compare_to(chosen))
		else:
			result = 0

	# If we have both visual items, tween them towards a shared global point
	if player_item != null and item != null:
		var player_area_global_center := player_drop_area.get_global_position() + player_drop_area.get_size() * 0.5
		var ai_area_global_center := ai_drop_area.get_global_position() + ai_drop_area.get_size() * 0.5
		var collision_point := (player_area_global_center + ai_area_global_center) * 0.5

		# compute top-left target for each item so their centers land on collision_point
		var p_size: Vector2 = player_item.get_minimum_size()
		if p_size == Vector2.ZERO:
			p_size = Vector2(64, 64)
		var a_size: Vector2 = item.get_minimum_size()
		if a_size == Vector2.ZERO:
			a_size = Vector2(64, 64)
		var p_target: Vector2 = collision_point - p_size * 0.5
		var a_target: Vector2 = collision_point - a_size * 0.5

		# store start centers so we can compute bounce directions
		var player_start: Vector2 = player_item.get_global_position()
		var ai_start: Vector2 = item.get_global_position()
		var player_start_center: Vector2 = player_start + p_size * 0.5
		var ai_start_center: Vector2 = ai_start + a_size * 0.5

		# smash into each other then bounce back — schedule both items together on one tween
		var p_dir := (collision_point - player_start_center).normalized()
		var a_dir := (collision_point - ai_start_center).normalized()
		var bounce_dist := 28.0
		var p_bounce_center := collision_point - p_dir * bounce_dist
		var a_bounce_center := collision_point - a_dir * bounce_dist
		var p_bounce_target: Vector2 = p_bounce_center - p_size * 0.5
		var a_bounce_target: Vector2 = a_bounce_center - a_size * 0.5

		var anim = create_tween()
		# smash (both at once)
		anim.tween_callback(Callable(self, "shake_camera").bind(12.0, 0.36))
		anim.tween_property(player_item, "global_position", p_target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		anim.tween_property(item, "global_position", a_target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# bounce (both at once)
		anim.tween_property(player_item, "global_position", p_bounce_target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		anim.tween_property(item, "global_position", a_bounce_target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await anim.finished

		# result already computed before animation

		# fade losing move (or both on tie)
		var fade_tween = create_tween()
		if result == 1:
			# player wins -> fade AI move
			var ai_mod: Color = item.modulate
			var ai_target_col: Color = Color(ai_mod.r, ai_mod.g, ai_mod.b, 0.0)
			fade_tween.tween_property(item, "modulate", ai_target_col, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			# small winner pop for player
			var orig_scale: Vector2 = player_item.scale
			fade_tween.tween_property(player_item, "scale", orig_scale * 1.08, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fade_tween.tween_property(player_item, "scale", orig_scale, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		elif result == -1:
			# AI wins -> fade player move
			var p_mod: Color = player_item.modulate
			var p_target_col: Color = Color(p_mod.r, p_mod.g, p_mod.b, 0.0)
			fade_tween.tween_property(player_item, "modulate", p_target_col, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			var orig_scale2: Vector2 = item.scale
			fade_tween.tween_property(item, "scale", orig_scale2 * 1.08, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fade_tween.tween_property(item, "scale", orig_scale2, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			# tie -> fade both
			var pm: Color = player_item.modulate
			var am: Color = item.modulate
			var p_col: Color = Color(pm.r, pm.g, pm.b, 0.0)
			var a_col: Color = Color(am.r, am.g, am.b, 0.0)
			fade_tween.tween_property(player_item, "modulate", p_col, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fade_tween.tween_property(item, "modulate", a_col, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

		await fade_tween.finished
		# ensure losing visuals removed before resolving (handle any left alpha)
		if result == 1:
			if item.get_parent() != null:
				item.queue_free()
		elif result == -1:
			if player_item.get_parent() != null:
				player_item.queue_free()
		else:
			if player_item.get_parent() != null:
				player_item.queue_free()
			if item.get_parent() != null:
				item.queue_free()

		# finally resolve scoring and cleanup
		_handle_round_result(player_move, chosen, result)
	else:
		# fallback: immediately resolve if visuals not available
		_handle_round_result(player_move, chosen, result)

func _handle_round_result(player_move: Resource, ai_move: Resource, result: int) -> void:

	var move_name = func(m: Resource) -> String:
		if m == null:
			return "Unknown"
		if "name" in m and typeof(m.name) == TYPE_STRING and m.name != "":
			return str(m.name)
		# fallback to move_type enum
		match int(m.move_type):
			MoveScript.MoveType.ROCK:
				return "Rock"
			MoveScript.MoveType.PAPER:
				return "Paper"
			MoveScript.MoveType.SCISSORS:
				return "Scissors"
			_:
				return "Move"

	match result:
		1:
			player_score += 1
			player_score_area.add_child(x_scene.instantiate())
			print("Round result: Player wins (", player_score, " - ", ai_score, ")")
			if info != null:
				info.text = "%s beats %s! (%d - %d)" % [move_name.call(player_move), move_name.call(ai_move), player_score, ai_score]
			# add visual marker for player score
			# if player_score_marker_scene != null and player_score_container != null:
			# 	var mark = player_score_marker_scene.instantiate()
			# 	player_score_area.add_child(x_scene.instantiate())
		-1:
			enemy_score_area.add_child(x_scene.instantiate())
			ai_score += 1
			print("Round result: AI wins (", player_score, " - ", ai_score, ")")
			if info != null:
				info.text = "%s beats %s! (%d - %d)" % [move_name.call(ai_move), move_name.call(player_move), player_score, ai_score]
			# add visual marker for AI score
			# if ai_score_marker_scene != null and ai_score_container != null:
			# 	var mark = ai_score_marker_scene.instantiate()
			# 	ai_score_container.add_child(mark)
		0:
			print("Round result: Tie (", player_score, " - ", ai_score, ")")
			if info != null:
				info.text = "%s ties %s (%d - %d)" % [move_name.call(player_move), move_name.call(ai_move), player_score, ai_score]
	# Clear played items from both play areas
	if player_drop_area != null:
		for child in player_drop_area.get_children():
			child.queue_free()
	if ai_drop_area != null:
		for child in ai_drop_area.get_children():
			child.queue_free()
