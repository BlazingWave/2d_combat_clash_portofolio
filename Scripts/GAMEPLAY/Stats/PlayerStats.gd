extends Node
class_name PlayerStats

# VERSI: debug damage dengan faktor RES (RES_DAMAGE_WEIGHT di CombatCalculator).
# CHANGED: Stamina System V1 (state, regen, konsumsi, penalti lewat distribusi efektif).
# CHANGED: Stat Distribution V1 Anchor-Only (layer multiplier anchor + slot buff dormant).
# Baris yang berubah ditandai "# CHANGED:". Bagian uji ditandai "# TODO:".
#
# Pemegang stat distribution milik player. Letakkan sebagai child node player.
# Tidak menyimpan hasil hitungan formula (tanpa cache), jadi nilai selalu mengikuti
# isi StatDistribution saat ini.

# CHANGED: dikirim setiap stamina berubah (konsumsi dan regen). min = get_stamina_min().
signal stamina_changed(current: float, max_value: float)

# CHANGED: [DIST V1] dikirim setiap _str_mult / _res_mult / _sta_mult berubah.
signal distribution_changed()

@export var stat_distribution: StatDistribution

# CHANGED: [DIST V1] anchor tunggal. Nilai valid: "STR" | "RES" | "STA".
@export_group("Stat Distribution V1")
@export var anchor: String = "STR"

# CHANGED: Stamina V1. Nilai di bawah adalah eksperimen, tuning lewat Inspector.
@export_group("Stamina")
@export var stamina_max: float = 100.0
# Regen konstan, persen dari stamina_max per detik. Tetap jalan saat stamina negatif.
@export_range(0.0, 100.0, 0.5) var stamina_regen_percent_per_second: float = 10.0
# Pengali STR dan RES efektif saat stamina < 0 (0.8 ringan, 0.5 berat). Fixed, bukan progresif.
@export_range(0.1, 1.0, 0.05) var stamina_penalty_multiplier: float = 0.8
@export var debug_print_stamina: bool = true
# CHANGED: [STAMINA] porsi zona negatif terhadap stamina_max (0.30 = min -30 saat max 100).
# 0.0 = tanpa exhaustion (stamina tidak boleh di bawah 0). Dipakai juga oleh HUD untuk lebar zona negatif.
@export_range(0.0, 1.0, 0.001) var stamina_negative_zone_ratio: float = 0.30

# CHANGED: state stamina runtime. Diisi penuh di _ready().
var stamina_current: float = 100.0
# CHANGED: salinan StatDistribution untuk penalti/multiplier (dibuat lazy, hanya saat dibutuhkan).
var _effective_distribution: StatDistribution = null

# CHANGED: [DIST V1] distribution multiplier (dihitung dari anchor). Product selalu 1.0.
var _str_mult: float = 1.0
var _res_mult: float = 1.0
var _sta_mult: float = 1.0

# CHANGED: [DIST V1] buff layer. DORMANT di V1 (selalu 1.0, belum ada yang menulis).
var _buff_str_mult: float = 1.0
var _buff_res_mult: float = 1.0
var _buff_sta_mult: float = 1.0

# CHANGED: [DIST V2] State Free Mode (Bypass constraint product = 1.0)
var _free_mode: bool = false
var _auto_free_mode: bool = false


func _ready() -> void:
	# CHANGED: inisialisasi stamina sebelum guard lain, agar tetap jalan walau config kosong.
	stamina_current = stamina_max
	stamina_changed.emit(stamina_current, stamina_max)

	if stat_distribution == null:
		print("ERROR: PlayerStats - StatDistribution kosong")
		return

	# CHANGED: [DIST V2] Auto Free Mode.
	if not stat_distribution.is_product_valid():
		print("NOTE: Base distribution bukan 50/50/50. Auto Free Mode diaktifkan.")
		_auto_free_mode = true
		_free_mode = true
		# Fix double-count: Mult awal 1.0 agar effective = base_percent.
		_str_mult = 1.0
		_res_mult = 1.0
		_sta_mult = 1.0
		distribution_changed.emit()
	else:
		reset_distribution()

# CHANGED: regen berbasis delta. Tidak melebihi stamina_max.
func _process(delta: float) -> void:
	var max_value: float = maxf(stamina_max, 1.0)

	if stamina_current >= max_value:
		return

	var was_negative: bool = stamina_current < 0.0
	var regen: float = max_value * (stamina_regen_percent_per_second / 100.0) * delta

	stamina_current = minf(stamina_current + regen, max_value)
	stamina_changed.emit(stamina_current, max_value)

	if debug_print_stamina:
		if was_negative and stamina_current >= 0.0:
			print("STAMINA REGEN | keluar dari exhaustion | stamina %.2f / %.1f | penalti OFF" % [stamina_current, max_value])
		elif stamina_current >= max_value:
			print("STAMINA REGEN | penuh | stamina %.2f / %.1f" % [stamina_current, max_value])


