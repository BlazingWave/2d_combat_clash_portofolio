extends Resource
class_name AttackPattern

enum AttackDirection {
	FORWARD,
	BACKWARD,
	AIM,
	FIXED
}

@export_category("Movement")
@export var start_angle: float = -60.0
@export var end_angle: float = 60.0
@export var duration: float = 0.3
@export var direction: AttackDirection = AttackDirection.FORWARD

@export_category("Timing")
@export var start_delay: float = 0.0

# Slide WeaponHolder. BUKAN phase baru: slide berjalan paralel dengan windup dan swing.
# - Offset relatif terhadap base position WeaponHolder (bukan penambahan kumulatif).
# - Durasi adalah durasi dasar. Durasi akhir = durasi dasar / attack speed.
# - Attack speed (RES) hanya mengubah durasi, tidak mengubah jarak slide.
# - Default nol: tidak ada slide sampai diisi.
@export_category("Slide (WeaponHolder)")
@export var windup_slide_offset: Vector2 = Vector2.ZERO
@export_range(0.0, 5.0, 0.01, "or_greater") var windup_slide_duration: float = 0.0
@export var swing_slide_offset: Vector2 = Vector2.ZERO
@export_range(0.0, 5.0, 0.01, "or_greater") var swing_slide_duration: float = 0.0

# CHANGED: [PSEUDO-3D] Visual saja. Skew dalam DERAJAT (dikonversi ke radian di AttackController).
@export_category("Pseudo-3D Visual")
@export var windup_skew: float = 0.0
@export var windup_scale: Vector2 = Vector2.ONE
@export var swing_skew: float = 0.0
@export var swing_scale: Vector2 = Vector2.ONE
