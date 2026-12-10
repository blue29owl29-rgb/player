extends Button

@export_enum("story", "retry") var action: String = "story"


func _ready() -> void:
	pressed.connect(on_pressed)


func on_pressed() -> void:
	var tree := get_tree()
	tree.paused = false
	var target := "res://desert.tscn"
	if action == "retry":
		target = str(tree.get_meta(&"retry_scene", target))
		if target not in ["res://desert.tscn", "res://main_scene.tscn", "res://village.tscn"]:
			target = "res://desert.tscn"
	else:
		tree.set_meta(&"ramal_cave", false)
		tree.set_meta(&"retry_scene", target)
	var result := tree.change_scene_to_file(target)
	if result != OK:
		push_error("Could not open %s: %s" % [target, result])
