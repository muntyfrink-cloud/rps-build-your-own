extends Node


@onready var screen_shake : Slider = $ColorRect/CenterContainer/VBoxContainer/ScreenShake/HSlider
@onready var sound_volume : Slider = $ColorRect/CenterContainer/VBoxContainer/SoundVolume/HSlider
@onready var effects_volume : Slider = $ColorRect/CenterContainer/VBoxContainer/EffectsVolume/HSlider

@onready var pig_out : CheckButton = $ColorRect/Control/VBoxContainer/CenterContainer/PIG OUT!

@onready var save_game : Button = $ColorRect/Control/VBoxContainer/CenterContainer/Save Game
@onready var apply_changes : Button = $ColorRect/Control/VBoxContainer/HBoxContainer/Button
@onready var exit : Button = $ColorRect/Control/VBoxContainer/HBoxContainer/Exit



func _ready() -> void:
	# populate sliders from GlobalSettings autoload
	if Engine.has_singleton("GlobalSettings"):
		# autoload is available as a global variable `GlobalSettings` as well
		screen_shake.value = GlobalSettings.shake_percent
		sound_volume.value = GlobalSettings.music_volume
		effects_volume.value = GlobalSettings.sfx_volume

	# apply button will persist slider values into GlobalSettings
	var apply_cb := Callable(self, "_on_apply_pressed")
	if not apply_changes.is_connected("pressed", apply_cb):
		apply_changes.connect("pressed", apply_cb)
	# (optional) exit button can close the overlay if present
	var exit_cb := Callable(self, "_on_exit_pressed")
	if not exit.is_connected("pressed", exit_cb):
		exit.connect("pressed", exit_cb)

func _on_apply_pressed() -> void:
	GlobalSettings.shake_percent = screen_shake.value
	GlobalSettings.music_volume = sound_volume.value
	GlobalSettings.sfx_volume = effects_volume.value

func _on_exit_pressed() -> void:
	# hide or queue_free the overlay if it's a top-level Control
	if has_method("hide"):
		hide()
	else:
		queue_free()