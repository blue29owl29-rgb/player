extends Node2D

@onready var lazer_area = $Area2D
@onready var lazer = $Area2D/CollisionShape2D/AnimatedSprite2D

var rotate = false
var damged = false
var length = 0
var max_length = 0.513
var speed = 0.2
var l 
var off = false
var done = true
var new_length = 0.513
func _process(delta: float) -> void:
	l = min(length,max_length)
	if Input.is_action_just_pressed("spawn enemy "):
		length = 0
		new_length = 0.513
		rotate = true
	if rotate == true:
		length += speed * delta
		lazer.scale.x = l
		if l == max_length:
			done = false
			lazer_area.rotate(0.03)
			await get_tree().create_timer(5.0).timeout
			off = true
			rotate = false
	if off == true :
		new_length -= speed * delta
		var f = max(new_length,0.01)
		done = true
		lazer.scale.x = f
		if f == 0.01 :
			await get_tree().create_timer(0.1).timeout
			lazer_area.rotation = 0
			off = false
func lazer_on():
	rotate = true
func lazer_off():
	off = true


func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.name == "Hurt_box" and is_in_group("Enemis")and not damged and not done:
		damged = true
		area.give_dmg(1)
		await get_tree().create_timer(0.1).timeout
		damged = false


func _on_area_2d_area_exited(area: Area2D) -> void:
	if area.name == "Hurt_box" and is_in_group("Enemis")and damged:
		damged = false
