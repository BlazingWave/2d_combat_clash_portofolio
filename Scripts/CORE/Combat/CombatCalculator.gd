extends RefCounted
class_name CombatCalculator

# VERSI: eksperimen formula damage dengan faktor RES (RES_DAMAGE_WEIGHT = 0.5)
# ditambah formula Clash Force (hanya fungsi matematika, belum ada trigger Clash).
# Baris yang berubah dari versi STR-only ditandai "# CHANGED:".
# Penanda CHANGED pada ClashForce (header) dan calculate_clash_force adalah perubahan
# terbaru; penanda CHANGED lain berasal dari versi sebelumnya (faktor RES).
# Bagian yang perlu diuji di Godot ditandai "# TODO: verifikasi runtime".
#
# Kumpulan rumus combat. Tanpa node, tanpa state.
# Semua fungsi static, panggil langsung. Contoh:
#   CombatCalculator.calculate_attack_force(weapon, distribution)
#
# EKSPERIMEN FORMULA BASE STAT (bukan balancing final):
#   Persentase STR dan Resilience dipakai MENTAH (tidak dinormalisasi).
#   rate = max(persen / 50, 0.05). 50% = netral (x1.0), 100% = x2.0, 25% = x0.5.
#
#   STRRate (sigma) = rate(STR%)
#   RESRate (rho)   = rate(RES%)
#
#   Final Damage = BaseAttackForce x sigma x [1 + RES_DAMAGE_WEIGHT x (rho - 1)]   # CHANGED:
#   Recovery     = BaseRecovery / sigma             (STR saja)
#   Attack Speed = BaseAttackSpeed x rho            (RES saja)
#   Momentum     = rho                              (hanya nilai, TIDAK dipakai damage)
#   ClashForce   = BaseAttackForce x rho x (0.5 + 0.5 x sigma)   # CHANGED:
#                  (hanya formula, terpisah dari damage normal, belum ada trigger)
#
# Jika distribution kosong, modifier netral (1.0) dipakai
# supaya combat tetap berjalan.

# Persentase stat yang dianggap netral (rate = 1.0).
const NEUTRAL_STAT_PERCENT: float = 50.0

# Batas teknis agar tidak terjadi pembagian dengan nol atau durasi tak hingga.
# Bukan parameter balancing. Rate 0.05 = durasi paling lama 20x durasi base.
const MIN_STAT_RATE: float = 0.05

# Batas bawah attack speed untuk mencegah pembagian dengan nol.
const MIN_ATTACK_SPEED: float = 0.05

# CHANGED: konstanta baru. Bobot pengaruh RES pada damage.
# - 0.5 adalah EKSPERIMEN, bukan nilai final. Untuk mengubah bobot, edit konstanta ini saja.
# - factor = 1 + RES_DAMAGE_WEIGHT x (rho - 1). RES hanya "menarik" damage setengah
#   dari kekuatan penuhnya.
# - Damage sengaja TIDAK dikali RES penuh agar identitas build tetap terjaga:
#   bobot 1.0 membuat Power dan Speed sama-sama 30 damage (base 30),
#   bobot 0.0 kembali ke formula lama (STR saja).
# - Bobot di atas sekitar 1.053 membuat faktor bisa negatif pada rho minimum 0.05.
#   get_res_damage_factor sudah dijaga agar tidak di bawah 0.
# TODO: verifikasi runtime dengan bobot 0.0 (damage 60 / 30 / 15) dan 1.0 (30 / 30 / 30).
const RES_DAMAGE_WEIGHT: float = 0.5


# Rate = persen stat / persen netral.
# 50% -> 1.0, 100% -> 2.0, 25% -> 0.5. Dibatasi minimal MIN_STAT_RATE.
static func get_stat_rate(percent: float) -> float:
	var rate: float = _finite_or(percent / NEUTRAL_STAT_PERCENT, 1.0)

	return maxf(rate, MIN_STAT_RATE)


# STR: pengali Damage Output = rate STR (sigma). Hanya STR, tanpa RES.
static func get_str_damage_modifier(
	distribution: StatDistribution
) -> float:
	if distribution == null:
		return 1.0

	return get_stat_rate(distribution.str_percent)


