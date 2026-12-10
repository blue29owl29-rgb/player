extends Node2D
## Intro encounter. The player wins the lesson, not the fight.
signal encounter_started
signal iron_block_succeeded
signal encounter_finished

enum Phase { IDLE, INTRO, PUNCH_WINDUP, PUNCH_FLASH, RECOVER, STAGGER, CHAIN_WINDUP, CHAIN_FLASH, FADE, DONE }

@export var player_path: NodePath
@export_file("*.tscn") var village_scene: String = ""
@export_range(100.0, 500.0) var trigger_distance: float = 235.0
@export_range(40.0, 130.0) var punch_reach: float = 108.0
@export_range(150.0, 500.0) var chain_reach: float = 320.0
@export var intro_delay: float = 0.85
@export var punch_warning: float = 1.15
@export var chain_warning: float = 0.85

const PARRY_CUE := 0.13
const INK := Color("#22212a")
const SHADOW := Color("#423039")
const CLOTH := Color("#674445")
const LEATHER := Color("#93654e")
const MASK := Color("#b99c77")
const SILVER := Color("#637a89")
const AMBER := Color("#f3be75")
const CYAN := Color("#8ee5e1")

var phase: Phase = Phase.IDLE
var time_left: float = 0.0
var facing: float = -1.0
var player: CharacterBody2D
var last_tip: String = ""
var player_process_before_cut: bool = true
var player_lock_before_cut: bool = false
var original_visual_rotation: float = 0.0
var released: bool = false
var punch_result: String = ""
var tip: Label
var blackout: ColorRect

func _ready() -> void:
	tip = $Overlay/Tip
	blackout = $Overlay/Black
	tip.hide()
	blackout.hide()
	queue_redraw()

func _find_player() -> CharacterBody2D:
	if not player_path.is_empty():
		return get_node_or_null(player_path) as CharacterBody2D
	for candidate in get_tree().get_nodes_in_group("the player"):
		if candidate is CharacterBody2D:
			return candidate as CharacterBody2D
	return null

func _physics_process(delta: float) -> void:
	if phase == Phase.DONE:
		return
	if not is_instance_valid(player):
		player = _find_player()
		if player == null:
			return
	if phase == Phase.IDLE:
		var offset := player.global_position - global_position
		if absf(offset.x) <= trigger_distance and offset.y > -125.0 and offset.y < 48.0:
			facing = 1.0 if offset.x > 0.0 else -1.0
			_set_phase(Phase.INTRO, intro_delay, "العملاق المقنّع")
			encounter_started.emit()
		return

	time_left -= delta
	if phase == Phase.PUNCH_WINDUP and time_left <= PARRY_CUE and time_left + delta > PARRY_CUE:
		_set_tip("الحين! اضرب بالسيف")
	if phase == Phase.PUNCH_WINDUP or phase == Phase.CHAIN_WINDUP:
		queue_redraw()
	if time_left > 0.0:
		return

	match phase:
		Phase.INTRO, Phase.RECOVER:
			facing = 1.0 if player.global_position.x >= global_position.x else -1.0
			_set_phase(Phase.PUNCH_WINDUP, punch_warning, "اضرب بالسيف عند الوميض الأزرق: F أو X")
		Phase.PUNCH_WINDUP:
			_resolve_punch()
		Phase.PUNCH_FLASH:
			if punch_result == "block":
				_set_phase(Phase.STAGGER, 0.75, "صد ناجح!")
				iron_block_succeeded.emit()
			else:
				_set_phase(Phase.RECOVER, 0.6, "اقترب واضرب لحظة الوميض الأزرق")
		Phase.STAGGER:
			facing = 1.0 if player.global_position.x >= global_position.x else -1.0
			_set_phase(Phase.CHAIN_WINDUP, chain_warning, "العملاق يفكّ سلسلته…")
		Phase.CHAIN_WINDUP:
			# This sweep is the scripted ending from the prologue, not a game-over.
			facing = 1.0 if player.global_position.x >= global_position.x else -1.0
			_set_phase(Phase.CHAIN_FLASH, 0.30, "")
			_lock_for_cutscene()
		Phase.CHAIN_FLASH:
			_set_phase(Phase.FADE, 1.15, "")
			blackout.modulate.a = 0.0
			blackout.show()
			create_tween().tween_property(blackout, "modulate:a", 1.0, 0.65)
		Phase.FADE:
			_finish()

func _resolve_punch() -> void:
	var offset := to_local(player.global_position)
	var tip_text := "تفاديت اللكمة"
	punch_result = "miss"
	if offset.x * facing >= -10.0 and absf(offset.x) <= punch_reach and offset.y >= -90.0 and offset.y <= 20.0:
		if player.has_method(&"try_parry") and bool(player.call(&"try_parry")):
			punch_result = "block"
			tip_text = "صد ناجح!"
		else:
			punch_result = "hit"
			tip_text = "صدّ اللكمة التالية باليد الحديدية"
			var hp_value: Variant = player.get("hp")
			# Never trigger the base game's death scene during the tutorial.
			if hp_value is int and int(hp_value) > 1 and player.has_method("take_dmg"):
				player.call("take_dmg", 1, true)
	_set_phase(Phase.PUNCH_FLASH, 0.20, tip_text)

func _lock_for_cutscene() -> void:
	player_process_before_cut = player.is_physics_processing()
	player_lock_before_cut = bool(player.get("Input_lock"))
	player.set("Input_lock", true)
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	var visuals := player.get_node_or_null("visuals") as Node2D
	if visuals:
		original_visual_rotation = visuals.rotation
		var fall := create_tween()
		fall.tween_property(visuals, "rotation", facing * 1.35, 0.23)

