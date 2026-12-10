extends CharacterBody2D

signal parry_succeeded

const CHARGE_SCENE := preload("res://shot.tscn")
const HEART_SCENE := preload("res://heart.tscn")
const ENEMY_HURTBOX_GROUP := &"Enemis"
const max_hp := 5
const the_player_damge := 1
const dash_speed := 600.0
const wall_push := 300.0
const max_jumps := 1
const jump := -600.0
const speed := 200.0
const gravity := 1200.0
const GRAVITY_PP := 200.0

@export_range(128.0, 4096.0, 1.0) var fall_distance := 560.0
@export var hp := max_hp
@export_range(0.08, 0.30, 0.01) var parry_window := 0.16
@export_range(0.26, 1.00, 0.01) var swing_recovery := 0.30

@onready var hit_box: Area2D = $Hit_box
@onready var HBox: HBoxContainer = $Camera2D/CanvasLayer/HBoxContainer
@onready var panel = $"stop Panel"
@onready var visuals: Node2D = $visuals
@onready var the_attack: Node2D = $Hit_box/the_attack
@onready var attack_timer: Timer = $Hit_box/Attack_Timer
@onready var my_hurt_box = $Hurt_box
@onready var art: AnimatedSprite2D = $visuals/Sprite2D
@onready var _damage_flash_material := art.material as ShaderMaterial
@onready var melee_shape: CollisionShape2D = $Hit_box/Hit_box

var active_shot: Area2D
var Input_lock := false
var can_attack := false
var jump_lift := max_jumps
var dir := 0.0
var dead := false
var Kb := false
var invincible := false
var dash_timer := 0.0
var _dash_visual_active := false
var _jump_pose_time := 0.0
var _air_pose_time := 0.0
var _swing_is_pogo := false
var _pending_pogo_contacts: Dictionary = {}
var _safe_checkpoint := Vector2.ZERO
var _fall_bottom := INF
var _swing_hits: Dictionary = {}
var _hearts: Array[Control] = []
var _damage_cycle := 0
var _damage_flash_tween: Tween
var _parry_time_left := 0.0
var _swing_recovery := 0.0
var _swing_pending := false
var _parry_flash := 0.0


func _ready() -> void:
	hp = clampi(hp, 1, max_hp)
	the_attack.hide()
	set_safe_checkpoint(global_position)
	draw_hearts()
	_play_faris_animation(&"idle")


func set_safe_checkpoint(at: Vector2, bottom_y: float = INF) -> void:
	_safe_checkpoint = at
	_fall_bottom = at.y + fall_distance if is_inf(bottom_y) else bottom_y


func _recover_from_fall() -> void:
	_clear_damage_flash()
	_parry_time_left = 0.0
	_parry_flash = 0.0
	queue_redraw()
	_damage_cycle += 1
	Kb = false
	invincible = false
	dash_timer = 0.0
	_dash_visual_active = false
	_jump_pose_time = 0.0
	_air_pose_time = 0.0
	velocity = Vector2.ZERO
	jump_lift = max_jumps
	if is_instance_valid(active_shot):
		active_shot.queue_free()
	if can_attack:
		_on_attack_timer_timeout()
		attack_timer.stop()
	global_position = _safe_checkpoint
	$Camera2D.reset_smoothing()
	_play_faris_animation(&"idle")


