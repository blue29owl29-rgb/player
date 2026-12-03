extends Area2D

@onready var the_player =  $the_player
@onready var the_shot_V =  $AnimatedSprite2D

var speed = 200
var dir
var TII = false
var TNI = false
var enemis
var pos
var in_air = false
func _ready() -> void:
	pos = position

# the bullet flies here, EVERY frame
func _process(delta: float) -> void:
	if in_air:
		position.x += speed * dir * delta

func charging():
# read the facing ONCE at shot time
	dir = the_player.get_node("visuals").scale.x
	the_shot_V.play("charging")
	await get_tree().create_timer(0.1).timeout
	the_shot_V.play("in air")
	in_air = true

func _on_area_entered(area: Area2D) -> void:
	if area.name == "Hurt_box" and area.is_in_group("Enemis") and in_air:
		in_air = false
		enemis = area
		the_shot_V.play("got hit")
		enemis.give_dmg(1)
		await the_shot_V.animation_finished
		hide()
		position = pos
	elif area.is_in_group("ground") and in_air:
		in_air = false
		hide()
		position = pos
