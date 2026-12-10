extends CharacterBody2D

@export_range(1, 20, 1) var max_hp := 3
@export var speed := 125.0
@export var dmg := 1
@export var gravity := 1200.0
@export var sight_distance := 230.0
@export var attack_distance := 62.0

@onready var attack_timer: Timer = $"attack Timer"
@onready var hp_bar = $hp_bar
@onready var visuals: Node2D = $visuals
@onready var sprite: AnimatedSprite2D = $visuals/AnimatedSprite2D
@onready var hurt_box: Area2D = $Hurt_box

var the_player: CharacterBody2D
var hp := 3
var dead := false
var freeze := false
var _attacking := false
var _strike_done := false
var _walk_time := 0.0


func _ready() -> void:
	hp = max_hp
	the_player = get_tree().get_first_node_in_group("the player") as CharacterBody2D
	hp_bar._init_health(hp)
	attack_timer.one_shot = true
	sprite.play(&"idle")
	sprite.animation_finished.connect(_on_animation_finished)


func _freeze() -> void:
	set_frozen(true)


func _unfreeze() -> void:
	set_frozen(false)


func set_frozen(value: bool) -> void:
	if dead or freeze == value:
		return
	freeze = value
	velocity = Vector2.ZERO
	if freeze:
		_attacking = false
		_strike_done = true
		attack_timer.paused = true
		sprite.pause()
	else:
		attack_timer.paused = false
		sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	if dead or freeze:
		return
	if not is_instance_valid(the_player):
		the_player = get_tree().get_first_node_in_group("the player") as CharacterBody2D
	velocity.y += gravity * delta
	velocity.x = 0.0
	if _attacking:
		_check_strike_frame()

	if not _attacking and is_instance_valid(the_player) and the_player.get(&"dead") != true:
		var offset := the_player.global_position - global_position
		if absf(offset.x) <= sight_distance and absf(offset.y) < 85.0 and _has_line_of_sight():
			if absf(offset.x) > 1.0:
				visuals.scale.x = signf(offset.x)
			if absf(offset.x) <= attack_distance and absf(offset.y) <= 35.0:
				if attack_timer.is_stopped():
					_start_attack()
			elif _floor_ahead(signf(offset.x)):
				velocity.x = signf(offset.x) * speed

	if absf(velocity.x) > 0.0 and is_on_floor():
		_walk_time += delta * 12.0
		visuals.position.y = roundf(sin(_walk_time) * 2.0)
	else:
		visuals.position.y = 0.0
	move_and_slide()


func _has_line_of_sight() -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position, the_player.global_position, collision_mask, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return true
	return not (hit.collider is StaticBody2D or hit.collider is TileMapLayer)


func _floor_ahead(direction: float) -> bool:
	if not is_on_floor():
		return true
	var front := global_position + Vector2(direction * 27.0, 4.0)
	var ray := PhysicsRayQueryParameters2D.create(front, front + Vector2(0.0, 48.0), collision_mask, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and (hit.collider is StaticBody2D or hit.collider is TileMapLayer)


func _start_attack() -> void:
	_attacking = true
	_strike_done = false
	sprite.play(&"attack")


func _check_strike_frame() -> void:
	if dead or freeze or not _attacking or _strike_done:
		return
	if sprite.animation != &"attack" or sprite.frame < 3:
		return
	_strike_done = true
	if not is_instance_valid(the_player):
		return
	var offset := the_player.global_position - global_position
	if absf(offset.x) <= attack_distance + 5.0 and absf(offset.y) <= 38.0 and offset.x * visuals.scale.x >= -6.0 and _has_line_of_sight():
		var target := the_player.get_node_or_null("Hurt_box")
		if is_instance_valid(target):
			target.call(&"give_dmg", dmg, false, global_position)


func _on_animation_finished() -> void:
	if sprite.animation == &"dead":
		queue_free()
	elif sprite.animation == &"attack":
		_attacking = false
		attack_timer.start()
		sprite.play(&"idle")


func take_dmg(amount: int, _boss: bool = false, _pos: Variant = null) -> void:
	if dead or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	if is_instance_valid(hp_bar):
		hp_bar.health = hp
	if hp > 0:
		return
	dead = true
	hurt_box.set(&"dead", true)
	hurt_box.set_deferred(&"monitorable", false)
	$CollisionShape2D.set_deferred(&"disabled", true)
	_attacking = false
	attack_timer.stop()
	velocity = Vector2.ZERO
	sprite.play(&"dead")
