extends Node
# class_name agar M2ChargeIndicator bisa merujuk controller secara bertipe.
class_name AttackController

# VERSI: M1 + M2 + Charged M2 + Clash + Multi-Clash + Splash + Shockwave + AI + Faksi
# + CHANGED: [CLASH] Clash dua arah (senjata vs senjata dan senjata vs body):
#   - controller mendaftar lewat metadata (owner root + Hitbox) -> lookup lawan langsung
#   - _poll_hitbox() memeriksa body DAN area (tanpa sinyal area_entered)
#   - clash lawan dibaca dari controller lawan (get_defensive_clash_force)
#   - skip group "ground" di _poll_hitbox dihapus (ground impact M2 berfungsi lagi)
# + CHANGED: [HIT] M1 Direct Hit + Multi-Hit Falloff:
#   - menang Clash: damage = Full x sisa clash (kumulatif), clash penyerang berkurang sebesar clash lawan
#   - body tanpa Clash: damage = Full x sisa clash x falloff, falloff x0.9 per hit body berikutnya
#   - VFX indikator pada hit body tanpa Clash
#   - falloff + pengali clash di-reset setiap Attack Pattern (perform_attack dan _start_m2)
# + CHANGED: [V4] Opsi A: Clash HANYA saat hitbox bertemu hitbox (senjata vs senjata).
#   - hitbox menyentuh BODY = Direct Hit saja (tanpa Clash)
#   - menang Clash: sisa clash disimpan per target, damage ditunda sampai hitbox menyentuh body target itu
#   - tanpa Clash: damage = Full x sisa clash x falloff, ditunda sampai body tersentuh
#   - body tidak tersentuh sampai swing selesai / kalah Clash: damage hangus
#   - satu pasangan Clash diselesaikan sekali dan hasilnya diterapkan ke kedua pihak (tidak bergantung urutan)
# + CHANGED: [SLOWDOWN] Near-Clash Swing Slowdown (M1 dan M2, default MATI): saat MENANG Clash dengan
#   selisih tipis, sisa sudut swing dan sisa slide dipotong (kurva ease-in) dengan total durasi swing tetap,
#   sehingga ayunan tampak melambat. Tween swing dibuat ulang (swing -> recovery -> selesai).
# Baris yang berubah ditandai "# CHANGED: [CLASH]", "# CHANGED: [HIT]", "# CHANGED: [V4]", atau "# CHANGED: [SLOWDOWN]". Bagian yang perlu diuji ditandai "# TODO:".

@export var weapon_pivot: Node2D
@export var weapon_data: WeaponData
@export var random_slots: Array[bool] = []
@export var character_visual: Node2D
@export var player_stats: PlayerStats
@export var hitbox: Area2D
# Jika kosong, otomatis memakai parent dari WeaponPivot (WeaponHolder).
@export var weapon_holder: Node2D
# CHANGED: [PSEUDO-3D] Node visual senjata (anak WeaponPivot, induk Sprite2D). Hitbox TIDAK di bawahnya.
@export var weapon_visual_pivot: Node2D
# Pool VFX Clash (opsional). Kosong = tanpa VFX.
@export var clash_vfx_pool: ClashVfxPool
# Pool VFX Shockwave (opsional). Kosong = splash tetap jalan, tanpa visual.
@export var shockwave_vfx_pool: ShockwaveVfxPool
@export var debug_print_stats: bool = true
@export var debug_print_hits: bool = true
# CHANGED: [DEBUG-VISUAL] Log verifikasi Pseudo-3D Weapon Visual (default mati).
@export var debug_print_visual: bool = false
# true = _process() tidak membaca input. Serangan hanya lewat request_attack().
@export var is_ai_controlled: bool = false
# CHANGED: [CLASH] true = saat TIDAK sedang menyerang, controller ini tetap punya clash dasar
# (clash M1, pengali 1.0) sebagai pihak bertahan. false = saat idle tidak ikut clash,
# penyerang langsung memberi damage. Saat menyerang (hitbox aktif) memakai clash instance saat ini.
@export var clash_when_idle: bool = true
# CHANGED: [CLASH] DEPRECATED. Tidak dipakai lagi (lookup lawan lewat metadata).
# Dibiarkan agar nilai tersimpan di scene lama tidak error.
@export var enemy_attack_controller: AttackController

# CHANGED: [SLOWDOWN] Near-Clash Swing Slowdown. Hanya untuk pemenang Clash dengan selisih tipis.
# Rasio = clash_kalah / clash_menang (0..1). Makin dekat ke 1, makin kuat pemotongan.
@export_group("Near-Clash Slowdown")
# Aktifkan/nonaktifkan fitur.
@export var slowdown_enabled: bool = false
# Potongan sudut sisa swing maksimum pada kemenangan tipis (0.30 = 30%).
@export_range(0.0, 1.0, 0.01) var max_angle_reduction: float = 0.30
# Potongan jarak sisa slide maksimum pada kemenangan tipis (0.30 = 30%).
@export_range(0.0, 1.0, 0.01) var max_slide_reduction: float = 0.30
# Sudut sisa minimum (derajat) agar swing tidak macet. Tidak pernah melebihi sisa sudut aslinya.
@export_range(0.0, 180.0, 1.0) var min_remaining_angle: float = 10.0
# Pangkat kurva ease-in (2.0 = kuadrat, 3.0 = kubik).
@export_range(1.0, 4.0, 0.1) var curve_power: float = 2.0

# Konstanta Clash. Bukan nilai balancing final.
# CLASH_REVERT_RATIO = porsi progress swing yang dimundurkan.
#   0.0 = tidak ada revert (tetap di angle saat berhenti), 1.0 = revert penuh ke start_angle.
# CLASH_REVERT_DURATION = lama animasi revert (detik).
# TODO: uji rasa (feel) revert di Godot.
const CLASH_REVERT_RATIO: float = 0.5
const CLASH_REVERT_DURATION: float = 0.2

# Konstanta Splash M2.
# LAG_DELTA_THRESHOLD = delta physics (detik) yang dianggap lag. 0.05 = sekitar 20 FPS.
# GROUND_GROUP = nama group node Ground (tambahkan di Inspector > Node > Groups).
const LAG_DELTA_THRESHOLD: float = 0.05
const GROUND_GROUP: StringName = &"ground"
const SPLASH_MAX_RESULTS: int = 32
# Warna shockwave: eksperimen. A = kontak senjata, B = body musuh / ground.
const SHOCKWAVE_COLOR_A: Color = Color(1.0, 1.0, 1.0, 1.0)
const SHOCKWAVE_COLOR_B: Color = Color(1.0, 0.65, 0.0, 1.0)
# Jeda visual Shockwave A (detik) saat MENANG clash. Hanya visual, bukan damage. <= 0 = instan.
const SHOCKWAVE_VISUAL_DELAY: float = 0
# Faksi. Controller tidak menyerang target yang se-faksi (tanpa friendly fire).
const FACTION_GROUPS: Array[StringName] = [&"player", &"enemy"]
# CHANGED: [CLASH] nama metadata untuk registry controller (di root pemilik dan di node Hitbox).
const META_CONTROLLER: StringName = &"attack_controller"
# CHANGED: [HIT] Falloff damage per hit body TANPA Clash dalam satu swing (0.9 = -10% per hit berikutnya).
const BODY_HIT_FALLOFF: float = 0.9
# CHANGED: [HIT] Warna VFX indikator hit body (tanpa Clash). Eksperimen.
const BODY_HIT_VFX_COLOR: Color = Color8(255, 215, 0)
# CHANGED: [V4] false = hit body yang menang Clash TIDAK dikali falloff dan tidak memakai jatah falloff
# (damage = Full x sisa clash). true = dikali falloff dan memakai jatah falloff.
const FALLOFF_ON_CLASH_WIN_HIT: bool = false

# Mode serangan. M1 = combo klik kiri, M2 = klik kanan (tap atau charged).
enum AttackMode {
	M1,
	M2
}

var is_attacking := false
var combo_step := 0
var attack_held := false

var combo_patterns: Array[AttackPattern] = []
var selected_combo_patterns: Array[AttackPattern] = []

# --- Attack instance dan hitbox ---
# Satu attack instance = satu ayunan (satu langkah combo).
var _attack_tween: Tween
var _attack_instance_id: int = 0
# Fase serangan, hanya untuk debug: IDLE, WINDUP, SWING, RECOVERY.
var _attack_phase: String = "IDLE"
var _hitbox_active: bool = false
var _hit_targets: Dictionary = {}
var _hit_count: int = 0
var _duplicate_blocked_count: int = 0
var _current_attack_force: float = 0.0
var _current_pattern_index: int = 0
var _swing_expected_time: float = 0.0
var _swing_started_msec: int = 0

# --- Clash ---
# Arah swing (+1 / -1 / 0) dan titik awal swing instance saat ini.
# Dipakai untuk menentukan arah dan batas angle revert.
var _current_swing_direction: float = 0.0
var _current_start_angle: float = 0.0
# Instance yang sudah kalah Clash. Menghentikan hit berikutnya pada instance itu.
var _clash_lost_instance: int = -1
# VFX Clash hanya muncul sekali per attack instance (overlap clash pertama).
var _vfx_triggered_this_instance: bool = false
# CHANGED: [HIT] pengali falloff multi-hit body (1.0 = penuh). Di-reset di perform_attack() dan _start_m2().
var _multi_hit_falloff: float = 1.0
# CHANGED: [V4] damage Direct Hit yang ditunda setelah menang Clash: id owner lawan -> damage (float).
var _clash_pending: Dictionary = {}
# CHANGED: [V4] id owner lawan yang sudah di-Clash pada swing ini (satu Clash per pasangan per swing).
var _clash_resolved_targets: Dictionary = {}
# CHANGED: [SLOWDOWN] state swing saat ini (dipakai untuk memotong sisa swing dan slide).
var _current_end_angle: float = 0.0
var _swing_end_msec: int = 0
var _swing_slide_target: Vector2 = Vector2.ZERO
var _swing_slide_end_msec: int = 0
# CHANGED: [PSEUDO-3D] Target visual pattern instance saat ini. Skew dalam RADIAN.
var _visual_windup_skew: float = 0.0
var _visual_windup_scale: Vector2 = Vector2.ONE
var _visual_swing_skew: float = 0.0
var _visual_swing_scale: Vector2 = Vector2.ONE

# --- M2 / Charged M2 ---
# Mode serangan instance saat ini (M1 atau M2).
var _attack_mode: AttackMode = AttackMode.M1
# Persentase charge 0 sampai 100. Tidak ada overcharge.
var _m2_charge_percentage: float = 0.0
var _m2_charge_active: bool = false
# Posisi dasar WeaponPivot (di-cache di _ready). Shake = base + offset, lalu di-reset ke base.
var _weapon_pivot_base_position: Vector2 = Vector2.ZERO
# Parameter swing M2 dihitung saat M2 mulai, dipakai saat swing (setelah charge dilepas).
var _m2_end_angle: float = 0.0
var _m2_half_duration_time: float = 0.0
var _m2_recovery_time: float = 0.0
var _m2_swing_slide_offset: Vector2 = Vector2.ZERO
var _m2_swing_slide_time: float = 0.0
# Pengali Clash instance saat ini (M1 = 1.0, M2 = m2_base_clash_multiplier x charge_multiplier).
var _current_clash_multiplier: float = 1.0
# Durasi recovery instance saat ini (dipakai juga oleh _on_clash_lost).
var _current_recovery_duration: float = 0.0

# --- Multi-Clash + Splash M2 (state per attack instance) ---
# Clash player saat swing M2 mulai, dan sisa setelah tiap clash (berkurang sebesar clash musuh).
var _m2_clash_initial: float = 0.0
var _m2_clash_current: float = 0.0
# Damage penuh M2 (sudah termasuk charge) sebelum dikali clash_percent.
var _m2_direct_full_damage: float = 0.0
var _m2_splash_radius: float = 0.0
# Satu record per clash: {target_id, ratio, ratio_a, ratio_b, contact, body_pos, is_ground, lost}
var _m2_clash_records: Array[Dictionary] = []
# Dictionary id -> true. Dipakai untuk mengecualikan target dari splash.
var _m2_clash_targets: Dictionary = {}
var _m2_direct_hit_targets: Dictionary = {}
# Dictionary id -> {"node": Node, "damage": float}. Akumulasi splash per target.
var _m2_splash_targets: Dictionary = {}
var _m2_lag_stop: bool = false
# Job splash menunggu _physics_process berikutnya. Kosong = tidak ada.
var _m2_splash_job: Dictionary = {}
var _splash_queued_instance: int = -1

# --- Slide WeaponHolder ---
# Posisi final holder = _holder_base_position + offset serangan saat ini.
# Tidak memakai "position += offset" berulang, jadi tidak ada position drift.
var _holder_base_position: Vector2 = Vector2.ZERO
var _slide_tween: Tween

# Faksi dan root pemilik controller (dicari dari ancestor, bukan get_parent()).
# Di player, get_parent() adalah node "Combat", bukan player.
var _own_faction: StringName = &""
# CHANGED: [CLASH] root pemilik = ancestor pertama yang masuk group player/enemy.
var _owner_node: Node = null


