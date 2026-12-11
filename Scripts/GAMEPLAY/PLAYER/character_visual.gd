extends Node2D
# CHANGED: class_name agar bisa dipakai sebagai tipe (mis. di TargetDummy.gd).
class_name CharacterVisual

@export var reference_size: float = 60.0
@export var character_scale: float = 1

# CHANGED: [CARD FLIP] Efek visual putar 180 derajat saat berganti arah. Hanya scale.x node ini.
@export_group("Card Flip")
# Matikan = kembali ke flip instan seperti sebelumnya.
@export var turn_enabled: bool = true
# Durasi total putaran (detik). Tahap A dan C masing-masing setengahnya.
@export_range(0.01, 2.0, 0.01) var turn_duration: float = 0.3
# Jarak skip di sekitar 90 derajat. 20 = menyusut sampai cos(80), lompat ke cos(100).
# Minimum 1.0 agar scale.x tidak pernah menyentuh 0.
@export_range(1.0, 170.0, 1.0) var flip_spacing_deg: float = 20.0


@onready var background: ColorRect = $VisualBackground
@onready var sprite: Sprite2D = $CharacterImage

var facing := 1

# CHANGED: input keyboard (A/D) hanya aktif jika node ini TIDAK berada di bawah group "enemy".
# Dengan begitu player tetap seperti sebelumnya, sedangkan dummy/AI tidak ikut terbalik oleh tombol A/D.
# TODO: jika arah player nanti dikontrol dari player.gd lewat set_facing(), hapus _process() dan flag ini.
var _keyboard_facing_enabled: bool = true

# CHANGED: [CARD FLIP] state flip.
var _turn_tween: Tween
var _is_turning: bool = false
# Besar scale.x normal (tanpa tanda), di-cache di _ready.
var _base_scale_x: float = 1.0


func _ready() -> void:
	adjust_visual()

	# CHANGED: [CARD FLIP] cache besar scale dasar.
	_base_scale_x = absf(scale.x)

	# CHANGED: tentukan apakah node ini membaca keyboard. Dimatikan juga di _process (set_process).
	_keyboard_facing_enabled = not _has_ancestor_in_group(&"enemy")
	set_process(_keyboard_facing_enabled)


func adjust_visual() -> void:
	var target_size := reference_size * character_scale

	# Kotak visual
	background.size = Vector2(target_size, target_size)
	background.position = Vector2(-target_size / 2.0, -target_size / 2.0)

	# Sprite
	if sprite.texture == null:
		return

	var texture_size := sprite.texture.get_size()

	if texture_size.x <= 0 or texture_size.y <= 0:
		return

	var scale_x := target_size / texture_size.x
	var scale_y := target_size / texture_size.y

	var fit_scale: float = minf(scale_x, scale_y)

	sprite.scale = Vector2(fit_scale, fit_scale)


# Flip INSTAN (dipakai dummy/AI dan fallback).
func set_facing(direction: int) -> void:
	# CHANGED: [CARD FLIP] batalkan flip yang sedang berjalan agar tidak bentrok.
	_cancel_turn()

	if direction > 0:
		facing = 1
	elif direction < 0:
		facing = -1

	scale.x = abs(scale.x) * facing


# CHANGED: [CARD FLIP] Flip animasi (card flip). Dipakai input player.
# Tahap A: scale.x menyusut ke cos(90 - half_spacing).
# Callback: lompat instan ke cos(90 + half_spacing) (sisi seberang).
# Tahap C: scale.x membesar ke +-base sesuai arah tujuan.
# Input arah berlawanan saat flip berjalan diabaikan.
# TODO: uji runtime: flip A->D dan D->A mulus, tidak ada scale.x = 0, hitbox/pedang tidak hilang.
func turn_to(direction: int) -> void:
	if direction == 0:
		return

	var new_facing: int = 1 if direction > 0 else -1

	if _is_turning or new_facing == facing:
		return

	if not turn_enabled:
		set_facing(new_facing)
		return

	_is_turning = true
	facing = new_facing

	var old_sign: float = -float(new_facing)
	var half_spacing: float = clampf(flip_spacing_deg, 1.0, 170.0) / 2.0
	var scale_start: float = cos(deg_to_rad(90.0 - half_spacing))
	var scale_end: float = cos(deg_to_rad(90.0 + half_spacing))
	var half_time: float = maxf(turn_duration, 0.01) / 2.0

	_turn_tween = create_tween()

	# Tahap A: menyusut (tanda masih sisi lama).
	_turn_tween.tween_property(self, "scale:x", old_sign * scale_start * _base_scale_x, half_time)
	# Lompat instan ke sisi seberang (scale_end negatif, dikali tanda lama = tanda baru).
	_turn_tween.tween_callback(_on_turn_midpoint.bind(old_sign * scale_end * _base_scale_x))
	# Tahap C: membesar ke ukuran penuh arah baru.
	_turn_tween.tween_property(self, "scale:x", float(new_facing) * _base_scale_x, half_time)
	_turn_tween.tween_callback(_on_turn_finished)


func _on_turn_midpoint(jump_scale_x: float) -> void:
	scale.x = jump_scale_x


func _on_turn_finished() -> void:
	_is_turning = false
	_turn_tween = null


func _cancel_turn() -> void:
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()

	_turn_tween = null
	_is_turning = false


# CHANGED: hanya berjalan jika _keyboard_facing_enabled (lihat _ready).
# CHANGED: [CARD FLIP] memakai turn_to() (animasi), bukan set_facing() (instan).
func _process(_delta: float) -> void:
	if not _keyboard_facing_enabled:
		return

	if Input.is_key_pressed(KEY_A):
		turn_to(-1)

	if Input.is_key_pressed(KEY_D):
		turn_to(1)


# CHANGED: true jika node ini atau ancestor-nya ada di group tertentu.
func _has_ancestor_in_group(group_name: StringName) -> bool:
	var node: Node = self

	while node != null:
		if node.is_in_group(group_name):
			return true

		node = node.get_parent()

	return false
