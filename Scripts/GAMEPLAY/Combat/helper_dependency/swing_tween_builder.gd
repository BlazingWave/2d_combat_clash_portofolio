extends RefCounted
class_name SwingTweenBuilder

# CHANGED: [REFACTOR] Helper untuk menyusun rantai swing + recovery di Tween yang sudah ada.
# Tidak menyimpan state, tidak mengakses node selain yang di-pass sebagai parameter.
# Semua fungsi static.
#
# Tidak membuat Tween baru. Menyusun di Tween yang di-pass oleh pemanggil
# (create_tween() tetap dipanggil dari AttackController, jadi Tween terikat pada controller).
# Ini karena Godot Tween tidak bisa digabung setelah dibuat.
#
# Rantai yang disusun (identik di M1, M2, rebuild Slowdown):
#   swing (rotasi ke end_angle, durasi swing_time)
#   -> callback on_swing_ended
#   -> rotasi ke 0, durasi recovery_time
#   -> finished.connect(on_finished)
#
# Tidak mengubah Near-Clash Slowdown V4. Hanya menyatukan pola Tween yang sudah ada.
#
# CHANGED: [PSEUDO-3D] Parameter visual (WeaponVisualPivot) bersifat OPSIONAL.
#   visual == null -> rantai identik dengan sebelumnya.
#   Skew/scale berjalan PARALEL dengan tween rotasi di rantai Tween yang sama.
#   swing_skew dalam RADIAN (node.skew memakai radian; konversi dari derajat dilakukan pemanggil).
#   Hanya node visual yang disentuh. Hitbox / CollisionShape2D tidak pernah di-skew atau di-scale.


# Susun rantai swing + recovery di tween yang sudah ada.
# Parameter:
#   tween            : Tween yang sedang disusun (dari pemanggil).
#   pivot            : Node2D yang di-tween rotation_degrees.
#   end_angle        : sudut akhir swing (derajat).
#   swing_time       : durasi swing (detik). Pada rebuild Slowdown = sisa waktu swing.
#   recovery_time    : durasi recovery (detik).
#   on_swing_ended   : Callable tanpa argumen (biasanya _on_swing_ended.bind(instance_id, recovery_time)).
#   on_finished      : Callable tanpa argumen (biasanya _on_attack_finished).
#   visual           : (opsional) WeaponVisualPivot. null = tanpa efek pseudo-3D.
#   swing_skew       : (opsional) skew akhir swing, RADIAN.
#   swing_scale      : (opsional) scale akhir swing.
static func chain_swing_and_recovery(
		tween: Tween,
		pivot: Node2D,
		end_angle: float,
		swing_time: float,
		recovery_time: float,
		on_swing_ended: Callable,
		on_finished: Callable,
		visual: Node2D = null,
		swing_skew: float = 0.0,
		swing_scale: Vector2 = Vector2.ONE) -> void:
	var has_visual: bool = visual != null and is_instance_valid(visual)

	# Swing: sudut + skew + scale paralel. Pada rebuild Slowdown, skew/scale mulai dari
	# nilai saat itu menuju target dalam sisa waktu swing (efek tetap selesai di akhir swing).
	tween.tween_property(pivot, "rotation_degrees", end_angle, swing_time)

	if has_visual:
		tween.parallel().tween_property(visual, "skew", swing_skew, swing_time)
		tween.parallel().tween_property(visual, "scale", swing_scale, swing_time)

	tween.tween_callback(on_swing_ended)

	# Recovery: rotasi kembali ke 0 (seperti aslinya). Visual kembali netral paralel selama recovery.
	tween.tween_property(pivot, "rotation_degrees", 0.0, recovery_time)

	if has_visual:
		tween.parallel().tween_property(visual, "skew", 0.0, recovery_time)
		tween.parallel().tween_property(visual, "scale", Vector2.ONE, recovery_time)

	tween.finished.connect(on_finished)


# Susun rantai revert + recovery untuk Clash Lost.
# Catatan: angle_stop harus sudah di-set di pivot SEBELUM memanggil fungsi ini
# (pivot.rotation_degrees = angle_stop). Angle revert dilewati jika selisihnya <= 0.01.
# CHANGED: [PSEUDO-3D] visual (opsional) kembali ke skew 0.0 dan scale Vector2.ONE:
#   - ada revert : sinkron dengan Angle Revert (revert_duration).
#   - revert dilewati: paralel dengan tween recovery.
static func chain_revert_and_recovery(
		tween: Tween,
		pivot: Node2D,
		angle_stop: float,
		angle_final: float,
		revert_duration: float,
		recovery_time: float,
		on_finished: Callable,
		visual: Node2D = null) -> void:
	var has_visual: bool = visual != null and is_instance_valid(visual)
	var has_revert: bool = absf(angle_final - angle_stop) > 0.01

	if has_revert:
		tween.tween_property(pivot, "rotation_degrees", angle_final, revert_duration)

		if has_visual:
			tween.parallel().tween_property(visual, "skew", 0.0, revert_duration)
			tween.parallel().tween_property(visual, "scale", Vector2.ONE, revert_duration)

	tween.tween_property(pivot, "rotation_degrees", 0.0, recovery_time)

	# Tanpa revert, visual belum netral: kembalikan selama recovery.
	if has_visual and not has_revert:
		tween.parallel().tween_property(visual, "skew", 0.0, recovery_time)
		tween.parallel().tween_property(visual, "scale", Vector2.ONE, recovery_time)

	tween.finished.connect(on_finished)
