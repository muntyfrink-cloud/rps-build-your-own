extends RefCounted
class_name AIHandler

const MoveScript = preload("res://data/move.gd")

var level: AILevels = null # AILevels resource
var rng := RandomNumberGenerator.new()

func _init(_level: AILevels = null) -> void:
	rng.randomize()
	level = _level

func set_level(_level: AILevels = null) -> void:
	level = _level

# enemy_pool: Array of Move resources
# opponent_move: optional Move resource (if known)
func choose_move(enemy_pool: Array, opponent_move: Move = null) -> Resource:
	if enemy_pool == null or enemy_pool.size() == 0:
		return null

	var auto_win_chance := 0.0
	var auto_lose_chance := 0.0
	if level != null:
		if "auto_win_percent" in level:
			auto_win_chance = float(level.auto_win_percent) / 100.0 if level.auto_win_percent > 1.0 else float(level.auto_win_percent)
		if "auto_lose_percent" in level:
			auto_lose_chance = float(level.auto_lose_percent) / 100.0 if level.auto_lose_percent > 1.0 else float(level.auto_lose_percent)

	# First try to auto-lose (if configured)
	var roll = rng.randf()
	if roll < auto_lose_chance and opponent_move != null:
		var losers := []
		for m in enemy_pool:
			if m == null:
				continue
			if m is MoveScript and opponent_move.beats(m):
				losers.append(m)
		if losers.size() > 0:
			return losers[rng.randi_range(0, losers.size() - 1)]

	# Then try to auto-win
	roll = rng.randf()
	if roll < auto_win_chance and opponent_move != null:
		# collect all moves in the pool that beat the opponent_move
		var winners := []
		for m in enemy_pool:
			if m == null:
				continue
			if m is MoveScript and m.beats(opponent_move):
				winners.append(m)
		if winners.size() > 0:
			return winners[rng.randi_range(0, winners.size() - 1)]

	# fallback: return random move from pool
	return enemy_pool[rng.randi_range(0, enemy_pool.size() - 1)]
