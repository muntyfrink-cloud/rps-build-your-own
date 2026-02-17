extends Resource
class_name Move


var name: String
enum MoveType { ROCK, PAPER, SCISSORS, PIG }

enum Affinity { NONE, FIRE, PLANT, WATER }


# per-instance settings (editable in inspector)
@export var move_type: int = MoveType.ROCK
@export var affinity: int = Affinity.NONE
@export var texture: Texture2D = null

# Affinity vs affinity cycle: Fire > Plant > Water > Fire
const AFFINITY_BEATS_AFFINITY := {
	Affinity.FIRE: Affinity.PLANT,
	Affinity.PLANT: Affinity.WATER,
	Affinity.WATER: Affinity.FIRE,
}

# Affinity vs MoveType: what move-type an affinity is especially strong against
const AFFINITY_BEATS_MOVE := {
	Affinity.FIRE: MoveType.PAPER,    # fire burns paper
	Affinity.PLANT: MoveType.ROCK,    # plant overgrows/breaks rock
	Affinity.WATER: MoveType.SCISSORS,# water dulls/rusts scissors
}

func affinity_name(a: int) -> String:
	match a:
		Affinity.NONE:
			return "None"
		Affinity.FIRE:
			return "Fire"
		Affinity.PLANT:
			return "Plant"
		Affinity.WATER:
			return "Water"
		_:
			return "Unknown"

func _rps_beats(a: int, b: int) -> bool:
	return (a == MoveType.ROCK and b == MoveType.SCISSORS) or \
		   (a == MoveType.PAPER and b == MoveType.ROCK) or \
		   (a == MoveType.SCISSORS and b == MoveType.PAPER)

# Compare this move to another move.
# Returns 1 if self wins, -1 if other wins, 0 for tie.
func compare_to(other: Move) -> int:
	if other == null:
		return 1

	# Special-case: PIG beats all other moves (ties with PIG)
	if move_type == MoveType.PIG and other.move_type != MoveType.PIG:
		return 1
	if other.move_type == MoveType.PIG and move_type != MoveType.PIG:
		return -1

	# 1) If both have affinities, affinity-vs-affinity decides first
	if affinity != Affinity.NONE and other.affinity != Affinity.NONE:
		if AFFINITY_BEATS_AFFINITY.get(affinity, Affinity.NONE) == other.affinity:
			return 1
		elif AFFINITY_BEATS_AFFINITY.get(other.affinity, Affinity.NONE) == affinity:
			return -1

	# 2) Affinity vs the opponent's move-type (single-sided affinity advantage)
	if affinity != Affinity.NONE:
		if AFFINITY_BEATS_MOVE.get(affinity, -1) == other.move_type:
			return 1

	if other.affinity != Affinity.NONE:
		if AFFINITY_BEATS_MOVE.get(other.affinity, -1) == move_type:
			return -1

	# 3) Fallback to classic RPS rules
	if _rps_beats(move_type, other.move_type):
		return 1
	elif _rps_beats(other.move_type, move_type):
		return -1
	return 0

func beats(other: Move) -> bool:
	return compare_to(other) == 1