func _physics_process(delta: float) -> void:
	if dead:
		return
	if hp <= 0:
		_dead()
		return
	if global_position.y > _fall_bottom:
		_recover_from_fall()
		return
	if Input.is_action_just_pressed("stop menu"):
		Input_lock = true
		_on_attack_timer_timeout()
		attack_timer.stop()
		_parry_flash = 0.0
		queue_redraw()
		panel.panel()
		return
	if Input_lock:
		dir = 0.0
		return

	_tick_parry(delta)
	dir = Input.get_axis("left", "right")
	if dir != 0.0 and not can_attack:
		visuals.scale.x = signf(dir)
	if Input.is_action_just_pressed("attack") and not can_attack:
		_Attack()
	if Input.is_action_just_pressed("gun"):
		_shot()

	var was_on_floor := is_on_floor()
	_jump_pose_time = maxf(_jump_pose_time - delta, 0.0)
	dash_timer = maxf(dash_timer - delta, 0.0)
	if dash_timer <= 0.0:
		_dash_visual_active = false
	if not Kb and dash_timer <= 0.0:
		velocity.x = dir * speed
	if not is_on_floor() and not is_on_wall():
		velocity.y += gravity * delta
	else:
		velocity.y = minf(velocity.y + GRAVITY_PP * delta, GRAVITY_PP)
	if is_on_floor():
		jump_lift = max_jumps
	if not Kb:
		_jump()
		_dash()
		_on_wall()
	move_and_slide()

	var landed := is_on_floor() and not was_on_floor and _air_pose_time >= 0.08
	_air_pose_time = 0.0 if is_on_floor() else _air_pose_time + delta
	_update_faris_animation(landed)


func _update_faris_animation(landed: bool) -> void:
	if art.animation in [&"hurt", &"attack"] and art.is_playing():
		return
	if is_instance_valid(active_shot) and active_shot.phase == 0:
		# Let the current pose hold if the existing projectile charge outlasts the art.
		if art.animation != &"charge":
			_play_faris_animation(&"charge")
		return
	if _dash_visual_active and dash_timer > 0.0:
		# Match each pose to the existing dash duration even if combat hid its start.
		var dash_frame := clampi(floori((0.20 - dash_timer) * 30.0 + 0.001), 0, 5)
		_pose_faris_animation(&"dash", dash_frame)
	elif not is_on_floor():
		var jump_frame := 3
		if _jump_pose_time > 0.0 and velocity.y < -160.0:
			jump_frame = 0
		elif velocity.y < -110.0:
			jump_frame = 1
		elif velocity.y < 95.0:
			jump_frame = 2
		_pose_faris_animation(&"jump", jump_frame)
	elif landed:
		art.stop()
		_play_faris_animation(&"land")
	elif art.animation == &"land" and art.is_playing():
		return
	elif absf(get_real_velocity().x) > 15.0:
		_play_faris_animation(&"walk")
	else:
		_play_faris_animation(&"idle")


func _pose_faris_animation(animation: StringName, frame_index: int) -> void:
	if art.animation != animation:
		art.animation = animation
	art.pause()
	art.set_frame_and_progress(frame_index, 0.0)
	art.scale = Vector2(0.52, 0.52)

func _play_faris_animation(animation: StringName, custom_speed: float = 1.0) -> void:
	if art.animation != animation or not art.is_playing():
		art.play(animation, custom_speed)
	# The sheet uses a larger source scale in its idle row.
	var size := 0.46 if animation == &"idle" else 0.52
	art.scale = Vector2(size, size)


## Converts an unresolved sword strike to a parry without damaging either side.
func try_parry() -> bool:
	if not _swing_pending or _parry_time_left <= 0.0 or Input_lock or Kb or dead:
		return false
	_on_attack_timer_timeout()
	attack_timer.stop()
	_parry_flash = 0.13
	_play_faris_animation(&"idle")
	queue_redraw()
	parry_succeeded.emit()
	return true


func _tick_parry(delta: float) -> void:
	_swing_recovery = maxf(0.0, _swing_recovery - delta)
	if _parry_time_left > 0.0 or _parry_flash > 0.0:
		_parry_time_left = maxf(0.0, _parry_time_left - delta)
		if _swing_pending and _parry_time_left <= 0.0:
			_swing_pending = false
			_commit_sword_hit()
		_parry_flash = maxf(0.0, _parry_flash - delta)
		queue_redraw()


func _draw() -> void:
	if _parry_flash > 0.0:
		var flare := 24.0 + (1.0 - _parry_flash / 0.13) * 19.0
		draw_arc(Vector2(0, -2), flare, 0.0, TAU, 24, Color("#e0ffff"), 3.0)
		for i in range(6):
			var ray := Vector2.from_angle(i * TAU / 6.0)
			draw_line(ray * (flare + 1.0), ray * (flare + 7.0), Color("#64e3f0"), 2.0)


