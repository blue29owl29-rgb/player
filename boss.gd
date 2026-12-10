extends CharacterBody2D

signal encounter_started
signal encounter_finished

enum Phase { IDLE, RISING, ATTACK, RETURNING, RESTING }

@export var rise_height := 13.0
@export var rise_time := 0.55
@export var return_time := 0.55

@onready var lazer = $lazer

var phase := Phase.IDLE
var _rest_y := 0.0
var _movement: Tween
var _target: CharacterBody2D


func _ready() -> void:
	_rest_y = position.y
	lazer.finished.connect(_return_to_rest)


func arena_entered(body: Node2D) -> void:
	if phase != Phase.IDLE or not body.is_in_group(&"the player"):
		return
	_target = body as CharacterBody2D
	if _target == null:
		return
	phase = Phase.RISING
	encounter_started.emit()
	_move_to(_rest_y - rise_height, rise_time, _start_beam)


func arena_exited(body: Node2D) -> void:
	if not body.is_in_group(&"the player") or body != _target:
		return
	reset_encounter()


func reset_encounter() -> void:
	if _movement and _movement.is_valid():
		_movement.kill()
	_movement = null
	lazer.reset()
	position.y = _rest_y
	_target = null
	phase = Phase.IDLE


func _start_beam() -> void:
	if not is_instance_valid(_target):
		reset_encounter()
		return
	phase = Phase.ATTACK
	lazer.start(_target)


func _return_to_rest() -> void:
	if phase != Phase.ATTACK:
		return
	phase = Phase.RETURNING
	_move_to(_rest_y, return_time, _finish_encounter)


func _finish_encounter() -> void:
	phase = Phase.RESTING
	encounter_finished.emit()


func _move_to(target_y: float, duration: float, callback: Callable) -> void:
	_movement = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_movement.tween_property(self, "position:y", target_y, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_movement.tween_callback(callback)