func _ready() -> void:
	if weapon_holder == null and weapon_pivot != null:
		weapon_holder = weapon_pivot.get_parent() as Node2D

	if weapon_holder != null:
		_holder_base_position = weapon_holder.position
	else:
		print("WARNING: WeaponHolder tidak ditemukan. Slide tidak aktif.")

	# Cache posisi dasar WeaponPivot untuk shake M2.
	if weapon_pivot != null:
		_weapon_pivot_base_position = weapon_pivot.position

	# CHANGED: [CLASH] tentukan faksi + root pemilik, lalu daftarkan controller lewat metadata.
	_resolve_ownership()
	# CHANGED: [STATS] auto-resolve PlayerStats dari owner jika belum di-wire manual.
	_resolve_player_stats_from_owner()

	if _own_faction == &"":
		print("WARNING: AttackController tidak menemukan group 'player' atau 'enemy' pada ancestor. Friendly fire tidak diblokir dan clash senjata vs senjata tidak aktif.")

	_register_clash_lookup()
	_print_hitbox_layers()

# CHANGED: [STATS] Auto-resolve player_stats dari owner kalau belum di-wire manual.
# Prioritas: manual wiring (Inspector) > auto-resolve dari child PlayerStats owner.
# Tujuan: setiap entity (player, dummy) punya PlayerStats sendiri, isolasi penuh.
# TODO: verifikasi runtime: Dummy tanpa PlayerStats child -> player_stats tetap null (modifier netral).
func _resolve_player_stats_from_owner() -> void:
	if player_stats != null:
		return  # manual override, jangan diubah

	if _owner_node == null:
		return

	for child in _owner_node.get_children():
		if child is PlayerStats:
			player_stats = child as PlayerStats
			return

func _process(delta: float) -> void:
	# AI tidak membaca input keyboard/mouse.
	if is_ai_controlled:
		return

	attack_held = Input.is_action_pressed("attack")

	# Khusus testing interupsi: aktif hanya jika action "debug_interrupt"
	# dibuat di Input Map. Boleh dihapus setelah testing.
	if InputMap.has_action("debug_interrupt") and Input.is_action_just_pressed("debug_interrupt"):
		interrupt_attack()
		return

	# Charged M2. Charge naik, shake, lalu swing saat tombol dilepas.
	# Lepas tombol dideteksi lewat "tidak lagi ditekan" (setara just_released, tetapi
	# tidak terlewat saat frame hitch).
	# TODO: verifikasi runtime: charge naik 0 ke 100, shake proporsional, lepas = swing.
	if _m2_charge_active:
		_update_m2_charge(delta)
		_update_m2_shake(delta)

		if not Input.is_action_pressed("m2"):
			_on_m2_release()

	if Input.is_action_just_pressed("attack") and not is_attacking:
		_start_new_combo()

	# M2 (klik kanan). Tidak bisa saat M1 atau M2 masih berjalan (termasuk recovery),
	# karena is_attacking tetap true sampai recovery selesai.
	if InputMap.has_action("m2") and Input.is_action_just_pressed("m2") and not is_attacking:
		_start_m2()


# delta dipakai untuk deteksi lag; splash dieksekusi di sini (aman untuk query fisika).
func _physics_process(delta: float) -> void:
	if _hitbox_active:
		_check_m2_lag(delta)
		_poll_hitbox()

	if not _m2_splash_job.is_empty():
		_start_m2_splash()


func _get_direction_multiplier() -> float:
	return 1.0


func _get_attack_speed() -> float:
	if weapon_data == null:
		return 1.0

	# Tanpa PlayerStats: pakai base speed senjata tanpa modifier Resilience.
	if player_stats == null:
		return maxf(weapon_data.base_attack_speed, CombatCalculator.MIN_ATTACK_SPEED)

	return player_stats.get_attack_speed(weapon_data)


func _get_final_attack_force() -> float:
	if weapon_data == null:
		return 0.0

	# Tanpa PlayerStats: CombatCalculator memakai modifier netral (1.0).
	if player_stats == null:
		return CombatCalculator.calculate_attack_force(weapon_data, null)

	return player_stats.get_attack_force(weapon_data)


func _get_recovery_duration() -> float:
	if weapon_data == null:
		return 0.0

	# Tanpa PlayerStats: CombatCalculator memakai modifier netral (1.0),
	# jadi hasilnya sama dengan WeaponData.base_recovery.
	if player_stats == null:
		return CombatCalculator.calculate_recovery_duration(weapon_data, null)

	return player_stats.get_recovery_duration(weapon_data)

# CHANGED: [STAMINA] Cek stamina tanpa memotong. Tanpa PlayerStats (Dummy/AI) selalu diizinkan.
func _can_afford_stamina(cost: float, label: String) -> bool:
	if player_stats == null:
		return true

	if player_stats.can_afford_stamina(cost):
		return true

	if debug_print_hits:
		print("STAMINA DENIED | %s | %s | cost %.2f | stamina %.2f / %.1f | batas %.1f" % [
			_owner_name(),
			label,
			cost,
			player_stats.get_stamina_current(),
			player_stats.get_stamina_max(),
			player_stats.get_stamina_min()
		])

	return false


# CHANGED: [STAMINA] Potong stamina. Tanpa PlayerStats (Dummy/AI) selalu diizinkan, tanpa potongan.
# Log STAMINA CONSUME / STAMINA DENIED dicetak oleh PlayerStats.try_consume_stamina().
func _try_consume_stamina(cost: float) -> bool:
	if player_stats == null:
		return true

	return player_stats.try_consume_stamina(cost)

# CHANGED: [CLASH] Clash Force dasar (M1, tanpa pengali instance).
func _get_base_clash_force() -> float:
	if weapon_data == null:
		return 0.0

	# Tanpa PlayerStats: CombatCalculator memakai modifier netral (1.0).
	if player_stats == null:
		return CombatCalculator.calculate_clash_force(weapon_data, null)

	return player_stats.get_clash_force(weapon_data)


# Clash Force instance saat ini = dasar x pengali instance.
# M1 = 1.0, sehingga nilai M1 tidak berubah. M2 = m2_base_clash_multiplier x charge_multiplier.
func _get_player_clash_force() -> float:
	return _get_base_clash_force() * _current_clash_multiplier


# CHANGED: [CLASH] Clash Force controller ini sebagai pihak BERTAHAN (dibaca oleh penyerang lawan).
#   Sedang menyerang (hitbox aktif): clash instance saat ini (termasuk pengali M2 / charge).
#   Idle: clash dasar M1 (pengali 1.0) jika clash_when_idle, selain itu -1.0 (tidak ikut clash).
# Pengali instance TIDAK dipakai saat idle agar nilai lama dari serangan sebelumnya tidak bocor.
# Return -1.0 = tidak ikut clash.
# TODO: verifikasi runtime: nilai bertahan saat idle vs saat mengayun.
func get_defensive_clash_force() -> float:
	if weapon_data == null:
		return -1.0

	var swinging: bool = is_attacking and _hitbox_active

	if swinging:
		return _get_player_clash_force()

	if not clash_when_idle:
		return -1.0

	return _get_base_clash_force()


func _start_new_combo() -> void:
	if weapon_data == null:
		print("ERROR: WeaponData kosong")
		return

	print("WeaponData path: ", weapon_data.resource_path)
	print("Weapon: ", weapon_data.weapon_name)
	print("Attack Patterns: ", weapon_data.attack_patterns.size())

	combo_patterns = weapon_data.attack_patterns

	if combo_patterns.size() < 4:
		print("ERROR: Attack Patterns kurang dari 4")
		return

	if random_slots.size() < 4:
		print("ERROR: Random Slots kurang dari 4")
		return

	if not _prepare_combo():
		print("ERROR: Prepare Combo gagal")
		return

	if player_stats == null:
		# Untuk AI, null memang disengaja (modifier netral), jadi tidak di-warning.
		if not is_ai_controlled:
			print("WARNING: PlayerStats belum di-assign. Attack speed dan recovery memakai base weapon tanpa modifier.")
	elif debug_print_stats:
		player_stats.print_debug_values(weapon_data)

	combo_step = 0
	perform_attack()


func _prepare_combo() -> bool:
	selected_combo_patterns.clear()

	# CHANGED: [REFACTOR] delegate ke ComboSelector (pure). Perilaku identik.
	# _prepare_guaranteed_combo(), _prepare_random_combo(), dan _has_no_duplicate_basic_attacks()
	# dihapus (tidak ada pemanggil lain); logikanya sekarang di ComboSelector.
	var result: Array[AttackPattern] = ComboSelector.select(combo_patterns, random_slots)

	if result.is_empty():
		return false

	selected_combo_patterns = result
	return true


func perform_attack() -> void:
	if not _perform_attack_validate():
		return

	# CHANGED: [STAMINA] Konsumsi M1 setelah validate, SEBELUM state berubah.
	# Ditolak = return tanpa state berubah (is_attacking, instance id, tween tidak disentuh).
	# _reset_combo() agar combo mid-chain tidak menggantung; klik berikutnya memulai combo baru.
	# TODO: verifikasi runtime: STAMINA CONSUME muncul tiap ayunan M1, tidak ada state macet saat DENIED.
	if not _try_consume_stamina(weapon_data.base_stamina_cost):
		_reset_combo()
		return

	var current_pattern: AttackPattern = selected_combo_patterns[combo_step]

	is_attacking = true

	# Attack instance baru: id baru, daftar target kosong.
	_attack_instance_id += 1
	var instance_id: int = _attack_instance_id

	_perform_attack_reset_state(instance_id)

	var angles: Dictionary = _perform_attack_compute_angles(current_pattern)
	var timings: Dictionary = _perform_attack_compute_timings(current_pattern)

	_perform_attack_log_start(current_pattern, timings)
	_perform_attack_build_tween(instance_id, current_pattern, angles, timings)


# CHANGED: [REFACTOR T5] Validasi awal perform_attack(). Isi dipindah apa adanya.
func _perform_attack_validate() -> bool:
	if weapon_pivot == null:
		return false

	if weapon_data == null:
		return false

	if combo_step >= selected_combo_patterns.size():
		return false

	var current_pattern: AttackPattern = (
		selected_combo_patterns[combo_step]
	)

	if current_pattern == null:
		return false

	return true


# CHANGED: [REFACTOR T5] Reset state attack instance M1. Urutan statement sama dengan versi lama.
func _perform_attack_reset_state(_instance_id: int) -> void:
	# Pastikan tidak ada tween atau state dari attack sebelumnya yang tersisa.
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()

	_attack_tween = null
	_hitbox_active = false
	_attack_phase = "WINDUP"

	# WeaponHolder selalu mulai dari base position.
	# Slide dan offset attack sebelumnya dianggap selesai.
	_reset_holder_to_base()

	# Final Attack Force dihitung sekali per instance (dari CombatCalculator).
	_hit_targets.clear()
	_hit_count = 0
	_duplicate_blocked_count = 0
	# Instance baru boleh memunculkan VFX Clash lagi.
	_vfx_triggered_this_instance = false

	# M1 selalu mode M1 dengan pengali Clash netral dan tanpa state charge M2.
	_attack_mode = AttackMode.M1
	_m2_charge_active = false
	_m2_charge_percentage = 0.0
	_current_clash_multiplier = 1.0
	# CHANGED: [HIT] reset falloff multi-hit setiap Attack Pattern baru.
	_multi_hit_falloff = 1.0
	# CHANGED: [V4] reset state Clash M1 (damage tertunda dan penanda pasangan).
	_reset_m1_clash_state()
	_current_attack_force = _get_final_attack_force()
	# Bersihkan state multi-clash M2 (tidak dipakai M1).
	_reset_m2_clash_state()
	# Index pattern (1-4) sesuai urutan di WeaponData, bukan urutan combo.
	_current_pattern_index = combo_patterns.find(selected_combo_patterns[combo_step]) + 1
	_reset_weapon_visual("attack-start-M1")

# CHANGED: [REFACTOR T5] Hitung sudut swing M1 dan simpan arah / titik awal / titik akhir.
func _perform_attack_compute_angles(current_pattern: AttackPattern) -> Dictionary:
	var direction_multiplier: float = _get_direction_multiplier()

	var start_angle: float = (
		current_pattern.start_angle *
		direction_multiplier
	)

	var end_angle: float = (
		current_pattern.end_angle *
		direction_multiplier
	)

	# Simpan arah swing dan titik awal untuk angle revert saat kalah Clash.
	_current_swing_direction = signf(end_angle - start_angle)
	# CHANGED: [SLOWDOWN] simpan end angle swing M1.
	_current_end_angle = end_angle
	_current_start_angle = start_angle
	_set_visual_pattern(current_pattern)   # di _perform_attack_compute_angles

	return {"start": start_angle, "end": end_angle}


# CHANGED: [REFACTOR T5] Hitung durasi dan slide M1; simpan recovery dan durasi swing yang diharapkan.
func _perform_attack_compute_timings(current_pattern: AttackPattern) -> Dictionary:
	# Attack speed = base speed senjata x rate Resilience (Resilience% / 50).
	# Hanya memengaruhi DURASI: start delay, windup, swing, dan durasi slide.
	# Base windup = base swing = duration / 2 (dari AttackPattern).
	var attack_speed: float = _get_attack_speed()
	var start_delay_time: float = _safe_duration(current_pattern.start_delay / attack_speed)
	var half_duration_time: float = _safe_duration((current_pattern.duration / 2.0) / attack_speed)

	# Recovery = WeaponData.base_recovery / rate STR (STR% / 50).
	# TIDAK dibagi attack speed dan tidak dipengaruhi Resilience.
	var recovery_time: float = _safe_duration(_get_recovery_duration())

	# Simpan recovery instance ini (dipakai _on_clash_lost, juga untuk M2).
	_current_recovery_duration = recovery_time

	# Slide: jarak (offset) tetap, hanya durasi yang mengikuti attack speed.
	var windup_slide_offset: Vector2 = _sanitize_vector(current_pattern.windup_slide_offset)
	var swing_slide_offset: Vector2 = _sanitize_vector(current_pattern.swing_slide_offset)
	var windup_slide_time: float = _safe_duration(current_pattern.windup_slide_duration / attack_speed)
	var swing_slide_time: float = _safe_duration(current_pattern.swing_slide_duration / attack_speed)

	# Fase swing = separuh kedua duration. Dipakai untuk membandingkan
	# durasi hitbox nyata dengan durasi yang diharapkan di debug.
	_swing_expected_time = half_duration_time

	return {
		"attack_speed": attack_speed,
		"start_delay": start_delay_time,
		"half_duration": half_duration_time,
		"recovery": recovery_time,
		"windup_slide_offset": windup_slide_offset,
		"windup_slide_time": windup_slide_time,
		"swing_slide_offset": swing_slide_offset,
		"swing_slide_time": swing_slide_time
	}


