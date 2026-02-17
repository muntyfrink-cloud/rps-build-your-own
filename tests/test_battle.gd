extends "res://addons/gut/test.gd"

func _prepare():
    pass

func test_rps_fallback():
    var MoveScript = preload("res://data/move.gd")
    var a = MoveScript.new()
    var b = MoveScript.new()
    a.move_type = MoveScript.MoveType.ROCK
    b.move_type = MoveScript.MoveType.SCISSORS
    a.affinity = MoveScript.Affinity.NONE
    b.affinity = MoveScript.Affinity.NONE
    assert_eq(a.compare_to(b), 1)

func test_affinity_vs_move_fire_beats_paper():
    var MoveScript = preload("res://data/move.gd")
    var a = MoveScript.new()
    var b = MoveScript.new()
    a.move_type = MoveScript.MoveType.ROCK
    a.affinity = MoveScript.Affinity.FIRE
    b.move_type = MoveScript.MoveType.PAPER
    b.affinity = MoveScript.Affinity.NONE
    assert_eq(a.compare_to(b), 1)

func test_affinity_vs_move_plant_beats_rock():
    var MoveScript = preload("res://data/move.gd")
    var a = MoveScript.new()
    var b = MoveScript.new()
    a.move_type = MoveScript.MoveType.SCISSORS
    a.affinity = MoveScript.Affinity.PLANT
    b.move_type = MoveScript.MoveType.ROCK
    b.affinity = MoveScript.Affinity.NONE
    assert_eq(a.compare_to(b), 1)

func test_affinity_vs_move_water_beats_scissors():
    var MoveScript = preload("res://data/move.gd")
    var a = MoveScript.new()
    var b = MoveScript.new()
    a.move_type = MoveScript.MoveType.PAPER
    a.affinity = MoveScript.Affinity.WATER
    b.move_type = MoveScript.MoveType.SCISSORS
    b.affinity = MoveScript.Affinity.NONE
    assert_eq(a.compare_to(b), 1)

func test_affinity_vs_affinity_cycle():
    var MoveScript = preload("res://data/move.gd")
    var a = MoveScript.new()
    var b = MoveScript.new()
    a.move_type = MoveScript.MoveType.ROCK
    b.move_type = MoveScript.MoveType.ROCK
    a.affinity = MoveScript.Affinity.FIRE
    b.affinity = MoveScript.Affinity.PLANT
    assert_eq(a.compare_to(b), 1)
    # reverse
    assert_eq(b.compare_to(a), -1)

func test_tie_same_move_and_affinity():
    var MoveScript = preload("res://data/move.gd")
    var a = MoveScript.new()
    var b = MoveScript.new()
    a.move_type = MoveScript.MoveType.ROCK
    b.move_type = MoveScript.MoveType.ROCK
    a.affinity = MoveScript.Affinity.NONE
    b.affinity = MoveScript.Affinity.NONE
    assert_eq(a.compare_to(b), 0)
