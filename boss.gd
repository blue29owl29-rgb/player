extends CharacterBody2D

@onready var lazer = $lazer

func  _physics_process(delta: float) -> void:
	if lazer.on == true:
		print("move")
		var d = min(velocity.y , -200)
		velocity.y = min(-1600  delta) 
	else :
		velocity.y += 500 
	move_and_slide()
