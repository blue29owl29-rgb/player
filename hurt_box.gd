extends Area2D

@export var the_taker: CharacterBody2D
var dead := false


func give_dmg(amount: int, boss: bool = false, pos: Variant = null) -> void:
	if dead or not is_instance_valid(the_taker):
		return
	if the_taker.get(&"dead") == true:
		dead = true
		return
	if the_taker.has_method(&"take_dmg"):
		the_taker.call(&"take_dmg", amount, boss, pos)
