extends CharacterBody2D

@onready var hit_box = $Hit_box
@onready var HBox = $Camera2D/CanvasLayer/HBoxContainer
@onready var panel = $"stop Panel"
@onready var visuals = $visuals
@onready var the_attack = $Hit_box/the_attack
@onready var attack_timer = $Hit_box/Attack_Timer
@onready var my_hurt_box = $Hurt_box

var Input_lock = false
const max_hp = 50
@export var hp = 5
@export var timer_end = false
const the_player_damge = 1
var enmey 
var can_attack = false
var attack = false
const dash_speed = 2000
@export var wall_push = 2000
const  max_jumps = 2
var  jump_lift = 2
const jump = -600
const speed = 200
const  gravity = 1200
@export var  GRAVITY_PP = 600
var dir = 0.0
var dead = false
var facing
var heart= preload("res://heart.tscn")
var Kb = false
var invincible = false

enum state { Idle , Attacking , On_Wall , Dead }
@export var State = state.Idle
func _ready() -> void:
	
	hp = max_hp
	the_attack.hide()
	draw_hearts()
	print(HBox.get_child_count())
func _physics_process(delta):
	hp = min(hp , max_hp)
	if hp <= 0 :
		_dead()
		
	if Input.is_action_just_pressed("attack")and can_attack == false:
		_Attack()
	if Input.is_action_just_pressed("stop menu"):
		Input_lock = true
		panel.panel()
		
	match state:
		state.Idle : _idle()
		state.Attacking : _Attack()
		state.On_Wall : _on_wall()
		state.Dead : pass
	if Input_lock == false:
		dir = Input.get_axis("left" , "right")
		velocity.x = dir * speed
		if dir != 0:
			facing = sign(dir)
			if !can_attack:
				$visuals.scale.x = facing
		if not is_on_floor() and ! is_on_wall():
			velocity.y += gravity * delta
		else :
			velocity.y += GRAVITY_PP * delta
			velocity.y = min(velocity.y , GRAVITY_PP)
		if is_on_floor():
			jump_lift = max_jumps
		_JUMP()
		_dash()
		
		_idle()
		_on_wall()
		move_and_slide()
	else :
		dir = 0
	
func _idle():
	
	pass
func _Attack():
	
	var Adir = Input.get_vector("left","right","up","down")
	print(Adir)
	if abs(Adir.y) > abs(Adir.x):
		if Adir.y < 0:
			hit_box.position = Vector2(0, -32)
		elif not is_on_floor():
			hit_box.position = Vector2(0, 32)
		else:
			hit_box.position = Vector2(-32 if visuals.scale.x < 0 else 32, 0)
	elif Adir.x != 0:
		hit_box.position = Vector2(32 * sign(Adir.x), 0)
	else:
		hit_box.position = Vector2(-32 if visuals.scale.x < 0 else 32, 0)
	can_attack = true
	the_attack.show()
	attack_timer.start()
	if attack and enmey and is_instance_valid(enmey) and enmey.dead == false:
		enmey.give_dmg(the_player_damge)
		if Adir.y > 0 :
			velocity.y = -500
func heal(amount):
	hp = min(hp + amount , max_hp)
	var new_heart = draw_hearts()
	await new_heart.play("heal")
	new_heart.play("normal")
	
	
func draw_hearts():
	for b in HBox.get_children():
		b.queue_free()
	var last = null
	for i in hp :
		var h = heart.instantiate()
		HBox.add_child(h)
		last = h 
	return last
		
func lose_hearts():
	HBox.get_child(hp).play("lose hearts")
	await HBox.get_child(hp).get_child(0).animation_finished
	 

func _JUMP():
	if Input.is_action_just_released("jump") and velocity.y < 0:
		jump_lift -= 1 
		@warning_ignore("integer_division")
		velocity.y =  jump / 4
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump
func _dash():
	if Input.is_action_just_pressed("dash"):
		var dir_Ax = sign(dir)
		velocity.x += dash_speed * dir_Ax 
func _on_wall():
	if is_on_wall() : 
		jump_lift = max_jumps
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump
			velocity.x = get_wall_normal().x * wall_push
func _on_hit_box_area_entered(area: Area2D) -> void:
	
	if area.is_in_group("Enemy"):
		print("i see")
		enmey = area
		attack = true
func _on_hit_box_area_exited(area: Area2D) -> void:
	if enmey == area:
		attack = false
		enmey = null
func _on_attack_timer_timeout() -> void:
		can_attack = false
		the_attack.hide()

func take_dmg(amount,pos = null):
	if invincible:
		return
	invincible = true
	hp -= amount
	var push_dir = -visuals.scale.x
	if pos != null:
		var d = sign(global_position.x - pos.x)
		if d != 0:
			push_dir = d
	Kb = true
	velocity.x = push_dir * 500
	velocity.y = -350
	await lose_hearts()
	draw_hearts()
	await get_tree().create_timer(0.3).timeout
	Kb = false
	await get_tree().create_timer(1.0).timeout
	invincible = false
		
	
	await lose_hearts()
	draw_hearts()
func _dead():
	my_hurt_box.dead = true
	get_tree().change_scene_to_file("res://dead.tscn")
	
	
	
