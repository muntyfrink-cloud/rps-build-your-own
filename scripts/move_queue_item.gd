extends Control
class_name MoveQueueItem
@onready var background  := $background
# Move resource instance assigned to this queue item
@export var move_res: Resource = null

func _init(_move: Resource = null):
	if _move != null:
		move_res = _move
	

func _ready():
	_update_visual()
	if has_node("TextureRect"):
		$TextureRect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ensure this control receives mouse events to start drag
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_move(m: Resource) -> void:
	move_res = m
	_update_visual()

func _update_visual() -> void:
	if not has_node("TextureRect"):
		return
	var tex_rect := $TextureRect
	if move_res == null:
		return
	var MoveScript = preload("res://data/move.gd")
	match move_res.move_type:
		MoveScript.MoveType.ROCK:
			tex_rect.texture = load("res://assets/asesprite/rocks.png")
		MoveScript.MoveType.PAPER:
			tex_rect.texture = load("res://assets/asesprite/paper.png")
		MoveScript.MoveType.SCISSORS:
			tex_rect.texture = load("res://assets/asesprite/scissors.png")
		_:
			tex_rect.texture = null

	# Set background texture based on affinity (do nothing if NONE)
	if background != null and move_res != null:
		match move_res.affinity:
			MoveScript.Affinity.FIRE:
				background.texture = load("res://assets/asesprite/fire_background.png")
			MoveScript.Affinity.PLANT:
				background.texture = load("res://assets/asesprite/grass_background.png")
			MoveScript.Affinity.WATER:
				background.texture = load("res://assets/asesprite/water_background.png")
			_:
				# leave existing background as-is for NONE/unknown
				pass

func _get_drag_data(at_position: Vector2) -> Variant:
	if move_res == null:
		return null
	print("_get_drag_data called on", self)
	var data := {"move": move_res, "source": self}
	var preview := TextureRect.new()
	if has_node("TextureRect") and $TextureRect.texture:
		preview.texture = $TextureRect.texture
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	return data
