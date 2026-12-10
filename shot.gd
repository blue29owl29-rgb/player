extends Area2D

@export var speed := 200.0
@export var flight_lifetime := 2.0

@onready var shot_sprite: AnimatedSprite2D = $AnimatedSprite2D

enum Phase { CHARGING, FLYING, IMPACT }

var phase := Phase.CHARGING
var direction := 1.0
var remaining_flight := 0.0


func charging(facing: float) -> void:
	direction = -1.0 if facing < 0.0 else 1.0
	shot_sprite.flip_h = direction < 0.0
	shot_sprite.play(&"charging")
	await shot_sprite.animation_finished
	phase = Phase.FLYING
	remaining_flight = flight_lifetime
	shot_sprite.play(&"in air")

	# An enemy can already be inside the hitbox as the charge finishes.
	for area in get_overlapping_areas():
		_on_area_entered(area)
		if phase != Phase.FLYING:
			return
	for body in get_overlapping_bodies():
		_on_body_entered(body)
		if is_queued_for_deletion():
			return


func _physics_process(delta: float) -> void:
	if phase != Phase.FLYING or is_queued_for_deletion():
		return
	var next_position := global_position + Vector2(speed * direction * delta, 0.0)
	var ray := PhysicsRayQueryParameters2D.create(global_position, next_position, collision_mask)
	ray.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and (hit.collider is StaticBody2D or hit.collider is TileMapLayer):
		queue_free()
		return
	global_position = next_position
	remaining_flight -= delta
	if remaining_flight <= 0.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if phase != Phase.FLYING or is_queued_for_deletion():
		return
	if area.name != &"Hurt_box" or not area.is_in_group(&"Enemis"):
		return
	var enemy := area.get_parent()
	if not is_instance_valid(enemy) or not enemy.has_method(&"take_dmg"):
		return
	if enemy.get(&"dead") == true:
		return

	phase = Phase.IMPACT
	enemy.call(&"take_dmg", 1)
	shot_sprite.play(&"got hit")
	await shot_sprite.animation_finished
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if phase == Phase.FLYING and (body is StaticBody2D or body is TileMapLayer):
		queue_free()
