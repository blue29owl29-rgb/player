extends Control

func play(anim):
	if anim == "heal":
		$AnimatedSprite2D.play("heal")
		await get_child(0).animation_finished
		$AnimatedSprite2D.play("normal")
	elif anim == "lose hearts":
		$AnimatedSprite2D.play("lose hearts")
		await get_child(0).animation_finished
		$AnimatedSprite2D.play("normal")
