extends Area2D

@export var the_taker : CharacterBody2D
var dead = false
func _process(delta: float) -> void:
	if the_taker.dead == true :
		dead = true 

func give_dmg(amount,boss = false, pos = null):
	the_taker.take_dmg(amount,boss,pos)