# ================================================================
# CHANGED: [DIST V1] Anchor API
# ================================================================

# CHANGED: [DIST V2] Set anchor baru (Keep Value). Multiplier tidak di-reset.
func set_anchor(new_anchor: String) -> void:
	if new_anchor not in ["STR", "RES", "STA"]:
		push_warning("PlayerStats.set_anchor: invalid anchor '%s'" % new_anchor)
		return

	anchor = new_anchor
	distribution_changed.emit()


# Set nilai anchor (via slider). Clamp [0.5, 2.0]. Dua stat lain di-recompute.
func set_anchor_value(value: float) -> void:
	# CHANGED: [DIST V2] Guard Free Mode
	if _free_mode:
		return
		
	var safe_value: float = value
	if is_nan(safe_value) or is_inf(safe_value):
		return

	var clamped: float = clampf(safe_value, 0.5, 2.0)
	_recompute_from_anchor(clamped)


# Reset semua multiplier ke 1.0 (setara 50/50/50).
func reset_distribution() -> void:
	_str_mult = 1.0
	_res_mult = 1.0
	_sta_mult = 1.0
	distribution_changed.emit()


# Query: base distribution (view, jangan diubah dari luar).
func get_base_distribution() -> StatDistribution:
	return stat_distribution


# Query: distribution multiplier saat ini.
func get_dist_multipliers() -> Dictionary:
	return {"str": _str_mult, "res": _res_mult, "sta": _sta_mult}


# Query: persen efektif (base x dist x buff x penalti). Penalti hanya STR/RES.
func get_effective_percentages() -> Dictionary:
	if stat_distribution == null:
		return {"str": 0.0, "res": 0.0, "sta": 0.0}

	var penalty: float = get_stamina_multiplier()

	return {
		"str": stat_distribution.str_percent * _str_mult * _buff_str_mult * penalty,
		"res": stat_distribution.resilience_percent * _res_mult * _buff_res_mult * penalty,
		"sta": stat_distribution.stamina_percent * _sta_mult * _buff_sta_mult,
	}


# CHANGED: [DIST V2] API Secondary Value (Normal Mode).
# stat: "STR", "RES", atau "STA". value: multiplier (0.5 - 2.0).
func set_secondary_value(stat: String, value: float) -> void:
	if _free_mode:
		return

	# CHANGED: [DIST V2] Guard jika stat yang diubah adalah anchor itu sendiri
	if stat == anchor:
		return

	var anchor_val: float = _get_anchor_mult()
	var min_val: float = maxf(0.5, 0.5 / anchor_val)
	var max_val: float = minf(2.0, 2.0 / anchor_val)
	var clamped_val: float = clampf(value, min_val, max_val)

	if clamped_val == value and value != 0.0:
		pass # Lanjut jika dalam batas
	else:
		# Abaikan jika di luar batas ekstrem, biarkan UI yang menangani warning
		if value < min_val or value > max_val:
			return

	var tertiary_val: float = 1.0 / (anchor_val * clamped_val)

	match stat:
		"STR":
			_str_mult = clamped_val
			if anchor == "RES": _sta_mult = tertiary_val
			elif anchor == "STA": _res_mult = tertiary_val
		"RES":
			_res_mult = clamped_val
			if anchor == "STR": _sta_mult = tertiary_val
			elif anchor == "STA": _str_mult = tertiary_val
		"STA":
			_sta_mult = clamped_val
			if anchor == "STR": _res_mult = tertiary_val
			elif anchor == "RES": _str_mult = tertiary_val

	distribution_changed.emit()


# CHANGED: [DIST V2] API Toggle Free Mode.
func set_free_mode(enabled: bool) -> void:
	if _auto_free_mode and not enabled:
		return # Tidak bisa dimatikan jika Auto Free Mode

	_free_mode = enabled
	if not _free_mode:
		reset_distribution()
	else:
		distribution_changed.emit()


# CHANGED: [DIST V2] API Set Raw Multipliers (Hanya di Free Mode).
func set_multipliers_raw(s: float, r: float, t: float) -> void:
	if not _free_mode:
		return

	_str_mult = clampf(s, 0.02, 10.0)
	_res_mult = clampf(r, 0.02, 10.0)
	_sta_mult = clampf(t, 0.02, 10.0)
	distribution_changed.emit()


