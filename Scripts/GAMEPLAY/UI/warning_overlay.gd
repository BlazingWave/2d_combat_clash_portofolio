extends CanvasLayer
class_name WarningOverlay

@onready var _label: Label = $PanelContainer/VBoxContainer/Label
@onready var _button: Button = $PanelContainer/VBoxContainer/Button

func _ready() -> void:
	hide()
	_button.pressed.connect(queue_free)

func show_msg(text: String) -> void:
	_label.text = text
	show()
