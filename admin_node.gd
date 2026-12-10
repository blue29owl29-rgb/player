extends Node2D

@onready var the_player = $"../the_player"
var enemy_scene = preload("res://Enemy.tscn")
@export var enable_debug_tools := false
var dis = 600
var dir 

	
func _process(_delta: float) -> void:
	if not enable_debug_tools or not OS.is_debug_build():
		return
	if Input.is_action_just_pressed("spawn enemy "):
		dir = sign(the_player.get_node("visuals").scale.x)
		spawn_enemy()
	if Input.is_action_just_pressed("heal"):
		the_player.heal(1)
	
func spawn_enemy():
	var enemy = enemy_scene.instantiate()
	add_child(enemy)
	enemy.global_position = the_player.global_position + Vector2(dis * dir, 0)
	enemy.scale.x = 1.6
	enemy.scale.y = 1.6 