# CHANGED: [REFACTOR T5] Log awal serangan M1 (format sama dengan versi lama).
func _perform_attack_log_start(_current_pattern: AttackPattern, timings: Dictionary) -> void:
	var instance_id: int = _attack_instance_id
	var attack_speed: float = timings["attack_speed"]
	var start_delay_time: float = timings["start_delay"]
	var half_duration_time: float = timings["half_duration"]
	var recovery_time: float = timings["recovery"]
	var windup_slide_offset: Vector2 = timings["windup_slide_offset"]
	var windup_slide_time: float = timings["windup_slide_time"]
	var swing_slide_offset: Vector2 = timings["swing_slide_offset"]
	var swing_slide_time: float = timings["swing_slide_time"]

	if debug_print_stats:
		print("Attack step %d | speed %.3f | start delay %.3fs | windup %.3fs | swing %.3fs | recovery %.3fs" % [
			combo_step + 1,
			attack_speed,
			start_delay_time,
			half_duration_time,
			half_duration_time,
			recovery_time
		])
		print("            slide: windup %s in %.3fs | swing %s in %.3fs | return %.3fs" % [
			windup_slide_offset,
			windup_slide_time,
			swing_slide_offset,
			swing_slide_time,
			recovery_time
		])

	if debug_print_hits:
		print("ATTACK INSTANCE %d | %s | step %d | pattern %d | damage %.2f" % [
			instance_id,
			_owner_name(),
			combo_step + 1,
			_current_pattern_index,
			_current_attack_force
		])


# CHANGED: [REFACTOR T5] Susun Tween M1: delay -> windup -> swing -> recovery (swing + recovery via SwingTweenBuilder).
func _perform_attack_build_tween(instance_id: int, _current_pattern: AttackPattern, angles: Dictionary, timings: Dictionary) -> void:
	var start_angle: float = angles["start"]
	var end_angle: float = angles["end"]
	var start_delay_time: float = timings["start_delay"]
	var half_duration_time: float = timings["half_duration"]
	var recovery_time: float = timings["recovery"]
	var windup_slide_offset: Vector2 = timings["windup_slide_offset"]
	var windup_slide_time: float = timings["windup_slide_time"]
	var swing_slide_offset: Vector2 = timings["swing_slide_offset"]
	var swing_slide_time: float = timings["swing_slide_time"]

	var tween := create_tween()
	_attack_tween = tween

	tween.tween_interval(
		start_delay_time
	)

	# Windup: slide windup dimulai bersamaan dengan gerak windup.
	# Callback tidak menunggu slide, jadi tidak ada penundaan.
	tween.tween_callback(_on_windup_started.bind(instance_id, windup_slide_offset, windup_slide_time))

	tween.tween_property(
		weapon_pivot,
		"rotation_degrees",
		start_angle,
		half_duration_time
	)

	_chain_windup_visual(tween, half_duration_time)

	# Swing: slide swing dimulai bersamaan dengan gerak swing.
	tween.tween_callback(_on_swing_started.bind(instance_id, swing_slide_offset, swing_slide_time))

	# CHANGED: [REFACTOR] swing + recovery via SwingTweenBuilder (disusun di tween yang sama).
	# Hitbox aktif di fase swing saja. Recovery: holder kembali ke base selama durasi recovery.
	SwingTweenBuilder.chain_swing_and_recovery(
		tween,
		weapon_pivot,
		end_angle,
		half_duration_time,
		recovery_time,
		_on_swing_ended.bind(instance_id, recovery_time),
		_on_attack_finished,
		weapon_visual_pivot,
		_visual_swing_skew,
		_visual_swing_scale
	)

# CHANGED: [PSEUDO-3D] Simpan target visual dari pattern. Derajat -> radian, di-clamp agar aman.
func _set_visual_pattern(pattern: AttackPattern) -> void:
	_visual_windup_skew = deg_to_rad(clampf(_finite_or(pattern.windup_skew, 0.0), -80.0, 80.0))
	_visual_swing_skew = deg_to_rad(clampf(_finite_or(pattern.swing_skew, 0.0), -80.0, 80.0))
	_visual_windup_scale = _safe_visual_scale(pattern.windup_scale)
	_visual_swing_scale = _safe_visual_scale(pattern.swing_scale)

	# CHANGED: [DEBUG-VISUAL]
	if debug_print_visual:
		print("[VIS] SET      | instance %d | pattern %d | w_skew=%.1f°(%.3fr) w_scale=(%.2f,%.2f) | s_skew=%.1f°(%.3fr) s_scale=(%.2f,%.2f)" % [
			_attack_instance_id,
			_current_pattern_index,
			rad_to_deg(_visual_windup_skew),
			_visual_windup_skew,
			_visual_windup_scale.x,
			_visual_windup_scale.y,
			rad_to_deg(_visual_swing_skew),
			_visual_swing_skew,
			_visual_swing_scale.x,
			_visual_swing_scale.y
		])

# CHANGED: [PSEUDO-3D] Scale tidak boleh NaN/Inf dan tidak boleh mendekati 0 (hindari scale 0).
func _safe_visual_scale(value: Vector2) -> Vector2:
	var v: Vector2 = _sanitize_vector(value)

	if absf(v.x) < 0.05 or absf(v.y) < 0.05:
		return Vector2.ONE

	return v


# CHANGED: [PSEUDO-3D] Kembalikan visual ke netral secara instan.
# CHANGED: [PSEUDO-3D] Kembalikan visual ke netral secara instan.
# CHANGED: [DEBUG-VISUAL] parameter opsional reason (hanya untuk log).
func _reset_weapon_visual(reason: String = "") -> void:
	if debug_print_visual and reason != "":
		print("[VIS] RESET    | instance %d | reason=%s | before: %s" % [
			_attack_instance_id,
			reason,
			_visual_state_text()
		])

	if weapon_visual_pivot != null and is_instance_valid(weapon_visual_pivot):
		weapon_visual_pivot.skew = 0.0
		weapon_visual_pivot.scale = Vector2.ONE


# CHANGED: [PSEUDO-3D] Skew/scale windup paralel dengan tween windup (rantai Tween yang sama).
# Dipanggil tepat SETELAH tween_property windup rotation_degrees.
func _chain_windup_visual(tween: Tween, duration: float) -> void:
	if weapon_visual_pivot == null or not is_instance_valid(weapon_visual_pivot):
		return

	# CHANGED: [DEBUG-VISUAL]
	if debug_print_visual:
		print("[VIS] WINDUP   | instance %d | chain to target in %.3fs | targets: skew=%.3fr scale=(%.2f,%.2f)" % [
			_attack_instance_id,
			duration,
			_visual_windup_skew,
			_visual_windup_scale.x,
			_visual_windup_scale.y
		])


	tween.parallel().tween_property(weapon_visual_pivot, "skew", _visual_windup_skew, duration)
	tween.parallel().tween_property(weapon_visual_pivot, "scale", _visual_windup_scale, duration)

func _on_windup_started(instance_id: int, slide_offset: Vector2, slide_duration: float) -> void:
	# Abaikan callback dari instance lama.
	if instance_id != _attack_instance_id:
		return

	_start_holder_slide(slide_offset, slide_duration, "WINDUP")


func _on_swing_started(instance_id: int, slide_offset: Vector2, slide_duration: float) -> void:
	# Abaikan callback dari instance lama.
	if instance_id != _attack_instance_id:
		return

	# Nama fase mengikuti mode (M2 memakai M2_SWING).
	_attack_phase = "SWING"

	if _attack_mode == AttackMode.M2:
		_attack_phase = "M2_SWING"

	# Slide swing menggantikan slide windup (jika masih berjalan) dari posisi saat ini.
	_start_holder_slide(slide_offset, slide_duration, "SWING")

	# CHANGED: [SLOWDOWN] catat batas waktu swing, target slide, dan batas waktu slide.
	var swing_now_msec: int = Time.get_ticks_msec()
	_swing_end_msec = swing_now_msec + int(_swing_expected_time * 1000.0)
	_swing_slide_target = slide_offset
	_swing_slide_end_msec = swing_now_msec + int(slide_duration * 1000.0)

	if hitbox == null:
		print("WARNING: Hitbox belum di-assign. Swing berjalan tanpa deteksi hit.")
		return

	if not hitbox.monitoring:
		print("WARNING: Monitoring pada Area2D Hitbox mati. Aktifkan Monitoring.")
		return

	_hitbox_active = true
	_swing_started_msec = Time.get_ticks_msec()

	if debug_print_hits:
		print("HITBOX ON  | %s | instance %d | step %d" % [
			_owner_name(),
			instance_id,
			combo_step + 1
		])


func _on_swing_ended(instance_id: int, recovery_time: float) -> void:
	if instance_id != _attack_instance_id:
		return

	# Nama fase mengikuti mode (M2 memakai M2_RECOVERY).
	_attack_phase = "RECOVERY"

	if _attack_mode == AttackMode.M2:
		_attack_phase = "M2_RECOVERY"

	# Return ke base mengikuti durasi recovery (formula STR).
	_start_holder_slide(Vector2.ZERO, recovery_time, "RETURN")

	if not _hitbox_active:
		return

	# Satu poll terakhir agar hit di ujung swing tidak terlewat.
	_poll_hitbox()
	_hitbox_active = false

	# CHANGED: [V4] body belum tersentuh sampai swing selesai -> damage tertunda hangus.
	_forfeit_pending_hits()

	# Swing M2 selesai -> jadwalkan splash (dieksekusi di _physics_process berikutnya).
	# TODO: verifikasi runtime: splash muncul setelah swing selesai, sekali per instance.
	_queue_m2_splash(instance_id)

	if debug_print_hits:
		var real_time: float = (Time.get_ticks_msec() - _swing_started_msec) / 1000.0

		print("HITBOX OFF | %s | instance %d | swing %.3fs (target %.3fs) | hits %d | duplicate diblokir %d" % [
			_owner_name(),
			instance_id,
			real_time,
			_swing_expected_time,
			_hit_count,
			_duplicate_blocked_count
		])


# Menggerakkan WeaponHolder ke (base position + target_offset).
# Hanya satu slide aktif: slide baru menggantikan slide sebelumnya
# dari posisi saat ini, tanpa lompatan.
func _start_holder_slide(target_offset: Vector2, duration: float, label: String) -> void:
	if weapon_holder == null:
		return

	_kill_slide_tween()

	var target_position: Vector2 = _holder_base_position + target_offset
	var distance: float = weapon_holder.position.distance_to(target_position)

	# Tidak ada yang perlu digerakkan.
	if distance <= 0.001:
		weapon_holder.position = target_position
		return

	if debug_print_stats:
		print("SLIDE %s | instance %d | offset %s | duration %.3fs" % [
			label,
			_attack_instance_id,
			target_offset,
			duration
		])

	# Durasi nol: pindah langsung (technical safety, bukan tween durasi invalid).
	if duration <= 0.0:
		weapon_holder.position = target_position
		return

	_slide_tween = create_tween()
	_slide_tween.tween_property(
		weapon_holder,
		"position",
		target_position,
		duration
	)


func _kill_slide_tween() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()

	_slide_tween = null


# Hentikan slide dan kembalikan WeaponHolder ke base position secara instan.
func _reset_holder_to_base() -> void:
	_kill_slide_tween()

	if weapon_holder != null:
		weapon_holder.position = _holder_base_position


# Technical safety: durasi tidak boleh NaN, Infinity, atau negatif.
func _safe_duration(value: float) -> float:
	if is_nan(value) or is_inf(value):
		return 0.0

	return maxf(value, 0.0)


# Technical safety: offset tidak boleh NaN atau Infinity.
func _sanitize_vector(value: Vector2) -> Vector2:
	if is_nan(value.x) or is_inf(value.x) or is_nan(value.y) or is_inf(value.y):
		return Vector2.ZERO

	return value


# CHANGED: [V4] polling setiap physics frame selama hitbox aktif.
#   M2: jalur lama (body lalu area), tidak diubah.
#   M1: AREA dulu (Clash senjata vs senjata), lalu BODY (Direct Hit). Area diproses lebih dulu agar hasil
#       Clash pada frame yang sama sudah tersimpan saat body tersentuh.
# TODO: verifikasi runtime: Clash hanya muncul saat hitbox bertemu hitbox; body saja = BODY HIT.
func _poll_hitbox() -> void:
	if hitbox == null:
		return

	if not hitbox.monitoring:
		return

	if _attack_mode == AttackMode.M2:
		for body in hitbox.get_overlapping_bodies():
			_try_hit(body)

		for area in hitbox.get_overlapping_areas():
			_try_hit_from_area(area)

		return

	for area in hitbox.get_overlapping_areas():
		_try_hit_area(area)

	for body in hitbox.get_overlapping_bodies():
		_try_hit_body(body)


