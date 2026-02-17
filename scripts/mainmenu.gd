extends Node


@onready var start : Button = $ColorRect/CenterContainer/VBoxContainer/Start
@onready var settings : Button = $ColorRect/CenterContainer/VBoxContainer/Settings


func _ready() -> void:
	var start_cb := Callable(self, "_on_start_pressed")
	if not start.is_connected("pressed", start_cb):
		start.connect("pressed", start_cb)

	var settings_cb := Callable(self, "_on_settings_pressed")
	if not settings.is_connected("pressed", settings_cb):
		settings.connect("pressed", settings_cb)

	# If Warp autoload is present, load available transition configurations from the addon
	if Engine.has_singleton("Warp"):
		var base := "res://addons/warp/src/transitions"
		var configs := [
			"%s/dissolve/dissolve_transition.tres" % base,
			"%s/color_fade/color_fade_transition.tres" % base,
			"%s/voronoi/voronoi_transition.tres" % base,
		]
		for cpath in configs:
			if ResourceLoader.exists(cpath):
				var conf = ResourceLoader.load(cpath)
				if conf != null:
					Warp.add_transition_configuration(conf)


func _on_start_pressed() -> void:
	# Use Warp autoload to transition to the main scene with the configured transitions
	if Engine.has_singleton("Warp"):
		Warp.transition_to("res://scenes/main_screen.tscn").in_transition("dissolve").apply()
	else:
		get_tree().change_scene_to_file("res://scenes/main_screen.tscn")


func _on_settings_pressed() -> void:
	# show settings overlay if present as a child or open the scene
	var settings_scene_path := "res://scenes/settings-overlay.tscn"
	if ResourceLoader.exists(settings_scene_path):
		var s = load(settings_scene_path).instantiate()
		add_child(s)
