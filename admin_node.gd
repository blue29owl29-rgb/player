extends Node2D

@onready var the_player = $"../the_player"
var enemy_scene = preload("res://Enemy.tscn")
var dis = 600
var dir 
func _ready() -> void:
	dir = sign(the_player.scale.x)
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("spawn enemy "):
		spawn_enemy()
	if Input.is_action_just_pressed("heal"):
		the_player.heal(1)
	
func spawn_enemy():
	var enemy = enemy_scene.instantiate()
	add_child(enemy)
	enemy.global_position = the_player.global_position + Vector2(dis * dir, 0)
	enemy.scale.x = 1.6
	enemy.scale.y = 1.6 
