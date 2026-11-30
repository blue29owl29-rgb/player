extends Button

@onready var panel = $".."

func _ready() -> void:
	
	pressed.connect(on_pressed)
	
func on_pressed():
	panel.close_panel()