func _finish() -> void:
	_set_phase(Phase.DONE, 0.0, "")
	encounter_finished.emit()
	if not village_scene.is_empty():
		var transition_error := get_tree().change_scene_to_file(village_scene)
		if transition_error == OK:
			return
		push_warning("Masked Giant: could not open village scene: %s" % village_scene)
	# With no village assigned, return control instead of leaving a black screen.
	if not is_inside_tree() or released:
		return
	released = true
	if is_instance_valid(player):
		player.set("Input_lock", player_lock_before_cut)
		player.set_physics_process(player_process_before_cut)
		var visuals := player.get_node_or_null("visuals") as Node2D
		if visuals:
			visuals.rotation = original_visual_rotation
	var fade_back := create_tween()
	fade_back.tween_property(blackout, "modulate:a", 0.0, 0.45)
	fade_back.tween_callback(blackout.hide)
	_set_tip("انتهت المواجهة. هنا يبدأ مشهد بيت الشيخ.")
	var message := create_tween()
	message.tween_interval(3.0)
	message.tween_callback(tip.hide)

func _set_phase(next: Phase, duration: float, message: String) -> void:
	phase = next
	time_left = duration
	_set_tip(message)
	queue_redraw()

func _set_tip(message: String) -> void:
	last_tip = message
	tip.text = message
	tip.visible = not message.is_empty()

func _draw() -> void:
	var flip := Vector2(facing, 1.0)
	draw_set_transform(Vector2(0, 3), 0.0, flip)
	draw_rect(Rect2(-27, -5, 54, 5), Color("#29242b83"))
	var crouch := 5.0 if phase == Phase.STAGGER else 0.0
	draw_set_transform(Vector2(0, crouch), 0.0, flip)
	# Readable flat-color pixel silhouette: boots, cloak, pauldrons, mask.
	draw_rect(Rect2(-27, -27, 54, 25), INK)
	draw_rect(Rect2(-23, -47, 46, 28), SHADOW)
	draw_rect(Rect2(-17, -51, 34, 36), CLOTH)
	draw_rect(Rect2(-13, -48, 20, 27), LEATHER)
	draw_rect(Rect2(-24, -61, 20, 14), SHADOW)
	draw_rect(Rect2(4, -61, 20, 14), CLOTH)
	draw_rect(Rect2(-14, -85, 30, 29), INK)
	draw_rect(Rect2(-10, -80, 23, 20), MASK)
	draw_rect(Rect2(-3, -73, 16, 5), INK)
	draw_rect(Rect2(1, -72, 4, 2), AMBER)
	draw_rect(Rect2(-6, -62, 11, 3), LEATHER)
	draw_rect(Rect2(-15, -34, 26, 5), INK)

	if phase in [Phase.CHAIN_WINDUP, Phase.CHAIN_FLASH]:
		_draw_chain()
	else:
		# The chain is slung across his shoulder until the scripted sweep.
		for i in range(5):
			var link := Vector2(-16 + i * 6, -59 + i * 5)
			draw_rect(Rect2(link, Vector2(8, 5)), INK, true)
			draw_rect(Rect2(link + Vector2(1, 1), Vector2(6, 3)), SILVER, false, 1.0)
		var arm_x := 15.0
		if phase == Phase.PUNCH_WINDUP:
			arm_x = 4.0
		elif phase == Phase.PUNCH_FLASH:
			arm_x = 38.0
		draw_rect(Rect2(arm_x, -49, 25, 14), INK)
		draw_rect(Rect2(arm_x + 4, -48, 20, 10), LEATHER)
		if phase == Phase.PUNCH_WINDUP:
			var cue := CYAN if time_left <= PARRY_CUE else AMBER
			draw_rect(Rect2(13, -50, 13, 3), cue)
			draw_line(Vector2(40, -38), Vector2(punch_reach, -38), Color(cue, 0.68 if time_left <= PARRY_CUE else 0.34), 2.0)
		elif phase == Phase.PUNCH_FLASH and punch_result == "block":
			draw_polyline(PackedVector2Array([Vector2(63,-43), Vector2(76,-56), Vector2(69,-41), Vector2(85,-41), Vector2(70,-35), Vector2(75,-23), Vector2(63,-37)]), CYAN, 3.0)
	draw_set_transform(Vector2.ZERO)

func _draw_chain() -> void:
	if phase == Phase.CHAIN_WINDUP:
		for i in range(5):
			var at := Vector2(18 + i * 7, -44 + i * 4)
			draw_rect(Rect2(at, Vector2(9, 5)), SILVER, false, 2.0)
		draw_line(Vector2(50, -26), Vector2(chain_reach, -26), Color(AMBER, 0.42), 2.0)
		return
	var end := Vector2(chain_reach, -28.0)
	if is_instance_valid(player):
		var target := to_local(player.global_position)
		end = Vector2(maxf(42.0, absf(target.x)), target.y)
	var start := Vector2(17.0, -45.0)
	# Mirrored presentation still reads if the player changes sides during the warning.
	for i in range(1, 27):
		var t := float(i) / 26.0
		var at := start.lerp(end, t) + Vector2(0.0, sin(t * PI) * 18.0)
		draw_rect(Rect2(at, Vector2(12, 6)), INK, true)
		draw_rect(Rect2(at + Vector2(2, 1), Vector2(8, 4)), SILVER, false, 1.0)