# CHANGED: [CLASH] area lawan -> controller lewat metadata -> owner root lawan -> _try_hit(owner).
# Area yang bukan hitbox AttackController (tanpa metadata) diabaikan.
func _try_hit_from_area(area: Area2D) -> void:
	var other: AttackController = _get_controller_from_meta(area)

	if other == null or other == self:
		return

	var other_owner: Node = other.get_owner_node()

	if other_owner == null:
		return

	_try_hit(other_owner)


func _try_hit(target: Node) -> void:
	if target == null or not is_instance_valid(target):
		return

	# Setelah kalah Clash, hit lain pada instance yang sama diabaikan.
	if _clash_lost_instance == _attack_instance_id:
		return

	# CHANGED: [REFACTOR] filter self + faction via TargetFilter (pure). Perilaku identik.
	# Abaikan diri sendiri (pemilik adalah ancestor dari hitbox) dan target se-faksi (tanpa friendly fire).
	if TargetFilter.is_self(target, hitbox):
		return

	if TargetFilter.is_friendly(target, _own_faction):
		return

	var target_id: int = target.get_instance_id()

	# Satu target hanya sekali per attack instance.
	if _hit_targets.has(target_id):
		_duplicate_blocked_count += 1
		return

	_hit_targets[target_id] = true

	# M2 / Charged M2 memakai jalur multi-clash sendiri. Jalur M1 di bawah tidak berubah.
	if _attack_mode == AttackMode.M2:
		_try_hit_m2(target)
		return

	# CHANGED: [V4] M1 tidak lewat _try_hit lagi: Clash = _try_hit_area, Direct Hit = _try_hit_body.


# ================================================================
# CHANGED: [V4] Clash senjata vs senjata (hitbox vs hitbox), M1
#   Satu pasangan diselesaikan SEKALI oleh pihak yang lebih dulu mendeteksi overlap. Nilai clash kedua
#   pihak diambil SEBELUM ada perubahan, lalu hasilnya diterapkan ke keduanya (tidak bergantung urutan).
#   Menang : sisa clash disimpan, damage ditunda sampai hitbox menyentuh BODY lawan (_clash_pending).
#   Kalah  : swing berhenti + angle revert + VFX merah. Seri: keduanya menang dengan sisa 0.
#   Pihak bertahan yang tidak sedang mengayun hanya ikut jika get_defensive_clash_force() >= 0
#   (clash_when_idle). Pihak idle tidak punya state serangan, jadi tidak ada yang diubah padanya.
# ================================================================

# Hitbox lawan menyentuh hitbox kita (M1). Hanya hitbox yang punya controller yang dihitung.
func _try_hit_area(area: Area2D) -> void:
	var other: AttackController = _get_controller_from_meta(area)

	if other == null or other == self:
		return

	if _clash_lost_instance == _attack_instance_id:
		return

	var other_owner: Node = other.get_owner_node()
	var my_owner: Node = get_owner_node()

	if other_owner == null or my_owner == null:
		return

	# CHANGED: [REFACTOR] filter faction via TargetFilter (pure). Perilaku identik.
	if TargetFilter.is_friendly(other_owner, _own_faction):
		return

	# Satu Clash per pasangan per swing (dicek di kedua sisi).
	if _clash_resolved_targets.has(other_owner.get_instance_id()):
		return

	if other._is_swinging() and other._clash_resolved_targets.has(my_owner.get_instance_id()):
		return

	_try_clash(other_owner, other)


# Selesaikan satu pasangan Clash dan terapkan hasilnya ke kedua pihak.
# TODO: verifikasi runtime: dua pihak mengayun dan bertabrakan -> satu menang, satu kalah, konsisten
#       walaupun clash pemenang berkurang setelah menang.
func _try_clash(target: Node, other: AttackController) -> void:
	# Nilai diambil sebelum ada perubahan.
	var target_clash: float = other.get_defensive_clash_force()

	# Lawan tidak ikut clash (idle dan clash_when_idle = false).
	if target_clash < 0.0:
		return

	var my_clash: float = _get_player_clash_force()
	var my_owner: Node = get_owner_node()

	_clash_resolved_targets[target.get_instance_id()] = true

	if other._is_swinging() and my_owner != null:
		other._clash_resolved_targets[my_owner.get_instance_id()] = true

	other._receive_clash_outcome(my_owner, target_clash, my_clash)
	_receive_clash_outcome(target, my_clash, target_clash)


# Sedang menyerang dengan hitbox aktif (fase swing).
func _is_swinging() -> bool:
	return is_attacking and _hitbox_active


# Terapkan hasil Clash pada controller ini. Controller yang tidak sedang swing diabaikan.
#   Kalah  : swing berhenti, angle revert (via _on_clash_lost), damage tertunda hangus.
#   Menang : (M1) simpan sisa clash dan damage tertunda untuk body lawan. M2 hanya menerima revert
#            (M2 memakai jalur Multi-Clash sendiri dan tidak diubah).
func _receive_clash_outcome(opponent: Node, own_clash: float, opponent_clash: float) -> void:
	if not _is_swinging():
		return

	# CHANGED: [REFACTOR] resolusi Clash dipindah ke ClashResolver (pure).
	# Perilaku identik: lost, draw, ratio sama seperti sebelumnya.
	var result: Dictionary = ClashResolver.resolve(own_clash, opponent_clash)
	var lost: bool = result["lost"]

	if debug_print_hits:
		var opponent_name: String = "?"

		if opponent != null:
			opponent_name = String(opponent.name)

		var result_text: String = "WON"

		if lost:
			result_text = "LOST"
		elif result["draw"]:
			result_text = "DRAW"

		print("CLASH CHECK | %s | instance %d | target %s | attacker %.2f vs target %.2f | %s" % [
			_owner_name(),
			_attack_instance_id,
			opponent_name,
			own_clash,
			opponent_clash,
			result_text
		])

	# VFX Clash: sekali per attack instance, di kedua sisi (kuning menang, merah kalah).
	if not _vfx_triggered_this_instance:
		_vfx_triggered_this_instance = true
		_spawn_clash_vfx(own_clash, opponent_clash)

	if lost:
		_begin_clash_loss()
		return

	if _attack_mode == AttackMode.M2:
		return

	_store_clash_win(opponent, own_clash, opponent_clash)

	# CHANGED: [SLOWDOWN] rasio = clash_kalah / clash_menang (dari ClashResolver).
	# Mekanisme Near-Clash Slowdown TIDAK diubah.
	var slowdown_ratio: float = result["ratio"]
	_apply_near_clash_slowdown(slowdown_ratio)


# Kalah Clash: matikan hitbox sekarang, revert ditunda (aman dari dalam iterasi overlap).
func _begin_clash_loss() -> void:
	var angle_stop: float = 0.0

	if weapon_pivot != null:
		angle_stop = weapon_pivot.rotation_degrees

	_clash_lost_instance = _attack_instance_id
	_hitbox_active = false
	_on_clash_lost.call_deferred(_attack_instance_id, angle_stop)


# Menang Clash (M1): clash berkurang sebesar clash lawan (pengali dikali sisa / sebelum, jadi kumulatif),
# damage tertunda = Full x sisa clash / clash awal. Seri = sisa 0 = damage 0.
# TODO: verifikasi runtime: clash 40 vs 10 -> sisa 30 (75%) -> damage tertunda 75% Full.
func _store_clash_win(opponent: Node, own_clash: float, opponent_clash: float) -> void:
	var remaining: float = maxf(own_clash - opponent_clash, 0.0)
	var step: float = 0.0

	if own_clash > 0.0:
		step = clampf(remaining / own_clash, 0.0, 1.0)

	_current_clash_multiplier *= step

	var fraction: float = _get_m1_clash_fraction()
	var damage: float = maxf(_finite_or(_current_attack_force * fraction, 0.0), 0.0)

	if opponent != null:
		_clash_pending[opponent.get_instance_id()] = damage

	if debug_print_hits:
		var opponent_name: String = "?"

		if opponent != null:
			opponent_name = String(opponent.name)

		print("CLASH WIN  | %s | instance %d | target %s | clash %.2f -> %.2f (%.0f%%) | damage ditunda %.2f (menunggu body)" % [
			_owner_name(),
			_attack_instance_id,
			opponent_name,
			own_clash,
			remaining,
			fraction * 100.0,
			damage
		])


# Technical safety: nilai dari target harus angka berhingga dan tidak negatif.
func _safe_force(value: Variant) -> float:
	var force: float = 0.0

	if value is float or value is int:
		force = float(value)

	if is_nan(force) or is_inf(force):
		return 0.0

	return maxf(force, 0.0)


# Munculkan VFX flash Clash dari pool. Rotasi, scale, dan flip dari transform node
# Hitbox (Area2D); posisi di titik tengah CollisionShape2D (lihat _get_hitbox_contact_point).
# CollisionShape2D tidak dimodifikasi, hanya dibaca posisinya.
# Jika pool belum di-assign, tidak ada VFX.
# TODO: verifikasi runtime: VFX muncul HANYA saat Clash (bukan hit biasa), sekali per instance.
func _spawn_clash_vfx(player_clash: float, target_clash: float) -> void:
	if clash_vfx_pool == null:
		return

	if hitbox == null:
		return

	var vfx_color: Color = _get_clash_vfx_color(player_clash, target_clash)

	# Rotasi, scale, dan flip tetap dari transform hitbox, tetapi titik asal (origin)
	# diganti dengan titik tengah CollisionShape2D agar VFX tidak "melayang" di pangkal hitbox.
	# Sengaja menyalin transform lalu mengganti origin, BUKAN memakai Transform2D.scaled():
	# scaled() ikut menskala origin (menggeser posisi), dan merekonstruksi dari rotasi + scale
	# membuang skew serta bisa mengubah representasi flip.
	var contact_point: Vector2 = _get_hitbox_contact_point()
	var spawn_transform: Transform2D = hitbox.global_transform
	spawn_transform.origin = contact_point
	var spawned: bool = clash_vfx_pool.spawn(spawn_transform, vfx_color)

	if debug_print_hits:
		# Rasio = pihak lebih lemah / pihak lebih kuat (hanya untuk log dan warna kalah).
		var ratio: float = 1.0

		if player_clash < target_clash and target_clash > 0.0:
			ratio = player_clash / target_clash
		elif player_clash > target_clash and player_clash > 0.0:
			ratio = target_clash / player_clash

		print("CLASH VFX | %s | instance %d | ratio %.2f | color %s | pos %s (origin hitbox %s) | rot %.1f | scale %s | spawned=%s | pool tersedia %d" % [
			_owner_name(),
			_attack_instance_id,
			ratio,
			vfx_color,
			spawn_transform.origin,
			hitbox.global_position,
			rad_to_deg(spawn_transform.get_rotation()),
			spawn_transform.get_scale(),
			spawned,
			clash_vfx_pool.get_available_count()
		])


# Ambil posisi global CollisionShape2D (child hitbox) sebagai titik VFX.
# Untuk shape yang berpusat di origin node-nya (Rectangle, Circle, Capsule) ini adalah titik
# tengah shape. Hanya membaca posisi; CollisionShape2D tidak dimodifikasi.
# Fallback ke hitbox.global_position jika CollisionShape2D tidak ditemukan.
func _get_hitbox_contact_point() -> Vector2:
	if hitbox == null:
		return Vector2.ZERO

	for child in hitbox.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).global_position

	return hitbox.global_position


# Warna VFX Clash berdasarkan hasil clash. Warna adalah EKSPERIMEN (tuning di fungsi ini).
#   seri                      : putih   #FFFFFF
#   penyerang menang          : kuning  #FFD700
#   kalah, rasio >= 0.8       : oranye terang #FFA500
#   kalah, rasio 0.5 - 0.8    : merah-oranye  #FF6600
#   kalah, rasio 0.1 - 0.5    : merah   #FF0000
#   kalah, rasio < 0.1        : merah gelap   #8B0000
# Rasio kalah = clash_penyerang / clash_target. Batas bawah inklusif (0.8, 0.5, 0.1 masuk bucket atas).
func _get_clash_vfx_color(player_clash: float, target_clash: float) -> Color:
	# Seri: putih (secara logika seri dihitung menang, tetapi warnanya dibedakan).
	if is_equal_approx(player_clash, target_clash):
		return Color8(255, 255, 255)

	# Penyerang menang: kuning.
	if player_clash > target_clash:
		return Color8(255, 215, 0)

	# Penyerang kalah: target_clash pasti > 0 di sini (target > player >= 0), jadi aman dibagi.
	var ratio: float = player_clash / target_clash

	if ratio >= 0.8:
		return Color8(255, 165, 0)

	if ratio >= 0.5:
		return Color8(255, 102, 0)

	if ratio >= 0.1:
		return Color8(255, 0, 0)

	return Color8(139, 0, 0)


# Angle akhir revert berbasis PROGRESS swing (bukan |angle| terhadap 0 derajat).
#   progress     = jarak yang sudah ditempuh dari start_angle ke angle_stop
#   new_progress = progress x (1 - CLASH_REVERT_RATIO)
#   angle_final  = start_angle + arah_swing x new_progress
# Selalu MUNDUR (menuju start_angle) di semua pattern, apa pun arah swing-nya.
# Contoh (ratio 0.5): P1 stop +50 -> -15, P2 stop -50 -> +15,
#                     P3 stop +50 -> -40, P4 stop -50 -> +40.
func _get_clash_revert_angle(angle_stop: float) -> float:
	# CHANGED: [REFACTOR] delegate ke ClashResolver (pure). Perilaku identik.
	return ClashResolver.get_revert_angle(
		angle_stop,
		_current_start_angle,
		_current_swing_direction,
		CLASH_REVERT_RATIO
	)


