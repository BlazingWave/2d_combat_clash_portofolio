extends Node2D
class_name ShockwaveVfx

# CHANGED: file baru. Satu instance shockwave (ring) di dalam pool (ShockwaveVfxPool).
#
# Struktur scene (ShockwaveVfx.tscn):
#   ShockwaveVfx (Node2D)  <- script ini. Hanya diposisikan di dunia, tidak dianimasikan.
#   └── Visual (Node2D)    <- animasi scale dan warna di sini
#       └── Sprite2D       <- nama persis "Sprite2D"; isi tekstur ring (lingkaran penuh, di-center)
#
# Animasi selama `duration`, p = progress 0..1:
#   scale = target_scale x (1 - (1 - p)^expand_speed)   (ease-out; target_scale = radius / radius_tekstur)
#   alpha = (1 - p)^fade_speed
# Asumsi: ring mengisi lebar tekstur penuh (tepi ring = tepi gambar).

signal finished(vfx: ShockwaveVfx)

enum State {
	INACTIVE,
	ACTIVE
}

# Dipakai jika tekstur belum diisi (piksel). Hanya fallback.
const FALLBACK_TEXTURE_RADIUS: float = 64.0

var state: State = State.INACTIVE

var _tween: Tween
var _play_id: int = 0
var _target_scale: float = 1.0
var _expand_power: float = 1.0
var _fade_power: float = 1.0
var _base_color: Color = Color.WHITE

@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite2D


func _ready() -> void:
	_set_inactive()


func has_texture() -> bool:
	return _sprite != null and _sprite.texture != null


func is_active() -> bool:
	return state == State.ACTIVE


# Aktifkan shockwave di posisi dunia dengan radius akhir (piksel).
# TODO: verifikasi runtime: ring membesar sampai radius splash, memudar, lalu kembali ke pool.
func play(world_position: Vector2, radius: float, color: Color, duration: float, expand_speed: float, fade_speed: float) -> void:
	_kill_tween()
	_play_id += 1
	var play_id: int = _play_id

	state = State.ACTIVE
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true

	global_transform = Transform2D(0.0, world_position)

	_base_color = color
	_expand_power = maxf(_finite_or(expand_speed, 1.0), 0.01)
	_fade_power = maxf(_finite_or(fade_speed, 1.0), 0.01)
	_target_scale = _get_target_scale(maxf(_finite_or(radius, 0.0), 0.0))

	_apply_progress(0.0)

	var safe_duration: float = _safe_duration(duration)

	# Durasi nol: tampilkan akhir animasi lalu langsung selesai.
	if safe_duration <= 0.0:
		_finish()
		return

	_tween = create_tween()
	_tween.tween_method(_apply_progress, 0.0, 1.0, safe_duration)
	_tween.finished.connect(_on_tween_finished.bind(play_id))


func _apply_progress(progress: float) -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - p, _expand_power)
	var alpha: float = pow(1.0 - p, _fade_power)

	_visual.scale = Vector2.ONE * _target_scale * eased
	_visual.modulate = Color(_base_color.r, _base_color.g, _base_color.b, _base_color.a * alpha)


func _get_target_scale(radius: float) -> float:
	var texture_radius: float = FALLBACK_TEXTURE_RADIUS

	if has_texture():
		texture_radius = maxf(float(_sprite.texture.get_width()) * 0.5, 1.0)

	return radius / texture_radius


func _on_tween_finished(play_id: int) -> void:
	# Abaikan jika play() sudah dipanggil lagi.
	if play_id != _play_id:
		return

	_finish()


# Kembalikan ke pool: INACTIVE lalu kirim signal.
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


func _finite_or(value: float, fallback: float) -> float:
	if is_nan(value) or is_inf(value):
		return fallback

	return value
