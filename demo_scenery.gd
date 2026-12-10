@tool
extends Node2D

@export_enum("village", "cave") var look: String = "village": set = _set_look

func _set_look(value: String) -> void:
	look = value
	queue_redraw()


func _draw() -> void:
	if look == "cave":
		_cave()
	else:
		_village()


func _village() -> void:
	draw_rect(Rect2(-1024, -640, 2480, 950), Color("#36494e"))
	draw_circle(Vector2(325, -144), 31.0, Color("#b69f75"))
	draw_colored_polygon(PackedVector2Array([Vector2(-1024, 0), Vector2(-600, -84), Vector2(-282, -124), Vector2(-70, -73), Vector2(186, -122), Vector2(500, -92), Vector2(997, -122), Vector2(1480, 20)]), Color("#2f4548"))
	for n in range(18):
		var x := -420.0 + n * 83.0
		var h := 65.0 + (n * 19 % 52)
		draw_rect(Rect2(x - 5, -h + 31, 10, h), Color("#2a3b3c"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 24, -h + 30), Vector2(x, -h - 17), Vector2(x + 24, -h + 30)]), Color("#2a3b3c"))
	draw_rect(Rect2(-1024, 36, 2480, 384), Color("#313938"))
	draw_rect(Rect2(-1024, 36, 2480, 6), Color("#717650"))
	for n in range(18):
		var x := -220.0 + n * 61.0
		draw_rect(Rect2(x, 39, 19, 3), Color("#565746"))
	_house(Vector2(15, 36), 123.0, Color("#7b715a"))
	_house(Vector2(274, 36), 93.0, Color("#696653"))
	_house(Vector2(500, 36), 82.0, Color("#696653"))
	for n in range(3):
		_torch(Vector2(80 + 267 * n, 31))
	_sign(Vector2(621, 36))


func _house(at: Vector2, width: float, wall: Color) -> void:
	draw_rect(Rect2(at + Vector2(-width / 2.0, -70), Vector2(width, 70)), wall)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-width / 2.0 - 12, -67), at + Vector2(0, -126), at + Vector2(width / 2.0 + 12, -67)]), Color("#373c3e"))
	draw_line(at + Vector2(-width / 2.0 - 13, -67), at + Vector2(width / 2.0 + 13, -67), Color("#242c31"), 4.0)
	draw_rect(Rect2(at + Vector2(-25, -26), Vector2(19, 26)), Color("#363331"))
	draw_rect(Rect2(at + Vector2(14, -48), Vector2(20, 16)), Color("#262827"))
	draw_rect(Rect2(at + Vector2(17, -45), Vector2(14, 10)), Color("#efbd75"))


func _cave() -> void:
	draw_rect(Rect2(-1300, -1450, 3200, 2300), Color("#181b25"))
	for n in range(14):
		var x := -600.0 + n * 144.0
		var depth := 20.0 + (n * 31 % 90)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 62, -250), Vector2(x + 74, -250), Vector2(x + 30, -133 + depth * 0.28), Vector2(x - 11, -140)]), Color("#262934"))
	draw_rect(Rect2(-350, -70, 1430, 48), Color("#202531"))
	for n in range(5):
		_torch(Vector2(65 + n * 141, -31))
	_sign(Vector2(525, -31))


func _torch(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-2, -33), Vector2(4, 33)), Color("#554b40"))
	draw_rect(Rect2(at + Vector2(-4, -43), Vector2(8, 12)), Color("#df8b54"))
	draw_rect(Rect2(at + Vector2(-1, -46), Vector2(4, 12)), Color("#ffd28e"))


func _sign(at: Vector2) -> void:
	var wood := Color("#725e48")
	draw_rect(Rect2(at + Vector2(-3, -31), Vector2(6, 31)), wood)
	draw_rect(Rect2(at + Vector2(-17, -40), Vector2(27, 15)), wood)
	draw_colored_polygon(PackedVector2Array([at + Vector2(9, -44), at + Vector2(24, -33), at + Vector2(9, -22)]), wood)