# CHANGED: [DIST V2] Query status Free Mode.
func is_free_mode() -> bool:
	return _free_mode


func is_auto_free_mode() -> bool:
	return _auto_free_mode


# Hitung ulang multiplier dari nilai anchor. Kompensasi = sqrt(1 / anchor_value).
func _recompute_from_anchor(anchor_value: float) -> void:
	var compensation: float = sqrt(1.0 / anchor_value)

	match anchor:
		"STR":
			_str_mult = anchor_value
			_res_mult = compensation
			_sta_mult = compensation
		"RES":
			_res_mult = anchor_value
			_str_mult = compensation
			_sta_mult = compensation
		"STA":
			_sta_mult = anchor_value
			_str_mult = compensation
			_res_mult = compensation

	# Aktif di debug build saja.
	assert(absf((_str_mult * _res_mult * _sta_mult) - 1.0) < 1e-6,
		"PlayerStats: product constraint violated: %.6f" % (_str_mult * _res_mult * _sta_mult))

	distribution_changed.emit()


# Nilai multiplier milik anchor aktif (untuk header debug print).
func _get_anchor_mult() -> float:
	match anchor:
		"RES":
			return _res_mult
		"STA":
			return _sta_mult
		_:
			return _str_mult


# ================================================================
# CHANGED: Stamina V1 API
# ================================================================

func get_stamina_current() -> float:
	return stamina_current


func get_stamina_max() -> float:
	return maxf(stamina_max, 1.0)


# CHANGED: [STAMINA] batas bawah diturunkan dari stamina_max x rasio zona negatif.
func get_stamina_min() -> float:
	return -get_stamina_max() * clampf(stamina_negative_zone_ratio, 0.0, 1.0)

func can_afford_stamina(cost: float) -> bool:
	var safe_cost: float = _safe_cost(cost)

	return stamina_current - safe_cost >= get_stamina_min()

# Potong stamina jika diizinkan. Return false = ditolak (stamina tidak berubah).
# TODO: verifikasi runtime: log STAMINA CONSUME / STAMINA DENIED muncul di M1, M2 tap, dan Charged M2.
func try_consume_stamina(cost: float) -> bool:
	var safe_cost: float = _safe_cost(cost)

	# di try_consume_stamina():
	if stamina_current - safe_cost < get_stamina_min():
		if debug_print_stamina:
			print("STAMINA DENIED | cost %.2f | stamina %.2f / %.1f | batas %.1f" % [
				safe_cost,
				stamina_current,
				get_stamina_max(),
				get_stamina_min()
			])
		return false

	var before: float = stamina_current
	stamina_current -= safe_cost
	stamina_changed.emit(stamina_current, get_stamina_max())

	if debug_print_stamina:
		print("STAMINA CONSUME | cost %.2f | stamina %.2f -> %.2f / %.1f | penalti %s (x%.2f)" % [
			safe_cost,
			before,
			stamina_current,
			get_stamina_max(),
			"ON" if stamina_current < 0.0 else "OFF",
			get_stamina_multiplier()
		])

	return true


# Pengali penalti: stamina < 0 = stamina_penalty_multiplier, selain itu 1.0.
func get_stamina_multiplier() -> float:
	if stamina_current < 0.0:
		return stamina_penalty_multiplier

	return 1.0


# STR dan RES efektif (persen mentah x pengali penalti).
# TODO: [DIST V1] fungsi ini TIDAK memuat _*_mult / buff (signature dijaga). Jika ada pemanggil
# di luar PlayerStats (HUD, dll.) yang butuh nilai efektif penuh, pakai get_effective_percentages().
func get_effective_str() -> float:
	if stat_distribution == null:
		return 0.0

	return stat_distribution.str_percent * get_stamina_multiplier()


func get_effective_res() -> float:
	if stat_distribution == null:
		return 0.0

	return stat_distribution.resilience_percent * get_stamina_multiplier()