# Penyerang kalah Clash. Swing berhenti, angle revert, lalu recovery tanpa damage.
# Dipanggil deferred dari _try_hit. Tidak ada stamina, damage telak, atau efek visual.
# TODO: verifikasi runtime: swing berhenti, revert, recovery, lalu attack berikutnya normal.
func _on_clash_lost(instance_id: int, angle_stop: float) -> void:
	# Abaikan jika instance sudah berganti atau attack sudah di-interrupt.
	if instance_id != _attack_instance_id:
		return

	if not is_attacking:
		return

	if weapon_pivot == null:
		return

	# CHANGED: [DEBUG-VISUAL]
	if debug_print_visual:
		print("[VIS] CLASH-LOST | instance %d | entering revert | %s" % [
			instance_id,
			_visual_state_text()
		])

	# Hentikan tween utama (swing yang sedang berjalan).
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()

	_attack_tween = null
	_hitbox_active = false
	_attack_phase = "RECOVERY"

	if _attack_mode == AttackMode.M2:
		_attack_phase = "M2_RECOVERY"

	# CHANGED: [V4] kalah Clash -> damage tertunda hangus.
	_forfeit_pending_hits()

	# M2 kalah clash -> jadwalkan splash dari record clash yang sudah terkumpul.
	_queue_m2_splash(instance_id)

	var angle_final: float = _get_clash_revert_angle(angle_stop)

	# Pakai recovery instance yang tersimpan. Untuk M1 nilainya sama dengan
	# _get_recovery_duration() saat attack dimulai; untuk M2 memakai recovery M2.
	var recovery_time: float = _safe_duration(_current_recovery_duration)

	# Slide kembali ke base selama durasi recovery, paralel dengan revert.
	# Menggantikan slide swing dari posisi saat ini (tanpa lompatan).
	_start_holder_slide(Vector2.ZERO, recovery_time, "RETURN")

	# Pivot berhenti tepat di angle saat clash kalah.
	weapon_pivot.rotation_degrees = angle_stop

	var tween := create_tween()
	_attack_tween = tween

	# CHANGED: [REFACTOR] revert + recovery via SwingTweenBuilder.
	# angle_stop sudah di-set di weapon_pivot.rotation_degrees sebelum baris ini.
	# Angle 0 (atau tanpa revert): langsung recovery, tanpa animasi revert (dicek di dalam builder).
	SwingTweenBuilder.chain_revert_and_recovery(
		tween,
		weapon_pivot,
		angle_stop,
		angle_final,
		CLASH_REVERT_DURATION,
		recovery_time,
		_on_attack_finished,
		weapon_visual_pivot
	)

	if debug_print_hits:
		print("CLASH LOST | %s | instance %d | angle_stop %.1f | revert %.1f | final %.1f | hits %d | recovery %.3fs" % [
			_owner_name(),
			instance_id,
			angle_stop,
			absf(angle_final - angle_stop),
			angle_final,
			_hit_count,
			recovery_time
		])


# Titik masuk damage.
# Damage sementara = Final Attack Force (dihitung sekali per attack instance).
# Target menerima damage lewat take_damage() (target sendiri atau child PlayerHealth).
# damage_override >= 0 dipakai jalur M2 (direct hit = damage penuh x clash_percent).
func _register_hit(target: Node, damage_override: float = -1.0) -> void:
	_hit_count += 1

	var damage: float = _current_attack_force

	if damage_override >= 0.0:
		damage = damage_override

	if debug_print_hits:
		print("HIT        | %s | instance %d | step %d | pattern %d | target %s | damage %.2f" % [
			_owner_name(),
			_attack_instance_id,
			combo_step + 1,
			_current_pattern_index,
			target.name,
			damage
		])

	var receiver: Node = _get_damage_receiver(target)

	if receiver != null:
		receiver.call("take_damage", damage, _attack_instance_id, _current_pattern_index)
	elif debug_print_hits:
		print("           target %s tidak punya take_damage(), damage tidak diterapkan" % target.name)


# ================================================================
# CHANGED: [V4] M1 Direct Hit (murni berbasis overlap body) + Multi-Hit Falloff
#   Body target yang sudah menang Clash : damage = damage tertunda (Full x sisa clash), tanpa falloff
#                                         (ubah FALLOFF_ON_CLASH_WIN_HIT untuk memakai falloff).
#   Body tanpa Clash                    : damage = Full x sisa clash saat ini x falloff; lalu falloff x BODY_HIT_FALLOFF.
#   Reset (clash, falloff, damage tertunda) setiap Attack Pattern baru; hangus saat swing selesai / kalah Clash.
# ================================================================

# Sisa clash penyerang / clash awal instance. Clash awal M1 = pengali 1.0, jadi nilainya = pengali saat ini.
func _get_m1_clash_fraction() -> float:
	return clampf(_current_clash_multiplier, 0.0, 1.0)


# Hitbox menyentuh BODY (M1). Tidak ada Clash di sini; Clash hanya dari hitbox vs hitbox (_try_hit_area).
# Target yang sudah menang Clash: pakai damage tertunda. Selain itu: Full x sisa clash x falloff.
# Ground dan body tanpa penerima damage diabaikan (tidak memakai jatah falloff).
# Asumsi: root pemilik (group player/enemy) adalah body fisiknya (benar untuk Player dan Dummy).
# TODO: verifikasi runtime: body saja -> BODY HIT; menang Clash lalu body tersentuh -> BODY HIT dari damage tertunda.
func _try_hit_body(body: Node) -> void:
	if body == null or not is_instance_valid(body):
		return

	# Setelah kalah Clash, hit lain pada instance yang sama diabaikan.
	if _clash_lost_instance == _attack_instance_id:
		return

	# CHANGED: [REFACTOR] filter self + faction + ground via TargetFilter (pure). Perilaku identik.
	# Abaikan diri sendiri, target se-faksi, dan ground.
	if TargetFilter.is_self(body, hitbox):
		return

	if TargetFilter.is_friendly(body, _own_faction):
		return

	if TargetFilter.is_ground(body, GROUND_GROUP):
		return

	if _get_damage_receiver(body) == null:
		return

	var body_id: int = body.get_instance_id()

	# Satu body hanya sekali per attack instance.
	if _hit_targets.has(body_id):
		_duplicate_blocked_count += 1
		return

	_hit_targets[body_id] = true

	var damage: float = 0.0
	var source_text: String = "TANPA CLASH"

	if _clash_pending.has(body_id):
		# Menang Clash lebih dulu: pakai damage tertunda (0 = seri, tetap dipakai, bukan "tidak ada").
		damage = float(_clash_pending[body_id])
		_clash_pending.erase(body_id)
		source_text = "SETELAH CLASH"

		if FALLOFF_ON_CLASH_WIN_HIT:
			damage *= _multi_hit_falloff
			_multi_hit_falloff *= BODY_HIT_FALLOFF
	else:
		damage = _current_attack_force * _get_m1_clash_fraction() * _multi_hit_falloff
		_multi_hit_falloff *= BODY_HIT_FALLOFF

	damage = maxf(_finite_or(damage, 0.0), 0.0)

	if debug_print_hits:
		print("BODY HIT   | %s | instance %d | target %s | %s | clash fraction %.3f | falloff berikutnya %.3f | damage %.2f" % [
			_owner_name(),
			_attack_instance_id,
			body.name,
			source_text,
			_get_m1_clash_fraction(),
			_multi_hit_falloff,
			damage
		])

	_spawn_body_hit_vfx()
	_register_hit(body, damage)


# Bersihkan state Clash M1 (damage tertunda dan penanda pasangan). Dipanggil di awal setiap Attack Pattern.
func _reset_m1_clash_state() -> void:
	_clash_pending.clear()
	_clash_resolved_targets.clear()


# Damage tertunda yang belum terpakai hangus (body tidak tersentuh sampai swing selesai / kalah Clash).
func _forfeit_pending_hits() -> void:
	if _clash_pending.is_empty():
		return

	if debug_print_hits:
		print("PENDING HANGUS | %s | instance %d | body belum tersentuh: %d target" % [
			_owner_name(),
			_attack_instance_id,
			_clash_pending.size()
		])

	_clash_pending.clear()


# VFX indikator untuk hit body TANPA Clash. Memakai pool dan transform yang sama dengan VFX Clash.
# _spawn_clash_vfx tidak diubah.
func _spawn_body_hit_vfx() -> void:
	if clash_vfx_pool == null or hitbox == null:
		return

	var spawn_transform: Transform2D = hitbox.global_transform
	spawn_transform.origin = _get_hitbox_contact_point()
	var spawned: bool = clash_vfx_pool.spawn(spawn_transform, BODY_HIT_VFX_COLOR)

	if debug_print_hits:
		print("BODY HIT VFX | %s | instance %d | pos %s | spawned=%s | pool tersedia %d" % [
			_owner_name(),
			_attack_instance_id,
			spawn_transform.origin,
			spawned,
			clash_vfx_pool.get_available_count()
		])


# ================================================================
# CHANGED: [SLOWDOWN] Near-Clash Swing Slowdown
#   Pemenang Clash dengan selisih tipis: sisa sudut swing dan sisa slide dipotong, total durasi swing tetap
#   (sudut lebih pendek pada waktu yang sama = ayunan lebih lambat). Tidak mengubah damage, clash, splash,
#   _clash_pending, atau _m2_clash_records. Hanya Tween swing dan slide pemenang yang dibuat ulang.
# ================================================================

# Kurva ease-in: reduction_percent (0..0.99+) -> 0..1.
func _get_reduction_factor(reduction_percent: float) -> float:
	var normalized: float = clampf(reduction_percent / 0.99, 0.0, 1.0)

	return pow(normalized, curve_power)


# Potong sisa swing dan slide. reduction_percent = rasio clash_kalah / clash_menang.
# Hanya saat fase SWING / M2_SWING (bukan di poll terakhir _on_swing_ended: tidak aman me-kill tween
# dari dalam callback-nya sendiri).
# TODO: verifikasi runtime: ratio 0.99 -> swing sangat lambat, ratio 0 -> normal, total durasi swing sama.
func _apply_near_clash_slowdown(reduction_percent: float) -> void:
	if not slowdown_enabled:
		return

	if weapon_pivot == null or weapon_holder == null:
		return

	if not is_attacking or not _hitbox_active:
		return

	if _attack_phase != "SWING" and _attack_phase != "M2_SWING":
		return

	if _clash_lost_instance == _attack_instance_id:
		return

	var factor: float = _get_reduction_factor(reduction_percent)

	if factor <= 0.0:
		return

	# Sisa waktu swing dihitung dari batas waktu swing (bukan dari progres sudut), supaya tetap benar
	# pada Clash berikutnya (Multi-Clash) walaupun end angle sudah pernah dipotong.
	var now_msec: int = Time.get_ticks_msec()
	var remaining_time: float = float(_swing_end_msec - now_msec) / 1000.0

	if remaining_time <= 0.001:
		return

	var current_rotation: float = weapon_pivot.rotation_degrees
	var remaining_angle: float = _current_end_angle - current_rotation

	if is_zero_approx(remaining_angle):
		return

	var angle_red: float = max_angle_reduction * factor
	var slide_red: float = max_slide_reduction * factor

	# Sisa sudut dipotong, tetapi tidak kurang dari min_remaining_angle dan tidak pernah melebihi
	# sisa aslinya (tidak melewati end angle).
	var min_angle: float = minf(min_remaining_angle, absf(remaining_angle))
	var new_remaining: float = maxf(absf(remaining_angle * (1.0 - angle_red)), min_angle) * signf(remaining_angle)
	var new_end_angle: float = current_rotation + new_remaining

	# Tween swing dibuat ulang pada frame yang sama: swing (sudut dipotong, waktu sisa tetap)
	# -> callback akhir swing -> recovery -> selesai. Rantai harus sama dengan perform_attack / _start_m2_swing.
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()

	# CHANGED: [DEBUG-VISUAL]
	if debug_print_visual:
		print("[VIS] SLOWDOWN | instance %d | rebuild | remaining=%.3fs | %s" % [
			_attack_instance_id,
			remaining_time,
			_visual_state_text()
		])

	var recovery_time: float = _safe_duration(_current_recovery_duration)
	var tween := create_tween()
	_attack_tween = tween

	# CHANGED: [REFACTOR] swing + recovery via SwingTweenBuilder.
	# Mekanisme Near-Clash Slowdown TIDAK diubah: end_angle, remaining_time, dan recovery_time tetap sama.
	# Hanya cara menyusun Tween yang dipindah.
	SwingTweenBuilder.chain_swing_and_recovery(
		tween,
		weapon_pivot,
		new_end_angle,
		remaining_time,
		recovery_time,
		_on_swing_ended.bind(_attack_instance_id, recovery_time),
		_on_attack_finished,
		weapon_visual_pivot,
		_visual_swing_skew,
		_visual_swing_scale
	)

	# Slide swing: potong sisa jarak, dengan sisa waktu slide-nya sendiri (durasi slide boleh beda dari swing).
	var current_slide: Vector2 = weapon_holder.position - _holder_base_position
	var remaining_slide: Vector2 = _swing_slide_target - current_slide
	var slide_time_left: float = float(_swing_slide_end_msec - now_msec) / 1000.0
	var new_target_slide: Vector2 = _swing_slide_target

	if remaining_slide.length() > 0.001 and slide_time_left > 0.001:
		new_target_slide = current_slide + remaining_slide * (1.0 - slide_red)
		_swing_slide_target = new_target_slide
		_start_holder_slide(new_target_slide, slide_time_left, "SLOWDOWN")

	_current_end_angle = new_end_angle

	if debug_print_hits:
		print("NEAR-CLASH SLOWDOWN | %s | instance %d | ratio %.3f | factor %.3f | angle -%.1f%% | slide -%.1f%% | rotasi %.1f -> end %.1f | sisa waktu %.3fs" % [
			_owner_name(),
			_attack_instance_id,
			reduction_percent,
			factor,
			angle_red * 100.0,
			slide_red * 100.0,
			current_rotation,
			new_end_angle,
			remaining_time
		])


