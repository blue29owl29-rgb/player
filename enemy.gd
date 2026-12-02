extends CharacterBody2D

@onready var attack_timer = $"attack Timer"
var the_player = CharacterBody2D
@onready var hp_bar = $hp_bar
@onready var visuals = $visuals




var max_hp = randi_range(1 , 3)
var hp 
var move = false
var dis = Vector2.ZERO
var speed = 150
var attack = false
var can_attack = false
var dmg = 1
var time_end
var gravity = 565656
var dead = false
var player_hurt_box : Area2D = null
var walk_time = 0.0

func _ready() -> void:
	hp = max_hp
	the_player = get_tree().get_first_node_in_group("the player") as CharacterBody2D
	hp_bar._init_health(hp)
	attack_timer.one_shot = true
func _physics_process(delta: float) -> void:
	velocity.y = gravity * delta
	if velocity.x != 0:
		walk_time += delta * 10
		visuals.position.y = sin(walk_time) * 2
	else:
		visuals.position.y = 0
		
	if hp <= 0 :
		dead = true
		$visuals/AnimatedSprite2D.play("dead")
		await $visuals/AnimatedSprite2D.animation_finished
		queue_free()
		return
	dis = the_player.global_position - global_position
	velocity.x = sign(dis.x) * speed
	
	var facing = sign(dis.x)
	$visuals.scale.x = facing
	move_and_slide()
	if move:

		 
		_attack()
		
	else :
		return
func _attack():
	$visuals/Hit_box/Sprite2D.hide()
	if can_attack and attack_timer.is_stopped():
		if is_instance_valid(player_hurt_box):
			$visuals/Hit_box/Sprite2D.show()
			player_hurt_box.give_dmg(dmg)
			attack_timer.start()
func take_dmg(amount):
	hp -= amount
	hp_bar.health = hp
func _on_see_area_area_entered(area: Area2D) -> void:
	if area.is_in_group("the player"):
		move = true
func _on_see_area_area_exited(area: Area2D) -> void:
	move = false
func hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("the player"):
		player_hurt_box = area
		can_attack = true
func hit_box_area_exited(area: Area2D) -> void:
	if area.is_in_group("the player"):
		can_attack = false
func timeout() -> void:
	time_end = true


func area_hitbox_area_e(area: Area2D) -> void:
	if area.name == "Hurt_box"and area.is_in_group("the player"):
		var player = area.get_parent()
		player.take_dmg(1,global_position)
		