# Distribusi yang diteruskan ke CombatCalculator.
# CHANGED: [DIST V1] ditambah layer _*_mult dan _buff_*_mult.
# Fast path: semua netral (mult 1.0 + tanpa penalti) -> mengembalikan stat_distribution ASLI.
# Selain itu: salinan ter-cache, tiga field ditimpa setiap panggilan (edit Inspector tetap terbaca).
# stamina_percent TIDAK kena penalti stamina.
func _get_effective_distribution() -> StatDistribution:
	if stat_distribution == null:
		return null

	var penalty: float = get_stamina_multiplier()
	var is_all_neutral: bool = (
		is_equal_approx(_str_mult, 1.0) and
		is_equal_approx(_res_mult, 1.0) and
		is_equal_approx(_sta_mult, 1.0) and
		is_equal_approx(_buff_str_mult, 1.0) and
		is_equal_approx(_buff_res_mult, 1.0) and
		is_equal_approx(_buff_sta_mult, 1.0) and
		is_equal_approx(penalty, 1.0)
	)

	if is_all_neutral:
		return stat_distribution

	if _effective_distribution == null:
		_effective_distribution = stat_distribution.duplicate() as StatDistribution

	_effective_distribution.str_percent = stat_distribution.str_percent * _str_mult * _buff_str_mult * penalty
	_effective_distribution.resilience_percent = stat_distribution.resilience_percent * _res_mult * _buff_res_mult * penalty
	_effective_distribution.stamina_percent = stat_distribution.stamina_percent * _sta_mult * _buff_sta_mult

	return _effective_distribution


# Technical safety: biaya harus angka berhingga dan tidak negatif.
func _safe_cost(value: float) -> float:
	if is_nan(value) or is_inf(value):
		return 0.0

	return maxf(value, 0.0)


# ================================================================
# Formula (wrapper ke CombatCalculator)
# ================================================================

# Final Damage = WeaponData.base_attack_force x rate STR x faktor RES.
# CHANGED: memakai distribusi efektif (penalti stamina). Signature tidak berubah.
func get_attack_force(weapon: WeaponData) -> float:
	return CombatCalculator.calculate_attack_force(weapon, _get_effective_distribution())


# CHANGED: distribusi efektif.
func get_attack_speed(weapon: WeaponData) -> float:
	return CombatCalculator.calculate_attack_speed(weapon, _get_effective_distribution())


# CHANGED: distribusi efektif.
func get_recovery_duration(weapon: WeaponData) -> float:
	return CombatCalculator.calculate_recovery_duration(weapon, _get_effective_distribution())


# Momentum Multiplier = rate Resilience. Hanya nilai, tidak masuk damage.
# CHANGED: distribusi efektif.
func get_momentum_multiplier() -> float:
	return CombatCalculator.get_momentum_multiplier(_get_effective_distribution())


# Wrapper Clash Force.
# CHANGED: distribusi efektif.
func get_clash_force(weapon: WeaponData) -> float:
	return CombatCalculator.calculate_clash_force(weapon, _get_effective_distribution())


# TODO: verifikasi runtime: bandingkan baris debug di bawah dengan tabel 45 / 30 / 22.5.
func print_debug_values(weapon: WeaponData) -> void:
	# CHANGED: formula di bawah memakai distribusi efektif (sama dengan stat_distribution saat tanpa penalti).
	var dist: StatDistribution = _get_effective_distribution()

	print("==== STAT DEBUG ====")

	if stat_distribution == null:
		print("StatDistribution belum di-assign, modifier netral dipakai")
	else:
		print("Distribusi : STR %.1f%% | RES %.1f%% | STA %.1f%% (total %.1f)" % [
			stat_distribution.str_percent,
			stat_distribution.resilience_percent,
			stat_distribution.stamina_percent,
			stat_distribution.get_total()
		])
		print("STR Rate                 : x%.3f (50%% = x1.000)" % CombatCalculator.get_stat_rate(dist.str_percent))
		print("RES Rate                 : x%.3f (50%% = x1.000)" % CombatCalculator.get_stat_rate(dist.resilience_percent))

	# CHANGED: baris stamina + penalti.
	print("Stamina                  : %.2f / %.1f (min %.1f) | penalti x%.2f" % [
		stamina_current,
		get_stamina_max(),
		get_stamina_min(),
		get_stamina_multiplier()
	])

	# Damage Output tetap menampilkan rate STR saja.
	print("Damage Output (STR)      : x%.3f" % CombatCalculator.get_str_damage_modifier(dist))
	print("RES Damage Factor        : x%.3f (1 + %.2f x (RES rate - 1); terpisah dari Momentum)" % [
		CombatCalculator.get_res_damage_factor(dist),
		CombatCalculator.RES_DAMAGE_WEIGHT
	])
	print("Momentum (RES)           : x%.3f (hanya nilai, tidak masuk damage)" % get_momentum_multiplier())

	if weapon == null:
		print("Weapon kosong")
		return

	print("Weapon: ", weapon.weapon_name)
	print("Final Damage       : base %.2f x %.3f (STR) x %.3f (RES factor) = %.2f" % [
		weapon.base_attack_force,
		CombatCalculator.get_str_damage_modifier(dist),
		CombatCalculator.get_res_damage_factor(dist),
		get_attack_force(weapon)
	])
	# TODO: verifikasi runtime — target 22.50 / 30.00 / 45.00.
	print("Clash Force        : %.2f (rho x (0.5 + 0.5 x sigma) x base force)" % get_clash_force(weapon))
	print("Final Attack Speed : base %.3f -> final %.3f (RES, untuk windup, swing, dan durasi slide)" % [weapon.base_attack_speed, get_attack_speed(weapon)])
	print("Effective Recovery : base %.3fs -> efektif %.3fs (STR, tidak dipengaruhi RES/speed)" % [weapon.base_recovery, get_recovery_duration(weapon)])
	# CHANGED: biaya stamina M1 dan M2 sekarang dipakai.
	print("Stamina cost M1 %.1f | M2 %.1f | weight %.1f (belum dipakai)" % [
		weapon.base_stamina_cost,
		weapon.m2_stamina_cost,
		weapon.weight
	])