# ================================================================
# AI, faksi, penerima damage, dan registry clash
# ================================================================

# Titik masuk serangan untuk AI (M1, satu ayunan per panggilan).
# Diabaikan jika masih menyerang (termasuk recovery), jadi AI tidak bisa membatalkan atau
# menumpuk ayunan. Combo tidak berlanjut karena attack_held (dari input) selalu false untuk AI.
func request_attack() -> void:
	if is_attacking:
		return

	_start_new_combo()


# CHANGED: [CLASH] cari faksi dan root pemilik: ancestor pertama di group "player" atau "enemy".
func _resolve_ownership() -> void:
	var node: Node = self

	while node != null:
		for faction in FACTION_GROUPS:
			if node.is_in_group(faction):
				_own_faction = faction
				_owner_node = node
				return

		node = node.get_parent()

	_own_faction = &""
	_owner_node = null


# CHANGED: [CLASH] root pemilik controller ini (null jika group player/enemy belum dipasang).
func get_owner_node() -> Node:
	if _owner_node == null or not is_instance_valid(_owner_node):
		_resolve_ownership()

	return _owner_node


# CHANGED: [CLASH] daftarkan controller lewat metadata di root pemilik dan di node Hitbox.
# Root pemilik dipakai jalur body (target = root), Hitbox dipakai jalur area (senjata vs senjata).
func _register_clash_lookup() -> void:
	if _owner_node != null:
		_owner_node.set_meta(META_CONTROLLER, self)

	if hitbox != null:
		hitbox.set_meta(META_CONTROLLER, self)


# CHANGED: [CLASH] ambil controller dari metadata sebuah node (null jika tidak ada atau sudah freed).
func _get_controller_from_meta(node: Node) -> AttackController:
	if node == null or not is_instance_valid(node):
		return null

	if not node.has_meta(META_CONTROLLER):
		return null

	var value: Variant = node.get_meta(META_CONTROLLER)

	if not is_instance_valid(value):
		return null

	return value as AttackController


# true jika target satu faksi dengan pemilik controller.
func _is_friendly(target: Node) -> bool:
	if _own_faction == &"":
		_resolve_ownership()

	if _own_faction == &"":
		return false

	return target.is_in_group(_own_faction)


# Node penerima damage: target sendiri jika punya take_damage(), atau child bertipe PlayerHealth.
func _get_damage_receiver(target: Node) -> Node:
	if target == null or not is_instance_valid(target):
		return null

	if target.has_method("take_damage"):
		return target

	for child in target.get_children():
		if child is PlayerHealth:
			return child

	return null


# CHANGED: [CLASH] nama pemilik untuk log (membedakan log player dan dummy).
func _owner_name() -> String:
	if _owner_node != null and is_instance_valid(_owner_node):
		return String(_owner_node.name)

	return String(name)


# CHANGED: [CLASH] cetak layer/mask hitbox satu kali di _ready untuk verifikasi setup (angka = nomor layer).
func _print_hitbox_layers() -> void:
	if hitbox == null or not debug_print_stats:
		return

	print("HITBOX SETUP | %s | layer %s | mask %s | monitoring=%s | monitorable=%s | faction=%s" % [
		_owner_name(),
		_bits_to_layers(hitbox.collision_layer),
		_bits_to_layers(hitbox.collision_mask),
		hitbox.monitoring,
		hitbox.monitorable,
		_own_faction
	])


func _bits_to_layers(bits: int) -> Array[int]:
	var result: Array[int] = []

	for i in range(32):
		if bits & (1 << i):
			result.append(i + 1)

	return result


# ================================================================
# Multi-Clash, Direct Hit, Splash Damage, Shockwave (M2 dan Charged M2)
# Alur: tiap overlap target diproses berurutan di _try_hit_m2.
#   clash_current berkurang sebesar clash musuh (penyerang menang).
#   Direct hit = damage penuh x (clash_sisa / clash_awal), hanya target yang kalah clash.
#   Swing selesai atau kalah -> _queue_m2_splash -> _start_m2_splash (physics frame berikutnya).
# ================================================================

# Reset semua state multi-clash dan splash instance M2.
func _reset_m2_clash_state() -> void:
	_m2_clash_initial = 0.0
	_m2_clash_current = 0.0
	_m2_direct_full_damage = 0.0
	_m2_splash_radius = 0.0
	_m2_clash_records.clear()
	_m2_clash_targets.clear()
	_m2_direct_hit_targets.clear()
	_m2_splash_targets.clear()
	_m2_lag_stop = false


# Sisa clash / clash awal, dibatasi 0..1. Clash awal <= 0 berarti 0 persen.
func _get_clash_percent(clash_value: float) -> float:
	if _m2_clash_initial <= 0.0:
		return 0.0

	return clampf(clash_value / _m2_clash_initial, 0.0, 1.0)


# Rasio = clash_kalah / clash_menang. Pemenang INF (ground) = 0. Dua-duanya 0 = 1.0.
func _get_clash_ratio(player_clash: float, target_clash: float, player_lost: bool) -> float:
	# CHANGED: [REFACTOR] delegate ke ClashResolver (pure). Perilaku identik.
	return ClashResolver.get_ratio(player_clash, target_clash, player_lost)


# Radius splash: M2 tap = base, Charged M2 = lerp(base, max, charge_fraction).
func _get_splash_radius(charge_fraction: float) -> float:
	if weapon_data == null:
		return 0.0

	var base_radius: float = maxf(_finite_or(weapon_data.m2_base_splash_radius, 0.0), 0.0)
	var max_radius: float = maxf(_finite_or(weapon_data.m2_max_splash_radius, base_radius), 0.0)

	return lerpf(base_radius, max_radius, clampf(charge_fraction, 0.0, 1.0))


# Lag setelah clash ke-2 -> hentikan splash sisa dan clash ke-3 dst.
# TODO: verifikasi runtime: simulasikan lag (turunkan LAG_DELTA_THRESHOLD ke 0.001 untuk tes).
func _check_m2_lag(delta: float) -> void:
	if _attack_mode != AttackMode.M2 or _m2_lag_stop:
		return

	if _m2_clash_records.size() < 2:
		return

	if delta > LAG_DELTA_THRESHOLD:
		_m2_lag_stop = true

		if debug_print_hits:
			print("LAG STOP   | instance %d | delta %.3fs | clash diproses %d | splash sisa dan clash berikutnya dihentikan" % [
				_attack_instance_id,
				delta,
				_m2_clash_records.size()
			])


func _track_clash_target(target: Node) -> void:
	_m2_clash_targets[target.get_instance_id()] = true


func _track_direct_hit_target(target: Node) -> void:
	_m2_direct_hit_targets[target.get_instance_id()] = true


# Akumulasi damage splash per target (target kena A dan B = dijumlahkan).
func _track_splash_target(target: Node, damage: float) -> void:
	var target_id: int = target.get_instance_id()

	if _m2_splash_targets.has(target_id):
		var entry: Dictionary = _m2_splash_targets[target_id]
		entry["damage"] = float(entry["damage"]) + damage
	else:
		_m2_splash_targets[target_id] = {"node": target, "damage": damage}


# Proses satu target pada swing M2.
# TODO: verifikasi runtime: 3 target (clash 200 vs 100/100/100), ground, dan non-clash body.
func _try_hit_m2(target: Node) -> void:
	# CHANGED: [REFACTOR] filter faction via TargetFilter (pure). Perilaku identik.
	# Jalur ini juga hanya dipanggil dari _try_hit.
	if TargetFilter.is_friendly(target, _own_faction):
		return

	# Lag setelah clash ke-2: clash ke-3 dst tidak diproses.
	if _m2_lag_stop and _m2_clash_records.size() >= 2:
		if debug_print_hits:
			print("LAG STOP   | instance %d | target %s dilewati" % [_attack_instance_id, target.name])
		return

	var is_ground: bool = target.is_in_group(GROUND_GROUP)

	# CHANGED: [V4-M2] Clash hanya jika target sedang swing (hitbox aktif). Idle = direct hit biasa.
	var target_controller: AttackController = _get_controller_from_meta(target)

	var is_target_swinging: bool = false
	if target_controller != null:
		is_target_swinging = target_controller._is_swinging()

	# Body tanpa clash (idle atau tanpa controller): direct hit biasa, tanpa mengurangi clash dan tanpa splash.
	if not is_ground and not is_target_swinging:
		var body_damage: float = _m2_direct_full_damage * _get_clash_percent(_m2_clash_current)
		_track_direct_hit_target(target)
		_register_hit(target, body_damage)
		return

	# Sampai di sini: target sedang swing (atau ground).
	var target_clash: float = INF
	if not is_ground:
		target_clash = target_controller.get_defensive_clash_force()

	var clash_before: float = _m2_clash_current
	var player_lost: bool = clash_before < target_clash
	var ratio: float = _get_clash_ratio(clash_before, target_clash, player_lost)

	var clash_after: float = 0.0

	if not player_lost:
		clash_after = maxf(clash_before - target_clash, 0.0)

	if debug_print_hits:
		var result_text: String = "WON"

		if player_lost:
			result_text = "LOST"

		print("CLASH CHECK | %s | instance %d | target %s | attacker %.2f vs target %.2f | %s" % [
			_owner_name(),
			_attack_instance_id,
			target.name,
			clash_before,
			target_clash,
			result_text
		])

	# VFX flash Clash: hanya clash pertama per instance (tidak diubah).
	if not _vfx_triggered_this_instance:
		_vfx_triggered_this_instance = true
		_spawn_clash_vfx(clash_before, target_clash)

	# Pembagian shockwave: ground A=0 B=1; kalah A=1 B=0; menang A=rasio B=1-rasio (seri = rasio 1).
	var ratio_a: float = ratio
	var ratio_b: float = 1.0 - ratio

	if is_ground:
		ratio_a = 0.0
		ratio_b = 1.0
	elif player_lost:
		ratio_a = 1.0
		ratio_b = 0.0

	var contact_point: Vector2 = _get_hitbox_contact_point()
	var body_position: Vector2 = contact_point

	# Ground tidak punya "body" yang berarti: shockwave B memakai titik kontak.
	if not is_ground and target is Node2D:
		body_position = (target as Node2D).global_position

	_m2_clash_records.append({
		"target_id": target.get_instance_id(),
		"ratio": ratio,
		"ratio_a": ratio_a,
		"ratio_b": ratio_b,
		"contact": contact_point,
		"body_pos": body_position,
		"is_ground": is_ground,
		"lost": player_lost
	})
	_track_clash_target(target)
	_m2_clash_current = clash_after

	if debug_print_hits:
		print("M2 CLASH   | instance %d | #%d | target %s | clash %.2f -> %.2f / %.2f (%.0f%%) | ratio %.3f | shockwave A %.3f B %.3f" % [
			_attack_instance_id,
			_m2_clash_records.size(),
			target.name,
			clash_before,
			clash_after,
			_m2_clash_initial,
			_get_clash_percent(clash_after) * 100.0,
			ratio,
			ratio_a,
			ratio_b
		])

	# Direct hit: hanya target yang kalah clash. Damage = penuh x (clash sisa / clash awal).
	if is_ground:
		# Ground: direct hit 100 persen (ground umumnya tidak punya take_damage).
		if debug_print_hits:
			print("GROUND IMPACT | instance %d | target %s | damage penuh %.2f" % [
				_attack_instance_id,
				target.name,
				_m2_direct_full_damage
			])

		if target.has_method("take_damage"):
			target.call("take_damage", _m2_direct_full_damage, _attack_instance_id, _current_pattern_index)
	elif not player_lost:
		_track_direct_hit_target(target)
		_register_hit(target, _m2_direct_full_damage * _get_clash_percent(clash_after))

	# CHANGED: [SLOWDOWN] menang Clash (bukan ground) -> pemenang tipis diperlambat. ratio = loser / winner.
	if not player_lost and not is_ground:
		_apply_near_clash_slowdown(ratio)

	# Penyerang kalah: sama dengan M1 (swing berhenti, angle revert, hit berikutnya diabaikan).
	if player_lost:
		var angle_stop: float = 0.0

		if weapon_pivot != null:
			angle_stop = weapon_pivot.rotation_degrees

		_clash_lost_instance = _attack_instance_id
		_hitbox_active = false
		_on_clash_lost.call_deferred(_attack_instance_id, angle_stop)


# Jadwalkan splash untuk instance M2 ini (sekali saja per instance).
func _queue_m2_splash(instance_id: int) -> void:
	if _attack_mode != AttackMode.M2:
		return

	if _splash_queued_instance == instance_id:
		return

	_splash_queued_instance = instance_id

	if _m2_clash_records.is_empty():
		return

	_m2_splash_job = {"instance": instance_id}


