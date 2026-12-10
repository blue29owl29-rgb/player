extends Control

@onready var settings: Button = $Panel/Button2
@onready var credits: Button = $Panel/Button3


func _ready() -> void:
	settings.pressed.connect(_settings)
	credits.pressed.connect(_credits)
	$Panel/Button.grab_focus()


func _settings() -> void:
	var modes := [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_WINDOWED]
	var dialog := ConfirmationDialog.new()
	dialog.title = "الإعدادات"
	dialog.dialog_text = "الحركة: A / D أو العصا اليسرى\nالقفز: Space أو A باليد | الاندفاع: Q أو RT\nالسيف: F أو زر الفأرة اليسار أو X باليد\nالتصويب: ↑ / ↓ أو العصا اليسرى\nتشارج: زر الفأرة اليمين أو Y باليد\nالباري: اضرب بالسيف قبل ضربة العدو مباشرة\nإيقاف: Esc أو Back باليد"
	dialog.ok_button_text = "تمام"
	dialog.cancel_button_text = "إغلاق"
	dialog.add_button("تبديل ملء الشاشة", true, "screen")
	dialog.custom_action.connect(func(_action: StringName) -> void:
		var mode := 1 if DisplayServer.window_get_mode() == modes[0] else 0
		DisplayServer.window_set_mode(modes[mode])
	)
	_present(dialog)


func _credits() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "من نحن"
	dialog.dialog_text = "رمال النسيان\nلعبة من لغز studio\nنسخة الديمو"
	dialog.ok_button_text = "رجوع"
	_present(dialog)


func _present(dialog: AcceptDialog) -> void:
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
