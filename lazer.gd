extends Node2D

@onready var lazer_area = $Area2D
@onready var lazer = $Area2D/CollisionShape2D/AnimatedSprite2D

var State 
var length = 0.0
enum state {idle,grow,spin,shrink}
# idle -> grow -> spin -> shrink -> idle

var max_length := 0.513
var speed := 0.4
var spin_left := 0.0
var spin_duration := 10.0
var damged := false
var on = false
func _ready() -> void:
	State = state.idle
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("spawn enemy "):
		
		lazer_on()
	match State:
		state.grow:
			length = min(length + speed * delta, max_length)
			lazer.scale.x = length
			if length >=max_length:
				State = state.spin
				spin_left = spin_duration
		state.spin:
			lazer_area.rotate(0.03)
			spin_left -= delta
			if spin_left <= 0:
				State = state.shrink
		state.shrink:
			length = max(length - speed * delta, 0.01)
			lazer.scale.x = length
			if length <= 0.01:
				on = false
				State = state.idle
				lazer_area. rotation = 0
				length = 0

func lazer_on() -> void:
# a second call while it runs is simply ignored
	on = true
	if State == state.idle:
		length = 0
		State = state.grow

func lazer_off() -> void:
	if State == state.grow or State == state.spin:
		State = state.shrink

func _on_area_2d_area_entered (area: Area2D) -> void:
	if area.name=="Hurt_box"and area.is_in_group("the player")and!damged and State==state.spin:
		print("oh")
		damged = true
		var boss = true
		area.give_dmg(1,boss)
		await get_tree().create_timer(0.1) .timeout
		damged = false

func _on_area_2d_area_exited(area: Area2D) -> void:
	if area.name == "Hurt_box" and is_in_group("the player") and damged:
		damged = false