# Bangun daftar shockwave dari record clash.
# 1 clash : A = rasio_A x Dmax, B = rasio_B x Dmax.
# >= 2    : clash 1 = budget rasio_1, clash 2 = sisa (1 - rasio_1), clash 3+ = tidak ada;
#           di dalam budget tiap clash, A/B dibagi rasio_A / rasio_B.
# Lag stop : hanya clash 1 (sisa dibatalkan).
func _build_splash_waves() -> Array[Dictionary]:
	var waves: Array[Dictionary] = []
	var count: int = _m2_clash_records.size()

	if count <= 0:
		return waves

	var budgets: Array[float] = [1.0]

	if count >= 2:
		var first_share: float = clampf(float(_m2_clash_records[0]["ratio"]), 0.0, 1.0)
		budgets = [first_share, 1.0 - first_share]

		if _m2_lag_stop:
			budgets = [first_share]

	for i in range(budgets.size()):
		var record: Dictionary = _m2_clash_records[i]
		var budget: float = budgets[i]

		var fraction_a: float = budget * float(record["ratio_a"])
		var fraction_b: float = budget * float(record["ratio_b"])

		if fraction_a > 0.0:
			waves.append({"clash": i + 1, "kind": "A", "center": record["contact"], "fraction": fraction_a})

		if fraction_b > 0.0:
			waves.append({"clash": i + 1, "kind": "B", "center": record["body_pos"], "fraction": fraction_b})

	return waves


# Eksekusi splash + shockwave. Dipanggil dari _physics_process.
# Splash hanya ke target LAIN (bukan target clash dan bukan target direct hit).
# Timing VISUAL shockwave mengikuti hasil clash. Damage tetap INSTAN.
#   KALAH : Shockwave A muncul instan (B tidak ada karena damage 0).
#   MENANG: Shockwave B (body) instan, lalu Shockwave A (kontak senjata) setelah
#           SHOCKWAVE_VISUAL_DELAY detik (timer, tidak memblokir frame atau damage).
func _start_m2_splash() -> void:
	var job: Dictionary = _m2_splash_job
	_m2_splash_job = {}

	if int(job.get("instance", -1)) != _attack_instance_id:
		return

	if weapon_data == null or _m2_clash_records.is_empty():
		return

	var splash_percent: float = _safe_multiplier(weapon_data.m2_splash_damage_percent)
	var splash_dmax: float = maxf(_finite_or(_m2_direct_full_damage * splash_percent, 0.0), 0.0)
	var waves: Array[Dictionary] = _build_splash_waves()

	_m2_splash_targets.clear()

	if debug_print_hits:
		print("SPLASH START | instance %d | clash %d | Splash_Dmax %.2f | radius %.1f | gelombang %d | lag_stop=%s" % [
			_attack_instance_id,
			_m2_clash_records.size(),
			splash_dmax,
			_m2_splash_radius,
			waves.size(),
			_m2_lag_stop
		])

	for wave in waves:
		var center: Vector2 = wave["center"]
		var fraction: float = float(wave["fraction"])
		var wave_damage: float = splash_dmax * fraction
		var is_wave_a: bool = String(wave["kind"]) == "A"

		# Cari hasil clash gelombang ini (kalah / menang) dari record clash.
		var clash_index: int = int(wave["clash"]) - 1
		var player_lost_clash: bool = false

		if clash_index >= 0 and clash_index < _m2_clash_records.size():
			player_lost_clash = bool(_m2_clash_records[clash_index]["lost"])

		# Hanya Shockwave A saat MENANG yang tertunda. Selain itu instan.
		var visual_delay: float = 0.0

		if is_wave_a and not player_lost_clash:
			visual_delay = _safe_duration(SHOCKWAVE_VISUAL_DELAY)

		if debug_print_hits:
			print("SHOCKWAVE %s | clash #%d | center %s | fraction %.3f | damage %.2f | clash %s | visual delay %.3fs" % [
				String(wave["kind"]),
				int(wave["clash"]),
				center,
				fraction,
				wave_damage,
				"LOST" if player_lost_clash else "WON",
				visual_delay
			])

		# Spawn visual. Instan lewat _spawn_shockwave; tertunda lewat timer.
		if visual_delay <= 0.0:
			_spawn_shockwave(center, is_wave_a)
		elif shockwave_vfx_pool != null:
			# Simpan salinan nilai sekarang. _m2_splash_radius dan state lain bisa berubah
			# (attack berikutnya atau interrupt) sebelum timer habis.
			var delayed_pool: ShockwaveVfxPool = shockwave_vfx_pool
			var delayed_radius: float = _m2_splash_radius
			var delayed_color: Color = SHOCKWAVE_COLOR_A
			var delayed_duration: float = weapon_data.m2_shockwave_duration
			var delayed_expand: float = weapon_data.m2_shockwave_expand_speed
			var delayed_fade: float = weapon_data.m2_shockwave_fade_speed
			var delayed_log: bool = debug_print_hits

			var delayed_spawn: Callable = func() -> void:
				if delayed_pool == null or not is_instance_valid(delayed_pool):
					return

				var spawned: bool = delayed_pool.spawn(
					center,
					delayed_radius,
					delayed_color,
					delayed_duration,
					delayed_expand,
					delayed_fade
				)

				if delayed_log:
					print("SHOCKWAVE VFX | (delayed) center %s | radius %.1f | spawned=%s | pool tersedia %d" % [
						center,
						delayed_radius,
						spawned,
						delayed_pool.get_available_count()
					])

			get_tree().create_timer(visual_delay).timeout.connect(delayed_spawn)

		if wave_damage <= 0.0:
			continue

		for body in _calculate_splash_targets(center, _m2_splash_radius):
			if body.is_ancestor_of(hitbox):
				continue

			# Splash tidak mengenai target se-faksi.
			if _is_friendly(body):
				continue

			var body_id: int = body.get_instance_id()

			if _m2_clash_targets.has(body_id) or _m2_direct_hit_targets.has(body_id):
				continue

			# Cek receiver, bukan has_method di body.
			if _get_damage_receiver(body) == null:
				continue

			_track_splash_target(body, wave_damage)

	for entry in _m2_splash_targets.values():
		var splash_entry: Dictionary = entry
		_apply_splash_damage(splash_entry["node"] as Node, float(splash_entry["damage"]))

	_m2_splash_targets.clear()


# Cari body dalam lingkaran (center, radius). Mask sama dengan mask Hitbox.
func _calculate_splash_targets(center: Vector2, radius: float) -> Array[Node]:
	var result: Array[Node] = []

	if weapon_pivot == null or hitbox == null or radius <= 0.0:
		return result

	var world: World2D = weapon_pivot.get_world_2d()

	if world == null:
		return result

	var shape := CircleShape2D.new()
	shape.radius = radius

	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, center)
	params.collision_mask = hitbox.collision_mask
	params.collide_with_bodies = true
	params.collide_with_areas = false

	var hits: Array[Dictionary] = world.direct_space_state.intersect_shape(params, SPLASH_MAX_RESULTS)

	for hit in hits:
		var node := hit.get("collider") as Node

		if node != null and is_instance_valid(node):
			result.append(node)

	return result


func _apply_splash_damage(target: Node, damage: float) -> void:
	if target == null or not is_instance_valid(target):
		return

	if damage <= 0.0:
		return

	if debug_print_hits:
		print("SPLASH HIT | instance %d | target %s | damage %.2f" % [
			_attack_instance_id,
			target.name,
			damage
		])

	var receiver: Node = _get_damage_receiver(target)

	if receiver != null:
		receiver.call("take_damage", damage, _attack_instance_id, _current_pattern_index)


# Munculkan satu shockwave dari pool. Pool kosong atau belum di-assign = tanpa visual.
func _spawn_shockwave(center: Vector2, is_wave_a: bool) -> void:
	if shockwave_vfx_pool == null or weapon_data == null:
		return

	var wave_color: Color = SHOCKWAVE_COLOR_B

	if is_wave_a:
		wave_color = SHOCKWAVE_COLOR_A

	var spawned: bool = shockwave_vfx_pool.spawn(
		center,
		_m2_splash_radius,
		wave_color,
		weapon_data.m2_shockwave_duration,
		weapon_data.m2_shockwave_expand_speed,
		weapon_data.m2_shockwave_fade_speed
	)

	if debug_print_hits:
		print("SHOCKWAVE VFX | center %s | radius %.1f | spawned=%s | pool tersedia %d" % [
			center,
			_m2_splash_radius,
			spawned,
			shockwave_vfx_pool.get_available_count()
		])


# ================================================================
# M2 (tap) dan Charged M2 (tahan klik kanan)
# Alur tap : M2_WINDUP -> M2_SWING -> M2_RECOVERY -> IDLE
# Alur hold: M2_WINDUP -> M2_CHARGE -> (lepas) M2_SWING -> M2_RECOVERY -> IDLE
# Hitbox, Clash, VFX, slide, dan interrupt memakai jalur yang sama dengan M1.
# ================================================================

# Informasi untuk M2ChargeIndicator.
func is_m2_charging() -> bool:
	return _m2_charge_active


func get_m2_charge_percentage() -> float:
	return _m2_charge_percentage


# Nilai M2 = nilai M1 (dari CombatCalculator lewat PlayerStats) x pengali M2 dari WeaponData.
func _get_m2_attack_speed() -> float:
	var speed: float = _get_attack_speed() * _safe_multiplier(weapon_data.m2_base_attack_speed_multiplier)

	return maxf(_finite_or(speed, 1.0), CombatCalculator.MIN_ATTACK_SPEED)


func _get_m2_recovery_duration() -> float:
	return _safe_duration(_get_recovery_duration() * _safe_multiplier(weapon_data.m2_base_recovery_multiplier))


# Technical safety: waktu charge minimal 0.01 detik (mencegah pembagian dengan nol).
func _get_m2_charge_time() -> float:
	return maxf(_finite_or(weapon_data.m2_charge_time, 2.0), 0.01)


# charge_multiplier = 1 + (m2_max_charge_bonus_multiplier - 1) x charge_fraction
func _get_charge_multiplier(charge_fraction: float) -> float:
	var bonus: float = _finite_or(weapon_data.m2_max_charge_bonus_multiplier, 1.0)
	var multiplier: float = 1.0 + (bonus - 1.0) * clampf(charge_fraction, 0.0, 1.0)

	return maxf(_finite_or(multiplier, 1.0), 0.0)


# Technical safety: pengali tidak boleh NaN, Infinity, atau negatif.
func _safe_multiplier(value: float) -> float:
	if is_nan(value) or is_inf(value):
		return 1.0

	return maxf(value, 0.0)


# Technical safety: ganti NaN atau Infinity dengan nilai aman.
func _finite_or(value: float, fallback: float) -> float:
	if is_nan(value) or is_inf(value):
		return fallback

	return value

# CHANGED: [DEBUG-VISUAL] Format state visual saat ini untuk log.
# Aman dipanggil meskipun weapon_visual_pivot == null.
func _visual_state_text() -> String:
	if weapon_visual_pivot == null or not is_instance_valid(weapon_visual_pivot):
		return "visual=N/A"
	return "skew=%.3fr scale=(%.3f,%.3f)" % [
		weapon_visual_pivot.skew,
		weapon_visual_pivot.scale.x,
		weapon_visual_pivot.scale.y
	]


# CHANGED: [DEBUG-VISUAL] Cek apakah visual benar-benar netral (toleransi floating-point).
func _is_visual_neutral() -> bool:
	if weapon_visual_pivot == null or not is_instance_valid(weapon_visual_pivot):
		return true
	return (
		absf(weapon_visual_pivot.skew) < 0.001
		and absf(weapon_visual_pivot.scale.x - 1.0) < 0.001
		and absf(weapon_visual_pivot.scale.y - 1.0) < 0.001
	)

# Mulai M2. Hanya dipanggil saat tidak sedang menyerang (M1 atau M2 tidak overlap).
# Hanya m2_attack_patterns[0] yang dipakai (M2 tidak punya combo).
func _start_m2() -> void:
	if not _start_m2_validate():
		return

	# CHANGED: [STAMINA] Hanya CEK (tanpa potong). Potongan di _start_m2_swing().
	# Regen hanya menambah stamina, jadi cek ini menjamin potongan saat swing berhasil.
	if not _can_afford_stamina(weapon_data.m2_stamina_cost, "M2"):
		return

	var pattern: AttackPattern = weapon_data.m2_attack_patterns[0]

	is_attacking = true
	_attack_mode = AttackMode.M2

	# Attack instance baru.
	_attack_instance_id += 1
	var instance_id: int = _attack_instance_id

	_start_m2_reset_state(instance_id)

	var angles: Dictionary = _start_m2_compute_angles(pattern)
	var timings: Dictionary = _start_m2_compute_timings(pattern)

	_start_m2_log_start(instance_id, timings)
	_start_m2_build_tween(instance_id, angles, timings)


# CHANGED: [REFACTOR T5] Validasi awal _start_m2(). Isi dipindah apa adanya.
func _start_m2_validate() -> bool:
	if weapon_pivot == null:
		return false

	if weapon_data == null:
		print("ERROR: WeaponData kosong")
		return false

	if weapon_data.m2_attack_patterns.is_empty() or weapon_data.m2_attack_patterns[0] == null:
		print("ERROR: M2 - m2_attack_patterns kosong atau pattern pertama kosong")
		return false

	return true


