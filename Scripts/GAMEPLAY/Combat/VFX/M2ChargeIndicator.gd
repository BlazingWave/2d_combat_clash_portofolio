extends Control
class_name M2ChargeIndicator

# CHANGED: file baru. Indikator persentase charge M2 (teks "50%").
# - Tampil HANYA saat state M2_CHARGE (membaca AttackController.is_m2_charging()).
# - Posisi mengikuti WeaponPivot (posisi dunia) + m2_label_offset dari WeaponData.
#   Label TIDAK ikut berputar agar teks tetap terbaca saat pose windup miring atau flip.
# - Warna dan ukuran font dari WeaponData (m2_label_color, m2_label_font_size).
#
# Struktur scene (M2ChargeIndicator.tscn):
#   M2ChargeIndicator (Control)  <- script ini
#   └── Label                    <- nama node harus persis "Label"
#
# Letakkan sebagai child CombatTest (BUKAN di bawah player atau CanvasLayer), dan di posisi
# paling bawah daftar node agar digambar di atas karakter.

@export var attack_controller: AttackController
@export var indicator_z_index: int = 100

var _was_charging: bool = false

@onready var _label: Label = $Label


func _ready() -> void:
	z_index = indicator_z_index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visible = false


# TODO: verifikasi runtime: label muncul saat charge, naik dari 0% ke 100%, hilang saat lepas.
func _process(_delta: float) -> void:
	if attack_controller == null or attack_controller.weapon_pivot == null or attack_controller.weapon_data == null:
		visible = false
		_was_charging = false
		return

	if not attack_controller.is_m2_charging():
		visible = false
		_was_charging = false
		return

	var weapon: WeaponData = attack_controller.weapon_data

	# Terapkan gaya label hanya saat charge baru dimulai.
	if not _was_charging:
		_label.add_theme_color_override("font_color", weapon.m2_label_color)
		_label.add_theme_font_size_override("font_size", weapon.m2_label_font_size)
		_was_charging = true

	_label.text = "%d%%" % roundi(attack_controller.get_m2_charge_percentage())

	# Pusatkan label pada titik (posisi WeaponPivot di dunia + offset).
	_label.position = -_label.size / 1.2
	global_position = attack_controller.weapon_pivot.global_position + weapon.m2_label_offset
	visible = true
