extends Panel

@onready var the_player = $".."
@onready var button_1 = $back
@onready var button_2 = $exit
@onready var button_3 = $menu

func _ready() -> void:
	$".".visible = false
	button_1 .disabled = true 
	button_2.disabled = true 
	button_3.disabled = true
	
func panel():
	get_tree().paused = true
	$".".visible = true
	button_1 .disabled = false 
	button_2.disabled = false 
	button_3.disabled = false
func close_panel():
	get_tree().paused = false
	$".".visible = false
	button_1 .disabled = true 
	button_2.disabled = true 
	button_3.disabled = true
	the_player.Input_lock = false
func _input(event):
	if event.is_action_pressed("stop menu") and visible:
		close_panel()
