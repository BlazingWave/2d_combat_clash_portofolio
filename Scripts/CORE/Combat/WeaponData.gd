extends Resource
class_name WeaponData

@export_category("Weapon")
@export var weapon_name: String = ""

@export_category("Combo")
@export var attack_patterns: Array[AttackPattern] = []

# Base value senjata. Player stat bertindak sebagai modifier terhadap nilai ini.
# Field baru ini aman untuk .tres lama: yang belum tersimpan memakai default.
@export_category("Base Values")
# Skala dasar kekuatan serangan (dikalikan STR modifier).
@export_range(0.0, 1000.0, 0.1, "or_greater") var base_attack_force: float = 10.0
# 1.0 = durasi AttackPattern apa adanya (dikalikan Resilience modifier).
@export_range(0.05, 10.0, 0.01, "or_greater") var base_attack_speed: float = 1.0
# CHANGED: Biaya stamina M1 (dipakai di Stamina V1). Biaya M2 ada di m2_stamina_cost.
# Nilai placeholder, tuning lewat playtest.
@export_range(0.0, 1000.0, 0.1, "or_greater") var base_stamina_cost: float = 10.0
# Detik. 0.10 = nilai lama yang sebelumnya hard-coded di AttackController.
@export_range(0.0, 5.0, 0.01, "or_greater") var base_recovery: float = 0.10
# Belum dipakai (hanya disimpan sebagai data).
@export_range(0.0, 1000.0, 0.1, "or_greater") var weight: float = 1.0

# Field M2 dan Charged M2 (klik kanan).
# Field yang belum diisi di colossal_sword.tres memakai nilai default di bawah.

# M2 tidak punya combo: hanya pattern pertama (index 0) yang dipakai.
@export_group("M2 - Attack Pattern")
@export var m2_attack_patterns: Array[AttackPattern] = []

# Pengali terhadap nilai M1 (1.0 = sama dengan M1).
@export_group("M2 - Multiplier")
@export var m2_base_attack_multiplier: float = 1.0
@export var m2_base_attack_speed_multiplier: float = 1.0
@export var m2_base_recovery_multiplier: float = 1.0
@export var m2_base_clash_multiplier: float = 1.0

# Charge naik 0% ke 100% selama m2_charge_time detik.
# charge_multiplier = 1 + (m2_max_charge_bonus_multiplier - 1) x charge_fraction.
@export_group("M2 - Charge")
@export var m2_charge_time: float = 2.0
@export var m2_max_charge_bonus_multiplier: float = 2.5

# Shake di WeaponPivot.position. Amplitude = m2_shake_max_amplitude x charge_fraction.
@export_group("M2 - Shake")
@export var m2_shake_enabled: bool = true
@export var m2_shake_max_amplitude: float = 3.0
@export var m2_shake_frequency: float = 8.0

# Label persentase charge (dipakai M2ChargeIndicator).
@export_group("M2 - Label")
@export var m2_label_offset: Vector2 = Vector2(0, -20)
@export var m2_label_color: Color = Color.WHITE
@export var m2_label_font_size: int = 16

# CHANGED: Biaya stamina M2 (tap dan Charged M2, dipotong sekali saat swing dimulai).
# Nilai placeholder, tuning lewat playtest.
# TODO: verifikasi runtime: nilai default 20.0 dipakai jika colossal_sword.tres belum menyimpan field ini.
@export_group("M2 - Stamina")
@export_range(0.0, 1000.0, 0.1, "or_greater") var m2_stamina_cost: float = 20.0

# CHANGED: Splash Damage M2. Radius dalam piksel.
# M2 tap memakai m2_base_splash_radius; Charged M2 = lerp(base, max, charge_fraction).
# Splash_Dmax = DirectHit_FullDamage x m2_splash_damage_percent.
@export_group("M2 - Splash")
@export var m2_base_splash_radius: float = 200.0
@export var m2_max_splash_radius: float = 200.0
@export var m2_splash_damage_percent: float = 0.5

# CHANGED: Visual shockwave. Durasi dalam detik.
# expand_speed dan fade_speed = pangkat kurva (2.0 = kuadrat), bukan kecepatan linear.
@export_group("M2 - Shockwave Visual")
@export var m2_shockwave_duration: float = 0.3
@export var m2_shockwave_expand_speed: float = 2.0
@export var m2_shockwave_fade_speed: float = 2.0
