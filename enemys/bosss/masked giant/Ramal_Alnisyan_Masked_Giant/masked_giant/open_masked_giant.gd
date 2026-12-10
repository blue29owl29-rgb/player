extends Button

func _ready() -> void:
	pressed.connect(_open_desert)

func _open_desert() -> void:
	get_tree().paused = false
	get_tree().set_meta(&"ramal_cave", false)
	var result := get_tree().change_scene_to_file("res://desert.tscn")
	if result != OK:
		push_error("Could not start the masked giant encounter (error %s)" % result)
