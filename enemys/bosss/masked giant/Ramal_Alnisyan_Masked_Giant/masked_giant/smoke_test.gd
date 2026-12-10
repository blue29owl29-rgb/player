extends SceneTree

const DEMO := preload("res://enemys/bosss/masked giant/Ramal_Alnisyan_Masked_Giant/masked_giant/masked_giant_demo.tscn")
var block_events := 0
var finish_events := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo := DEMO.instantiate()
	root.add_child(demo)
	current_scene = demo
	var boss = demo.get_node("MaskedGiant")
	var player := demo.get_node("Player") as CharacterBody2D
	boss.iron_block_succeeded.connect(func(): block_events += 1)
	boss.encounter_finished.connect(func(): finish_events += 1)

	await _step(30)
	if not _check(boss.phase == boss.Phase.IDLE, "Does not auto-start out of range"):
		return

	Input.action_press(&"right")
	await _step(64)
	Input.action_release(&"right")
	if not _check(player.global_position.x > 440.0 and player.global_position.x < 490.0, "Real movement puts hero in punch range"):
		return

	for i in range(140):
		if int(player.get("hp")) < 5:
			break
		await _step(1)
	if not _check(player.get("hp") == 4 and block_events == 0, "Unblocked punch deals one heart"):
		return

	await _press_on_impact(boss)
	await _step(100)
	if not _check(block_events == 1 and player.get("hp") == 4, "Block triggers one stagger without dealing damage"):
		return

	await _step(220)
	if not _check(finish_events == 1 and boss.phase == boss.Phase.DONE, "Chain and blackout finish the encounter once"):
		return
	if not _check(player.is_physics_processing() and player.get("Input_lock") == false, "Demo restores real player controls"):
		return
	if not _check(not boss.blackout.visible, "No black screen remains when village is not set"):
		return

	# Run the normal finish a second time with an existing project scene as a stand-in.
	demo.free()
	var transition_demo := DEMO.instantiate()
	root.add_child(transition_demo)
	current_scene = transition_demo
	var transition_boss = transition_demo.get_node("MaskedGiant")
	transition_boss.village_scene = "res://menu.tscn"
	var transition_player := transition_demo.get_node("Player") as CharacterBody2D
	transition_player.position.x = 455
	Input.action_press(&"right")
	await _step(6)
	Input.action_release(&"right")
	await _press_on_impact(transition_boss)
	await _step(260)
	if not _check(is_instance_valid(current_scene) and current_scene.scene_file_path == "res://menu.tscn", "Assigned next scene loads after the blackout"):
		return
	print("PASS: masked giant encounter, sword parry, one-shot cutscene, fallback, and scene transition")
	quit(0)

func _press_on_impact(boss) -> void:
	for i in range(240):
		if boss.phase == boss.Phase.PUNCH_WINDUP and boss.time_left <= 0.10:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_F
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			await _step(2)
			var release := InputEventKey.new()
			release.physical_keycode = KEY_F
			Input.parse_input_event(release)
			Input.flush_buffered_events()
			return
		await _step(1)


func _step(frames: int) -> void:
	for i in range(frames):
		await physics_frame

func _check(condition: bool, detail: String) -> bool:
	if not condition:
		push_error("FAIL: " + detail)
		quit(1)
	return condition
