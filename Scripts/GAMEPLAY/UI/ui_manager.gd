extends Node

# Menggunakan @export agar aman jika node dipindah-pindah di Scene tree
@export var stat_panel: PanelContainer
@export var stat_hud: CanvasLayer

func _ready() -> void:
	# Mengubah kondisi awal: Panel muncul duluan, HUD disembunyikan
	if stat_panel:
		stat_panel.visible = true
	if stat_hud:
		stat_hud.visible = false

func _unhandled_input(event: InputEvent) -> void:
	# Saat tombol C atau Esc ditekan, tukar visibilitas
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_C and event.pressed and not event.echo):
		if stat_panel and stat_hud:
			stat_panel.visible = !stat_panel.visible
			stat_hud.visible = !stat_panel.visible