# CHANGED: [REFACTOR T5] Reset state attack instance M2. Urutan statement sama dengan versi lama.
func _start_m2_reset_state(_instance_id: int) -> void:
	# Bersihkan tween dan state attack sebelumnya (sama seperti perform_attack).
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()

	_attack_tween = null
	_hitbox_active = false
	_attack_phase = "M2_WINDUP"
	_reset_combo()
	_reset_holder_to_base()
	_reset_weapon_pivot_position()
	# Bersihkan state multi-clash dan splash instance sebelumnya.
	_reset_m2_clash_state()

	_hit_targets.clear()
	_hit_count = 0
	_duplicate_blocked_count = 0
	_vfx_triggered_this_instance = false
	_m2_charge_active = false
	_m2_charge_percentage = 0.0
	_current_clash_multiplier = 1.0
	# CHANGED: [HIT] reset falloff (tidak dipakai jalur M2, direset agar state bersih per pattern).
	_multi_hit_falloff = 1.0
	# CHANGED: [V4] reset state Clash M1.
	_reset_m1_clash_state()
	_current_attack_force = 0.0
	_current_pattern_index = 1
	_reset_weapon_visual("attack-start-M2")

# CHANGED: [REFACTOR T5] Hitung sudut swing M2 dan simpan arah / titik awal / titik akhir.
func _start_m2_compute_angles(pattern: AttackPattern) -> Dictionary:
	var direction_multiplier: float = _get_direction_multiplier()
	var start_angle: float = pattern.start_angle * direction_multiplier
	_m2_end_angle = pattern.end_angle * direction_multiplier

	# Arah dan titik awal swing untuk angle revert saat kalah Clash.
	_current_swing_direction = signf(_m2_end_angle - start_angle)
	# CHANGED: [SLOWDOWN] simpan end angle swing M2.
	_current_end_angle = _m2_end_angle
	_current_start_angle = start_angle
	_set_visual_pattern(pattern)           # di _start_m2_compute_angles
	
	return {"start": start_angle, "end": _m2_end_angle}


# CHANGED: [REFACTOR T5] Hitung durasi dan slide M2; simpan parameter swing yang dipakai _start_m2_swing().
func _start_m2_compute_timings(pattern: AttackPattern) -> Dictionary:
	# Windup dan swing = duration / 2 dibagi attack speed M2. Recovery = recovery M2.
	var attack_speed: float = _get_m2_attack_speed()
	var start_delay_time: float = _safe_duration(pattern.start_delay / attack_speed)
	var half_duration_time: float = _safe_duration((pattern.duration / 2.0) / attack_speed)
	var recovery_time: float = _get_m2_recovery_duration()

	_m2_half_duration_time = half_duration_time
	_m2_recovery_time = recovery_time
	_current_recovery_duration = recovery_time
	_swing_expected_time = half_duration_time

	# Slide memakai konfigurasi AttackPattern yang sama dengan M1.
	var windup_slide_offset: Vector2 = _sanitize_vector(pattern.windup_slide_offset)
	var windup_slide_time: float = _safe_duration(pattern.windup_slide_duration / attack_speed)
	_m2_swing_slide_offset = _sanitize_vector(pattern.swing_slide_offset)
	_m2_swing_slide_time = _safe_duration(pattern.swing_slide_duration / attack_speed)

	return {
		"attack_speed": attack_speed,
		"start_delay": start_delay_time,
		"half_duration": half_duration_time,
		"recovery": recovery_time,
		"windup_slide_offset": windup_slide_offset,
		"windup_slide_time": windup_slide_time
	}


# CHANGED: [REFACTOR T5] Log awal M2 (format sama dengan versi lama).
func _start_m2_log_start(instance_id: int, timings: Dictionary) -> void:
	var attack_speed: float = timings["attack_speed"]
	var half_duration_time: float = timings["half_duration"]
	var recovery_time: float = timings["recovery"]

	if debug_print_hits:
		print("M2 START | instance %d | speed %.3f | windup %.3fs | swing %.3fs | recovery %.3fs" % [
			instance_id,
			attack_speed,
			half_duration_time,
			half_duration_time,
			recovery_time
		])


# CHANGED: [REFACTOR T5] Susun Tween windup M2: delay -> windup -> (setelah windup) _on_m2_windup_finished.
func _start_m2_build_tween(instance_id: int, angles: Dictionary, timings: Dictionary) -> void:
	var start_angle: float = angles["start"]
	var start_delay_time: float = timings["start_delay"]
	var half_duration_time: float = timings["half_duration"]
	var windup_slide_offset: Vector2 = timings["windup_slide_offset"]
	var windup_slide_time: float = timings["windup_slide_time"]

	var tween := create_tween()
	_attack_tween = tween

	tween.tween_interval(start_delay_time)

	# Windup: slide windup dimulai bersamaan dengan gerak windup.
	tween.tween_callback(_on_windup_started.bind(instance_id, windup_slide_offset, windup_slide_time))

	tween.tween_property(
		weapon_pivot,
		"rotation_degrees",
		start_angle,
		half_duration_time
	)

	_chain_windup_visual(tween, half_duration_time)

	# Setelah windup: tombol masih ditahan = charge, sudah lepas = swing langsung.
	tween.finished.connect(_on_m2_windup_finished.bind(instance_id))


func _on_m2_windup_finished(instance_id: int) -> void:
	# Abaikan jika instance sudah berganti atau attack sudah di-interrupt.
	if instance_id != _attack_instance_id:
		return

	if not is_attacking or _attack_mode != AttackMode.M2:
		return

	_attack_tween = null

	if Input.is_action_pressed("m2"):
		# Charged M2: pose windup ditahan, charge naik dari 0%.
		_attack_phase = "M2_CHARGE"
		_m2_charge_active = true
		_m2_charge_percentage = 0.0

		if debug_print_hits:
			print("M2 CHARGE START | instance %d | charge time %.2fs" % [
				instance_id,
				_get_m2_charge_time()
			])
	else:
		# M2 biasa (tap): tanpa charge.
		_start_m2_swing(instance_id)


# Charge naik linear 0% ke 100% selama m2_charge_time. Tidak ada overcharge atau auto-release.
func _update_m2_charge(delta: float) -> void:
	if not _m2_charge_active:
		return

	var charge_time: float = _get_m2_charge_time()

	_m2_charge_percentage = minf(_m2_charge_percentage + (delta / charge_time) * 100.0, 100.0)


# Shake di WeaponPivot.position (BUKAN rotation, BUKAN WeaponHolder).
# amplitude = m2_shake_max_amplitude x charge_fraction.
func _update_m2_shake(_delta: float) -> void:
	if weapon_pivot == null or weapon_data == null:
		return

	if not weapon_data.m2_shake_enabled:
		return

	var charge_fraction: float = clampf(_m2_charge_percentage / 100.0, 0.0, 1.0)
	var amplitude: float = maxf(_finite_or(weapon_data.m2_shake_max_amplitude, 0.0), 0.0) * charge_fraction
	var frequency: float = maxf(_finite_or(weapon_data.m2_shake_frequency, 0.0), 0.0)
	var time_seconds: float = Time.get_ticks_msec() / 1000.0

	var shake_offset: Vector2 = Vector2(
		sin(time_seconds * frequency * TAU) * amplitude,
		cos(time_seconds * frequency * TAU) * amplitude
	)

	weapon_pivot.position = _weapon_pivot_base_position + shake_offset


# Tombol dilepas saat charge: stop shake, reset posisi, lalu swing sesuai persentase charge.
func _on_m2_release() -> void:
	if not _m2_charge_active:
		return

	_m2_charge_active = false
	_reset_weapon_pivot_position()
	_start_m2_swing(_attack_instance_id)


# Kembalikan WeaponPivot ke base position (menghentikan sisa shake).
func _reset_weapon_pivot_position() -> void:
	if weapon_pivot != null:
		weapon_pivot.position = _weapon_pivot_base_position


# Swing M2 dengan nilai sesuai charge:
#   Damage = M1_FinalDamage x m2_base_attack_multiplier x charge_multiplier
#   Clash  = M1_Clash x m2_base_clash_multiplier x charge_multiplier (lewat _current_clash_multiplier)
func _start_m2_swing(instance_id: int) -> void:
	if instance_id != _attack_instance_id:
		return

	if weapon_pivot == null or weapon_data == null:
		return

	# CHANGED: [STAMINA] Potong sekali saat swing dimulai (tap dan Charged M2), SEBELUM damage/clash dihitung
	# agar penalti exhaustion ikut ke damage dan clash serangan ini.
	# Ditolak seharusnya mustahil (sudah dicek di _start_m2 dan regen hanya menambah);
	# fallback aman: batalkan serangan lewat interrupt_attack().
	# TODO: verifikasi runtime: STAMINA CONSUME muncul tepat saat "M2 SWING", bukan saat charge start.
	if not _try_consume_stamina(weapon_data.m2_stamina_cost):
		interrupt_attack()
		return

	var charge_fraction: float = clampf(_m2_charge_percentage / 100.0, 0.0, 1.0)
	var charge_multiplier: float = _get_charge_multiplier(charge_fraction)

	var damage: float = _get_final_attack_force() * _safe_multiplier(weapon_data.m2_base_attack_multiplier) * charge_multiplier
	_current_attack_force = maxf(_finite_or(damage, 0.0), 0.0)
	_current_clash_multiplier = _safe_multiplier(weapon_data.m2_base_clash_multiplier) * charge_multiplier

	# Inisialisasi multi-clash. Clash awal dihitung SETELAH _current_clash_multiplier diisi.
	_m2_direct_full_damage = _current_attack_force
	_m2_clash_initial = _get_player_clash_force()
	_m2_clash_current = _m2_clash_initial
	_m2_splash_radius = _get_splash_radius(charge_fraction)

	if debug_print_hits:
		print("M2 SWING | instance %d | charge %.0f%% | charge multiplier %.3f | damage %.2f | clash multiplier %.3f | clash awal %.2f | splash radius %.1f" % [
			instance_id,
			_m2_charge_percentage,
			charge_multiplier,
			_current_attack_force,
			_current_clash_multiplier,
			_m2_clash_initial,
			_m2_splash_radius
		])

	var tween := create_tween()
	_attack_tween = tween

	# Swing: slide swing dan hitbox ON lewat callback yang sama dengan M1.
	tween.tween_callback(_on_swing_started.bind(instance_id, _m2_swing_slide_offset, _m2_swing_slide_time))

	# CHANGED: [REFACTOR] swing + recovery via SwingTweenBuilder (disusun di tween yang sama).
	# Recovery: holder kembali ke base selama recovery M2.
	SwingTweenBuilder.chain_swing_and_recovery(
		tween,
		weapon_pivot,
		_m2_end_angle,
		_m2_half_duration_time,
		_m2_recovery_time,
		_on_swing_ended.bind(instance_id, _m2_recovery_time),
		_on_attack_finished,
		weapon_visual_pivot,
		_visual_swing_skew,
		_visual_swing_scale
	)


# Semua interupsi serangan harus lewat fungsi ini.
# Tween yang di-kill tidak memancarkan "finished", jadi state di-reset manual.
func interrupt_attack() -> void:
	var was_attacking: bool = is_attacking
	var interrupted_phase: String = _attack_phase

	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()

	_attack_tween = null
	_hitbox_active = false
	is_attacking = false
	_attack_phase = "IDLE"
	_reset_combo()

	# Hentikan charge M2, reset shake (posisi WeaponPivot), dan kembalikan mode ke M1.
	_m2_charge_active = false
	_m2_charge_percentage = 0.0
	_attack_mode = AttackMode.M1
	_reset_weapon_pivot_position()
	_reset_weapon_visual("interrupt")

	# Batalkan splash yang menunggu dan bersihkan state multi-clash.
	_m2_splash_job = {}
	_reset_m2_clash_state()
	# CHANGED: [V4] bersihkan state Clash M1.
	_reset_m1_clash_state()

	# Batalkan slide dan kembalikan WeaponHolder ke base position.
	_reset_holder_to_base()

	if weapon_pivot != null:
		weapon_pivot.rotation_degrees = 0.0

	var holder_offset: Vector2 = Vector2.ZERO

	if weapon_holder != null:
		holder_offset = weapon_holder.position - _holder_base_position

	# Log state setelah reset untuk membuktikan tidak ada state tersisa.
	if was_attacking and debug_print_hits:
		print("ATTACK INTERRUPTED | instance %d | phase %s | hits %d | is_attacking=%s | hitbox_active=%s | holder_offset=%s" % [
			_attack_instance_id,
			interrupted_phase,
			_hit_count,
			is_attacking,
			_hitbox_active,
			holder_offset
		])


func _on_attack_finished() -> void:
	_hitbox_active = false
	_attack_phase = "IDLE"
	is_attacking = false

	# Recovery selesai: pastikan holder tepat di base position.
	_reset_holder_to_base()

	# Pastikan WeaponPivot tepat di base position (tidak ada sisa shake).
	_m2_charge_active = false
	_reset_weapon_pivot_position()

	# CHANGED: [DEBUG-VISUAL] di-swap ke SEBELUM reset
	if debug_print_visual:
		print("[VIS] FINISHED | instance %d | pre-reset: %s | clean_natural=%s" % [
			_attack_instance_id,
			_visual_state_text(),
			"TRUE" if _is_visual_neutral() else "FALSE"
		])

	_reset_weapon_visual("attack-finished")
	# M2 tidak punya combo. Setelah recovery selesai kembali idle,
	# tidak melanjutkan combo M1 walaupun tombol attack ditahan.
	if _attack_mode == AttackMode.M2:
		_attack_mode = AttackMode.M1
		_reset_combo()
		return

	combo_step += 1

	if combo_step >= selected_combo_patterns.size():
		combo_step = 0

		if attack_held:
			_start_new_combo()
		else:
			_reset_combo()

	else:
		if attack_held:
			perform_attack()
		else:
			_reset_combo()


func _reset_combo() -> void:
	combo_step = 0
	selected_combo_patterns.clear()