func _Attack() -> void:
	if dead or Input_lock or can_attack or Kb or _swing_recovery > 0.0:
		return
	var aim := Input.get_vector("left", "right", "up", "down")

	var attack_direction := Vector2.LEFT if visuals.scale.x < 0.0 else Vector2.RIGHT
	if absf(aim.y) > absf(aim.x) and (aim.y < 0.0 or not is_on_floor()):
		attack_direction = Vector2(0.0, signf(aim.y))
	elif absf(aim.x) >= absf(aim.y) and aim.x != 0.0:
		attack_direction = Vector2(signf(aim.x), 0.0)
	_swing_is_pogo = attack_direction == Vector2.DOWN
	_pending_pogo_contacts.clear()
	hit_box.position = attack_direction * 32.0
	the_attack.rotation = attack_direction.angle()
	_swing_hits.clear()
	can_attack = true
	if attack_direction.x == 0.0:
		the_attack.show()
	else:
		the_attack.hide()
	_play_faris_animation(&"attack", 0.16 / parry_window)
	_swing_pending = true
	_parry_time_left = parry_window
	if _swing_is_pogo:
		# The new swing can start over an existing overlap, with no area-enter signal.
		for contact in _sword_overlaps():
			_remember_pogo_contact(contact)
	_swing_recovery = maxf(swing_recovery, parry_window + 0.10)
	attack_timer.start(parry_window + 0.10)
	queue_redraw()


func _sword_overlaps() -> Array[Area2D]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = melee_shape.shape
	query.transform = melee_shape.global_transform
	query.collision_mask = hit_box.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var targets: Array[Area2D] = []
	for overlap in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var target := overlap.get("collider") as Area2D
		if is_instance_valid(target):
			targets.append(target)
	return targets


func _remember_pogo_contact(area: Area2D) -> void:
	if not is_on_floor() and _is_sword_target(area):
		_pending_pogo_contacts[area.get_instance_id()] = area


func _commit_sword_hit() -> void:
	# Resolve airborne contacts even if Faris has already fallen past them.
	# A successful parry clears the buffered contacts without damage or bounce.
	for contact in _pending_pogo_contacts.values():
		if is_instance_valid(contact):
			_hit(contact, true)
	_pending_pogo_contacts.clear()
	for target in _sword_overlaps():
		_hit(target)


func heal(amount: int) -> void:
	if dead or hp <= 0 or amount <= 0:
		return
	var old_hp := hp
	hp = mini(hp + amount, max_hp)
	if hp == old_hp:
		return
	var new_heart := draw_hearts()
	if is_instance_valid(new_heart):
		new_heart.call(&"play", &"heal")


func draw_hearts() -> Control:
	for child in HBox.get_children():
		HBox.remove_child(child)
		child.queue_free()
	_hearts.clear()
	var last: Control
	for i in range(hp):
		last = HEART_SCENE.instantiate() as Control
		HBox.add_child(last)
		_hearts.append(last)
	return last


func _play_lost_hearts(amount: int) -> void:
	for i in range(mini(amount, _hearts.size())):
		var lost_heart: Control = _hearts.pop_back()
		var sprite := lost_heart.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite == null:
			lost_heart.queue_free()
			continue
		sprite.animation_finished.connect(lost_heart.queue_free, CONNECT_ONE_SHOT)
		sprite.play(&"lose hearts")


func _jump() -> void:
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y = jump / 4.0
	if Input.is_action_just_pressed("jump"):
		if is_on_floor():
			velocity.y = jump
			_jump_pose_time = 0.055
		elif jump_lift > 0:
			jump_lift -= 1
			velocity.y = jump
			_jump_pose_time = 0.055


func _dash() -> void:
	if Input.is_action_just_pressed("dash") and dash_timer <= 0.0:
		dash_timer = 0.2
		_dash_visual_active = true
		var axis := signf(dir) if dir != 0.0 else signf(visuals.scale.x)
		velocity.x = axis * dash_speed


func _on_wall() -> void:
	if is_on_wall():
		jump_lift = max_jumps
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump
			velocity.x = get_wall_normal().x * wall_push
			dash_timer = 0.2
			_dash_visual_active = false
			_jump_pose_time = 0.055