# CHANGED: [DIST V1] debug print lengkap per layer. Dipanggil manual (tidak otomatis).
# TODO: verifikasi runtime T15. Label FINAL OUTPUT memakai STR rate (sigma) dan RES factor
# terpisah (bukan 1.707 gabungan seperti contoh di spec).
func print_stat_debug(weapon: WeaponData = null) -> void:
	var s_max: float = get_stamina_max()

	print("=== BASE DISTRIBUTION (StatDistribution) ===")
	if stat_distribution == null:
		print("StatDistribution kosong")
		return

	var base_product: float = stat_distribution.get_product_multiplier()
	print("STR %.1f%% | RES %.1f%% | STA %.1f%%   (product: %.3f %s)" % [
		stat_distribution.str_percent,
		stat_distribution.resilience_percent,
		stat_distribution.stamina_percent,
		base_product,
		"✓" if stat_distribution.is_product_valid() else "✗"
	])

	print("")
	print("=== DIST MULTIPLIER (anchor: %s = %.3f) ===" % [anchor, _get_anchor_mult()])
	print("STR %.3f× | RES %.3f× | STA %.3f×   (product: %.3f)" % [
		_str_mult, _res_mult, _sta_mult, _str_mult * _res_mult * _sta_mult
	])

	print("")
	print("=== BUFF MULT (V1: dormant) ===")
	print("STR %.3f× | RES %.3f× | STA %.3f×" % [_buff_str_mult, _buff_res_mult, _buff_sta_mult])

	print("")
	print("=== STAMINA PENALTY ===")
	print("Multiplier: %.3f×  (stamina %.1f / %.1f)" % [get_stamina_multiplier(), stamina_current, s_max])

	var eff: Dictionary = get_effective_percentages()
	print("")
	print("=== EFFECTIVE (%) ===")
	print("STR %.2f%% | RES %.2f%% | STA %.2f%%" % [eff["str"], eff["res"], eff["sta"]])

	if weapon == null:
		return

	print("")
	print("=== WEAPON BASE ===")
	print("Attack %.2f | Speed %.3f | Recovery %.2fs | Stamina cost %.2f" % [
		weapon.base_attack_force,
		weapon.base_attack_speed,
		weapon.base_recovery,
		weapon.base_stamina_cost
	])

	var dist: StatDistribution = _get_effective_distribution()
	var sigma: float = CombatCalculator.get_str_damage_modifier(dist)
	var res_factor: float = CombatCalculator.get_res_damage_factor(dist)
	var rho: float = CombatCalculator.get_resilience_speed_modifier(dist)
	var clash_force: float = get_clash_force(weapon)
	var clash_mult: float = 0.0
	if weapon.base_attack_force > 0.0:
		clash_mult = clash_force / weapon.base_attack_force

	print("")
	print("=== FINAL OUTPUT ===")
	print("Damage       = %.2f × %.3f (STR rate) × %.3f (RES factor) = %.2f" % [
		weapon.base_attack_force, sigma, res_factor, get_attack_force(weapon)
	])
	print("Clash Force  = %.2f × %.3f (clash mult) = %.2f" % [
		weapon.base_attack_force, clash_mult, clash_force
	])
	print("Attack Speed = %.3f × %.3f (RES) = %.3f" % [
		weapon.base_attack_speed, rho, get_attack_speed(weapon)
	])
	print("Recovery     = %.2f / %.3f (STR) = %.2fs" % [
		weapon.base_recovery, sigma, get_recovery_duration(weapon)
	])