# CHANGED: fungsi baru.
# Faktor damage dari Resilience = 1 + RES_DAMAGE_WEIGHT x (rho - 1).
# Ini pengali damage KELUAR, bukan mitigasi atau ketahanan.
# Terpisah dari Momentum: Momentum tidak pernah masuk ke damage.
# TODO: verifikasi runtime: RES 25% = 0.750, RES 50% = 1.000, RES 100% = 1.500.
static func get_res_damage_factor(
	distribution: StatDistribution
) -> float:
	if distribution == null:
		return 1.0

	var rho: float = get_stat_rate(distribution.resilience_percent)
	var factor: float = 1.0 + RES_DAMAGE_WEIGHT * (rho - 1.0)

	# Guard: cegah faktor negatif (damage negatif akan "menyembuhkan" target).
	return maxf(_finite_or(factor, 1.0), 0.0)


# STR: pengali DURASI recovery = 1 / rate STR.
# 50% -> 1.0, 100% -> 0.5 (lebih cepat), 25% -> 2.0 (lebih lambat).
static func get_str_recovery_modifier(
	distribution: StatDistribution
) -> float:
	if distribution == null:
		return 1.0

	return 1.0 / get_stat_rate(distribution.str_percent)


# Resilience: rate untuk attack speed (windup, swing, dan durasi slide).
static func get_resilience_speed_modifier(
	distribution: StatDistribution
) -> float:
	if distribution == null:
		return 1.0

	return get_stat_rate(distribution.resilience_percent)


# Momentum Multiplier = rate Resilience (rho).
# Hanya nilai yang disediakan untuk sistem berikutnya.
# TIDAK dipakai pada perhitungan damage (damage memakai get_res_damage_factor).
static func get_momentum_multiplier(
	distribution: StatDistribution
) -> float:
	if distribution == null:
		return 1.0

	return get_stat_rate(distribution.resilience_percent)


# CHANGED: damage sekarang juga dikali faktor RES. Signature tidak berubah.
# Final Damage = BaseAttackForce x sigma x [1 + RES_DAMAGE_WEIGHT x (rho - 1)].
# Contoh (base 30): Power 100/25 = 45.0, Balanced 50/50 = 30.0, Speed 25/100 = 22.5.
# TODO: verifikasi runtime: Final Damage 45 / 30 / 22.5 untuk tiga build.
static func calculate_attack_force(
	weapon: WeaponData,
	distribution: StatDistribution
) -> float:
	if weapon == null:
		return 0.0

	var damage: float = weapon.base_attack_force * get_str_damage_modifier(distribution) * get_res_damage_factor(distribution)

	return maxf(_finite_or(damage, 0.0), 0.0)


# Final Attack Speed = Weapon Base Speed x rate Resilience.
static func calculate_attack_speed(
	weapon: WeaponData,
	distribution: StatDistribution
) -> float:
	if weapon == null:
		return 1.0

	var speed: float = weapon.base_attack_speed * get_resilience_speed_modifier(distribution)

	return maxf(_finite_or(speed, 1.0), MIN_ATTACK_SPEED)


# Effective Recovery = Weapon Base Recovery / rate STR.
# Sengaja TIDAK menerima attack speed atau Resilience sebagai input.
static func calculate_recovery_duration(
	weapon: WeaponData,
	distribution: StatDistribution
) -> float:
	if weapon == null:
		return 0.0

	var duration: float = maxf(weapon.base_recovery, 0.0) * get_str_recovery_modifier(distribution)

	return maxf(_finite_or(duration, 0.0), 0.0)


# CHANGED: fungsi baru untuk Clash Force (eksperimen).
# Formula: rho x (0.5 + 0.5 x sigma).
# Terpisah dari damage normal.
# Menggunakan base_attack_force sebagai basis (belum ada WeaponClashMultiplier).
# Contoh (base 30): Power 22.5, Balanced 30.0, Speed 45.0.
# TODO: verifikasi runtime — target 22.5 / 30.0 / 45.0.
# Hanya fungsi matematika. Belum ada trigger Clash, angle revert, stamina, atau damage telak.
static func calculate_clash_force(
	weapon: WeaponData,
	distribution: StatDistribution
) -> float:
	if weapon == null:
		return 0.0

	# Tanpa distribution: modifier netral (1.0).
	var sigma: float = 1.0
	var rho: float = 1.0

	if distribution != null:
		sigma = get_stat_rate(distribution.str_percent)
		rho = get_stat_rate(distribution.resilience_percent)

	var clash_mult: float = rho * (0.5 + 0.5 * sigma)
	clash_mult = maxf(_finite_or(clash_mult, 0.0), 0.0)

	var force: float = weapon.base_attack_force * clash_mult

	return maxf(_finite_or(force, 0.0), 0.0)


# Mengganti NaN atau Infinity dengan nilai aman.
static func _finite_or(value: float, fallback: float) -> float:
	if is_nan(value) or is_inf(value):
		return fallback

	return value
