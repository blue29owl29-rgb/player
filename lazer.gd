extends Node2D

signal finished

enum Phase { OFF, WARNING, ACTIVE }

@export var beam_length := 125.0
@export var beam_width := 8.0
@export var warning_time := 1.05
@export var active_time := 0.75
@export var sweep_angle := 0.80
@export_flags_2d_physics var hurtbox_mask := 1

var phase := Phase.OFF
var _remaining := 0.0
var _angle := 0.0
var _starting_angle := 0.0
var _sweep_direction := 1.0
var _hit_area := RectangleShape2D.new()
var _already_hit := false


func start(target: Node2D) -> void:
	if phase != Phase.OFF:
		return
	var aim := to_local(target.global_position)
	_starting_angle = aim.angle() if not aim.is_zero_approx() else 0.0
	# Telegraph the first edge of the sweep before it can hurt the player.
	_sweep_direction = 1.0 if aim.x >= 0.0 else -1.0
	_angle = _starting_angle
	_remaining = warning_time
	_already_hit = false
	phase = Phase.WARNING
	queue_redraw()


func reset() -> void:
	phase = Phase.OFF
	_remaining = 0.0
	_already_hit = false
	queue_redraw()


func _physics_process(delta: float) -> void:
	if phase == Phase.OFF:
		return
	_remaining -= delta
	if phase == Phase.WARNING:
		if _remaining > 0.0:
			queue_redraw()
			return
		phase = Phase.ACTIVE
		_remaining = active_time
	elif _remaining <= 0.0:
		reset()
		finished.emit()
		return

	var t := 1.0 - clampf(_remaining / active_time, 0.0, 1.0)
	_angle = _starting_angle + t * sweep_angle * _sweep_direction
	if not _already_hit:
		_hit_player()
	queue_redraw()


func _hit_player() -> void:
	# Use the same rectangle as the solid core, including all ancestor transforms.
	_hit_area.size = Vector2(beam_length, beam_width)
	var beam_transform := global_transform.rotated_local(_angle).translated_local(Vector2(beam_length * 0.5, 0))
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _hit_area
	query.transform = beam_transform
	query.collision_mask = hurtbox_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_2d().direct_space_state.intersect_shape(query, 24):
		var area := result.collider as Area2D
		if area == null or area.name != &"Hurt_box" or not area.is_in_group(&"the player"):
			continue
		if not area.has_method(&"give_dmg"):
			continue
		area.call(&"give_dmg", 1, true, global_position)
		_already_hit = true
		return


func _draw() -> void:
	if phase == Phase.OFF:
		return
	draw_set_transform(Vector2.ZERO, _angle)
	if phase == Phase.WARNING:
		var power := 1.0 - clampf(_remaining / warning_time, 0.0, 1.0)
		var tint := Color("#e68b56")
		tint.a = 0.35 + 0.55 * power
		draw_dashed_line(Vector2.ZERO, Vector2(beam_length, 0), tint, 1.5, 7.0)
		draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), Color("#ffd69d"))
	else:
		draw_rect(Rect2(0.0, -beam_width * 0.5, beam_length, beam_width), Color("#f38458"))
		draw_rect(Rect2(0.0, -beam_width * 0.25, beam_length, beam_width * 0.5), Color("#ffe5ac"))
