extends Node2D
class_name ClashVfxPool

# CHANGED: file baru. Pool VFX Clash (pre-loading, tanpa membuat atau menghapus node saat battle).
#
# Struktur scene (clash_vfx_pool.tscn):
#   ClashVfxPool (Node2D)  <- script ini
#   Saat game mulai, anak-anaknya dibuat otomatis: VFX_0, VFX_1, ... (semua INACTIVE).
#
# Letakkan pool sebagai child CombatTest (BUKAN di bawah player), dan di posisi paling
# bawah daftar node agar digambar di atas karakter.

# Scene VFX (clash_vfx.tscn). Root-nya harus memakai script clash_vfx.gd.
@export var vfx_scene: PackedScene
@export_range(1, 64, 1) var pool_size: int = 10
@export var debug_print: bool = true

var _available: Array[ClashVfx] = []


func _ready() -> void:
	if vfx_scene == null:
		print("ERROR: ClashVfxPool - Vfx Scene kosong. Isi dengan clash_vfx.tscn.")
		return

	for i in range(pool_size):
		var node: Node = vfx_scene.instantiate()
		var vfx: ClashVfx = node as ClashVfx

		if vfx == null:
			print("ERROR: ClashVfxPool - root scene VFX harus memakai script clash_vfx.gd.")
			node.queue_free()
			return

		vfx.name = "VFX_%d" % i
		add_child(vfx)
		vfx.finished.connect(_return_vfx)
		_available.append(vfx)

	if debug_print:
		print("ClashVfxPool siap: %d VFX (semua INACTIVE)" % _available.size())

		if not _available[0].has_texture():
			print("WARNING: ClashVfxPool - Sprite2D pada clash_vfx.tscn belum punya tekstur.")


# CHANGED: aktifkan satu VFX dari pool dengan transform dunia (global) hitbox dan warna tertentu.
# Return true jika berhasil. Jika pool habis, VFX dilewati (tidak membuat node baru).
# TODO: verifikasi runtime: jumlah tersedia turun satu saat spawn dan pulih setelah flash selesai.
func spawn(world_transform: Transform2D, color: Color) -> bool:
	if _available.is_empty():
		if debug_print:
			print("WARNING: ClashVfxPool - pool habis, VFX dilewati.")

		return false

	var vfx: ClashVfx = _available.pop_back()
	vfx.play(world_transform, color)

	return true


func get_available_count() -> int:
	return _available.size()


# Dipanggil lewat signal "finished" dari VFX.
func _return_vfx(vfx: ClashVfx) -> void:
	if vfx == null or not is_instance_valid(vfx):
		return

	# Pengaman: jangan memasukkan VFX yang sama dua kali.
	if _available.has(vfx):
		return

	_available.append(vfx)
