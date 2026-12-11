extends Node2D
class_name ShockwaveVfxPool

# CHANGED: file baru. Pool shockwave (pre-loading, tanpa membuat atau menghapus node saat battle).
#
# Struktur scene (ShockwaveVfxPool.tscn):
#   ShockwaveVfxPool (Node2D)  <- script ini
#   Saat game mulai, anak-anaknya dibuat otomatis: Shockwave_0, Shockwave_1, ... (semua INACTIVE).
#
# Letakkan pool sebagai child CombatTest (BUKAN di bawah player), di bawah daftar node
# agar digambar di atas karakter. Satu swing M2 bisa memakai sampai 4 shockwave
# (2 clash x A/B), jadi pool_size default 12.

# Scene shockwave (ShockwaveVfx.tscn). Root-nya harus memakai script ShockwaveVfx.gd.
@export var vfx_scene: PackedScene
@export_range(1, 64, 1) var pool_size: int = 12
@export var debug_print: bool = true

var _available: Array[ShockwaveVfx] = []


func _ready() -> void:
	if vfx_scene == null:
		print("ERROR: ShockwaveVfxPool - Vfx Scene kosong. Isi dengan ShockwaveVfx.tscn.")
		return

	for i in range(pool_size):
		var node: Node = vfx_scene.instantiate()
		var vfx: ShockwaveVfx = node as ShockwaveVfx

		if vfx == null:
			print("ERROR: ShockwaveVfxPool - root scene harus memakai script ShockwaveVfx.gd.")
			node.queue_free()
			return

		vfx.name = "Shockwave_%d" % i
		add_child(vfx)
		vfx.finished.connect(_return_vfx)
		_available.append(vfx)

	if debug_print:
		print("ShockwaveVfxPool siap: %d shockwave (semua INACTIVE)" % _available.size())

		if not _available[0].has_texture():
			print("WARNING: ShockwaveVfxPool - Sprite2D pada ShockwaveVfx.tscn belum punya tekstur.")


# Aktifkan satu shockwave dari pool. Return true jika berhasil.
# Jika pool habis, shockwave dilewati (tidak membuat node baru).
# TODO: verifikasi runtime: jumlah tersedia turun saat spawn dan pulih setelah animasi selesai.
func spawn(world_position: Vector2, radius: float, color: Color, duration: float, expand_speed: float, fade_speed: float) -> bool:
	if _available.is_empty():
		if debug_print:
			print("WARNING: ShockwaveVfxPool - pool habis, shockwave dilewati.")

		return false

	var vfx: ShockwaveVfx = _available.pop_back()
	vfx.play(world_position, radius, color, duration, expand_speed, fade_speed)

	return true


func get_available_count() -> int:
	return _available.size()


# Dipanggil lewat signal "finished" dari VFX.
func _return_vfx(vfx: ShockwaveVfx) -> void:
	if vfx == null or not is_instance_valid(vfx):
		return

	# Pengaman: jangan memasukkan VFX yang sama dua kali.
	if _available.has(vfx):
		return

	_available.append(vfx)
