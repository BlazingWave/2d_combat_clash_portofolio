extends CanvasLayer
class_name StatHud

## HUD read-only untuk menampilkan Effective % (STR / RES / STA).
## Menampilkan nilai yang sudah terpengaruh stamina penalty
## (via PlayerStats.get_effective_percentages()).
## Fase 1: tidak ada interaksi. Panel interaktif = Fase 2 (task terpisah).

@export var player_stats: PlayerStats

@onready var _str_label: Label = $PanelContainer/VBoxContainer/StrLabel
@onready var _res_label: Label = $PanelContainer/VBoxContainer/ResLabel
@onready var _sta_label: Label = $PanelContainer/VBoxContainer/StaLabel


func _ready() -> void:
	if not is_instance_valid(player_stats):
		push_warning("StatHud: player_stats belum di-wire di Inspector (atau invalid)")
		return

	player_stats.distribution_changed.connect(_on_distribution_changed)
	player_stats.stamina_changed.connect(_on_stamina_changed)
	_refresh()


func _on_distribution_changed() -> void:
	_refresh()


func _on_stamina_changed(_current: float, _max_value: float) -> void:
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(player_stats):
		return

	# TODO: verifikasi key Dictionary ("str", "res", "sta") di PlayerStats.get_effective_percentages()
	var eff: Dictionary = player_stats.get_effective_percentages()
	_str_label.text = "STR: %.1f%%" % eff["str"]
	_res_label.text = "RES: %.1f%%" % eff["res"]
	_sta_label.text = "STA: %.1f%%" % eff["sta"]
