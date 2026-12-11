extends Node2D
class_name ClashVfx

# CHANGED: file baru. VFX Clash tahap 1: flash tunggal (satu tekstur).
# Tanpa partikel, shockwave, atau ripple.
# Satu node = satu instance VFX di dalam pool (ClashVfxPool).
#
# State:
#   INACTIVE : hidden dan tidak diproses (menunggu di pool)
#   ACTIVE   : visible dan dianimasikan oleh Tween
#
# Setelah animasi selesai, VFX kembali INACTIVE dan mengirim signal "finished"
# agar pool mengembalikannya ke daftar yang tersedia.
#
# Struktur scene (clash_vfx.tscn):   # CHANGED: ditambah node Visual
#   ClashVfx (Node2D)      <- script ini. Transform root = transform hitbox (tidak dianimasikan)
#   └── Visual (Node2D)    <- animasi scale (multiplier) dan warna di sini
#       └── Sprite2D       <- nama persis "Sprite2D"; isi tekstur di Inspector

signal finished(vfx: ClashVfx)

enum State {
	INACTIVE,
	ACTIVE
}

# Parameter animasi. Nilai default dari briefing, boleh di-tuning di Inspector.
@export var flash_duration: float = 0.08
@export var flash_scale_start: float = 1.0
@export var flash_scale_end: float = 1.5
@export var flash_alpha_start: float = 1.0
@export var flash_alpha_end: float = 0.0

var state: State = State.INACTIVE

var _tween: Tween
# ID pemutaran: mengabaikan signal tween yang sudah digantikan play() berikutnya.
var _play_id: int = 0

# CHANGED: Sprite2D sekarang child dari Visual. Visual dipakai untuk animasi scale dan warna.
@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite2D


func _ready() -> void:
	_set_inactive()


func has_texture() -> bool:
	return _sprite != null and _sprite.texture != null


func is_active() -> bool:
	return state == State.ACTIVE


# CHANGED: aktifkan VFX dengan FULL transform hitbox (posisi, rotasi, scale termasuk flip).
# Skala akhir di layar = hitbox.scale x multiplier, yaitu:
#   root (transform hitbox)  x  Visual (flash_scale_start -> flash_scale_end).
# TODO: verifikasi runtime: VFX menempel di hitbox pada berbagai angle, flip kiri/kanan,
#       dan scale hitbox; lalu hilang setelah flash_duration dan kembali ke pool.
func play(world_transform: Transform2D, color: Color) -> void:
	_kill_tween()
	_play_id += 1
	var play_id: int = _play_id

	state = State.ACTIVE
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true

	# CHANGED: root mengikuti transform hitbox di dunia. Root TIDAK dianimasikan.
	global_transform = world_transform

	# CHANGED: animasi scale hanya di Visual, berupa multiplier (default 1.0 -> 1.5).
	# Scale hitbox sudah dibawa oleh root, jadi TIDAK dikalikan lagi di sini.
	# Dikalikan dua kali akan membuat scale kuadrat dan membatalkan flip.
	_visual.scale = Vector2.ONE * flash_scale_start

	# Warna (rgb) dari parameter, alpha dari flash_alpha_start. Warna di Visual.
	_visual.modulate = Color(color.r, color.g, color.b, flash_alpha_start)

	var duration: float = _safe_duration(flash_duration)

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_visual, "scale", Vector2.ONE * flash_scale_end, duration)
	_tween.tween_property(_visual, "modulate:a", flash_alpha_end, duration)
	_tween.finished.connect(_on_tween_finished.bind(play_id))


func _on_tween_finished(play_id: int) -> void:
	# Abaikan jika play() sudah dipanggil lagi.
	if play_id != _play_id:
		return

	_finish()


# Kembalikan VFX ke pool: INACTIVE lalu kirim signal.
func _finish() -> void:
	_tween = null
	_set_inactive()
	finished.emit(self)


func _set_inactive() -> void:
	state = State.INACTIVE
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	_tween = null


# Technical safety: durasi tidak boleh NaN, Infinity, atau negatif.
func _safe_duration(value: float) -> float:
	if is_nan(value) or is_inf(value):
		return 0.0

	return maxf(value, 0.0)
