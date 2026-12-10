extends Node2D

@export_enum("desert", "village", "forest") var stage: String = "desert"

const CAVE_KEY := &"ramal_cave"
const FOREST := "res://main_scene.tscn"
const DESERT := "res://desert.tscn"
const FINISH := "res://demo_end.tscn"
const CAVE_SPAWN := Vector2(2420, -62)

var player: CharacterBody2D
var in_cave := false
var leaving := false


func _ready() -> void:
	player = get_tree().get_first_node_in_group(&"the player") as CharacterBody2D
	if not is_instance_valid(player):
		set_physics_process(false)
		return

	var title := ""
	var hint := ""
	match stage:
		"desert":
			in_cave = bool(get_tree().get_meta(CAVE_KEY, false))
			var desert := get_parent()
			desert.get_node("CaveScenery").visible = in_cave
			if in_cave:
				desert.get_node("MaskedGiant").queue_free()
				desert.get_node("background").hide()
				place_player(CAVE_SPAWN)
				title = "مدخل الكهف"
				hint = "اتبع ضوء المشاعل إلى اليمين"
			else:
				title = "الصحراء | موقع المذبحة"
				hint = "تحرك يمينًا نحو الممر"
		"village":
			title = "بيت الشيخ"
			hint = "الشيخ: وجدتك القافلة عند الممر. إذا قدرت تمشي، الغابة شرق القرية."
		"forest":
			title = "الغابة"
			hint = "اعبر الغابة شرقًا إلى مدخل الكهف"
	player.call(&"set_safe_checkpoint", player.global_position)
	_show_hint(title, hint)


func place_player(at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()


func _physics_process(_delta: float) -> void:
	if leaving or not is_instance_valid(player) or bool(player.get("dead")):
		return
	var at := player.global_position
	match stage:
		"village":
			if at.x >= 672.0 and at.y < 70.0:
				_exit(FOREST)
		"forest":
			if at.x >= 2460.0 and at.y < 395.0:
				get_tree().set_meta(CAVE_KEY, true)
				_exit(DESERT)
		"desert":
			if in_cave and at.x >= 2960.0 and at.y < 30.0:
				_exit(FINISH)


func _exit(path: String) -> void:
	leaving = true
	var result := get_tree().change_scene_to_file(path)
	if result != OK:
		leaving = false
		push_error("Could not open the next level: %s (%s)" % [path, result])


func _show_hint(title: String, hint: String) -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 4
	add_child(overlay)
	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_color_override("font_shadow_color", Color("#171e22"))
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	title_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title_label.position = Vector2(12, 12)
	title_label.size = Vector2(488, 24)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(title_label)
	var label := Label.new()
	label.text = hint
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("#eff0d7"))
	label.add_theme_color_override("font_shadow_color", Color("#171e22"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_font_size_override("font_size", 12)
	label.position = Vector2(12, 40)
	label.size = Vector2(488, 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(label)
	var fade := create_tween()
	fade.tween_interval(5.5)
	fade.tween_property(title_label, "modulate:a", 0.0, 0.35)
	fade.parallel().tween_property(label, "modulate:a", 0.0, 0.35)
	fade.tween_callback(overlay.queue_free)