func _on_hit_box_area_entered(area: Area2D) -> void:
	if not can_attack or Input_lock or dead:
		return
	if not _swing_pending:
		_hit(area)
	elif _swing_is_pogo:
		_remember_pogo_contact(area)


func _on_attack_timer_timeout() -> void:
	can_attack = false
	_swing_pending = false
	_swing_is_pogo = false
	_pending_pogo_contacts.clear()
	_parry_time_left = 0.0
	_swing_hits.clear()
	queue_redraw()
	the_attack.hide()


func _clear_damage_flash() -> void:
	if _damage_flash_tween != null and _damage_flash_tween.is_valid():
		_damage_flash_tween.kill()
	_damage_flash_material.set_shader_parameter(&"flash_amount", 0.0)


func _flash_on_damage() -> void:
	_clear_damage_flash()
	_damage_flash_material.set_shader_parameter(&"flash_amount", 1.0)
	_damage_flash_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_damage_flash_tween.tween_interval(0.035)
	_damage_flash_tween.tween_property(_damage_flash_material, "shader_parameter/flash_amount", 0.0, 0.085)


func take_dmg(amount: int, boss: bool = false, pos: Variant = null) -> void:
	if dead or hp <= 0 or amount <= 0:
		return
	if try_parry() or invincible:
		return
	var previous_hp := hp
	hp = maxi(hp - amount, 0)
	_flash_on_damage()
	invincible = true
	_play_lost_hearts(previous_hp - hp)
	if hp > 0:
		art.stop()
		_play_faris_animation(&"hurt")
	_damage_cycle += 1
	var cycle := _damage_cycle

	if not boss:
		var push_dir := -signf(visuals.scale.x)
		if pos is Vector2:
			var away := signf(global_position.x - pos.x)
			if away != 0.0:
				push_dir = away
		Kb = true
		dash_timer = 0.0
		_dash_visual_active = false
		if pos is Vector2 and pos.y > global_position.y + 16.0:
			velocity = Vector2(0.0, -500.0)
		else:
			velocity = Vector2(push_dir * 90.0, -200.0)
		await get_tree().create_timer(0.30, false, true).timeout
		if cycle != _damage_cycle:
			return
		Kb = false

	# Timers belong to combat, so replacing a heart cannot cancel player recovery.
	await get_tree().create_timer(1.0 if boss else 0.7, false, true).timeout
	if cycle == _damage_cycle:
		invincible = false


func _dead() -> void:
	if dead:
		return
	dead = true
	my_hurt_box.dead = true
	if get_tree().current_scene != null:
		get_tree().set_meta(&"retry_scene", get_tree().current_scene.scene_file_path)
	_on_attack_timer_timeout()
	attack_timer.stop()
	_play_faris_animation(&"defeat")
	await art.animation_finished
	get_tree().change_scene_to_file("res://dead.tscn")


func _is_sword_target(area: Area2D) -> bool:
	return area.name == &"Hurt_box" and area.is_in_group(ENEMY_HURTBOX_GROUP) and area.has_method(&"give_dmg") and area.get(&"dead") != true


func _hit(area: Area2D, airborne_contact: bool = false) -> void:
	if not _is_sword_target(area):
		return
	var target_id := area.get_instance_id()
	if _swing_hits.has(target_id):
		return
	_swing_hits[target_id] = true
	area.call(&"give_dmg", the_player_damge, false, global_position)
	if _swing_is_pogo and (airborne_contact or not is_on_floor()):
		velocity.y = -500.0
		jump_lift = max_jumps


func _shot() -> void:
	if is_instance_valid(active_shot):
		return
	var projectile = CHARGE_SCENE.instantiate()
	var shot_facing := -1.0 if visuals.scale.x < 0.0 else 1.0
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector2(30.0 * shot_facing, -8.0)
	active_shot = projectile
	projectile.charging(shot_facing)
	if art.animation not in [&"attack", &"hurt"] or not art.is_playing():
		_play_faris_animation(&"charge")
