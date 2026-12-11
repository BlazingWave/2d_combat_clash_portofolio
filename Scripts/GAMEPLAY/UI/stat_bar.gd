extends Node2D
class_name StatBar

# ============================================================
# StatBar — Health + Stamina dalam 1 komponen (monolitik)
# ============================================================
# Struktur node yang diharapkan:
# StatBar (Node2D)
# ├── Border (ColorRect)
# ├── Divider (ColorRect)
# ├── HealthSection (Node2D)
# │   ├── HealthGlow / HealthBackground / HealthFill (ColorRect)
# └── StaminaSection (Node2D)
#     └── StaminaFill / StaminaGlow (ColorRect)
#
# URUTAN RENDER: child yang lebih akhir di scene tree digambar lebih depan.
# Glow harus berada SETELAH Fill-nya di tree agar pulse terlihat (path @onready tidak bergantung urutan).
#
# CHANGED: [STAMINA] Stamina V1 — layout (lebar total = health_bar_size.x):
#   Stamina >= 0 : fill dari x = 0, lebar = lebar total x persen positif. Warna konstan stamina_base_color.
#   Stamina <  0 : fill dari x = 0, lebar maks = |min| / max x lebar total (dari stamina_source) (makin negatif =
#                  memanjang ke kanan). Warna base -> min seiring persen negatif. Glow berdenyut.
#   Transisi 0 <-> negatif seketika (tanpa fade).
# ============================================================

@export_group("Debug")
@export var debug_enabled: bool = false
# CHANGED: tambah @export_range agar Inspector memaksa minimum 0.1
# (mencegah spam log jika tidak sengaja di-set ke 0.0)
@export_range(0.1, 10.0, 0.1) var debug_print_interval: float = 1.0

@export_group("Layout")
@export var health_bar_size: Vector2 = Vector2(100, 5)
@export var stamina_height: float = 5.0
@export var gap_between_bars: float = 2.0
@export var border_thickness: float = 2.0
@export var divider_thickness: float = 1.0

@export_group("Health Visual")
@export var health_base_color: Color = Color(1.0, 0.0, 0.0, 1.0)
@export var health_min_color: Color = Color(0.1, 0.0, 0.0, 1.0)
@export var health_background_color: Color = Color(0.15, 0.15, 0.15, 1.0)

@export_group("Health Glow")
@export var health_glow_enabled: bool = true
@export var health_glow_color: Color = Color(1.0, 0.3, 0.3, 1.0)
@export var health_glow_follows_fill: bool = true
@export var health_glow_static_alpha: float = 0.2

@export_group("Health Pulse")
@export var health_pulse_enabled: bool = true
@export_range(0.0, 1.0, 0.01) var health_pulse_threshold: float = 0.5
@export var health_pulse_base_frequency: float = 1.0
@export var health_pulse_max_frequency: float = 5.0
@export_range(0.0, 1.0, 0.01) var health_pulse_amplitude: float = 1.0

@export_group("Stamina Visual")
@export var stamina_base_color: Color = Color(1.0, 1.0, 0.0, 1.0)
@export var stamina_min_color: Color = Color(0.2, 0.2, 0.0, 1.0)

@export_group("Stamina Glow")
@export var stamina_glow_enabled: bool = true
@export var stamina_glow_color: Color = Color(1.0, 1.0, 0.3, 1.0)
@export_range(0.0, 1.0, 0.01) var stamina_glow_alpha: float = 0.4

# CHANGED: [STAMINA] zona negatif + pulse exhaustion. Tidak ada parameter warna baru (reuse Stamina Visual).
@export_group("Stamina Negative Zone")
@export var stamina_negative_pulse_enabled: bool = true
@export var stamina_negative_pulse_base_frequency: float = 0.5
@export var stamina_negative_pulse_max_frequency: float = 3.0
@export_range(0.0, 1.0, 0.01) var stamina_negative_pulse_amplitude: float = 1.0

@export_group("Divider")
@export var divider_color: Color = Color(0.05, 0.05, 0.05, 1.0)

@export_group("Border")
@export var border_color: Color = Color(0.4, 0.4, 0.4, 1.0)

@export_group("Data")
@export_range(0.0, 1.0, 0.001) var health_fill_percent: float = 1.0
# CHANGED: [STAMINA] Tanpa stamina_source: dipakai manual sebagai persen zona positif (0..1).
# Dengan stamina_source: diisi otomatis (bagian positif saja), tidak perlu diubah manual.
@export_range(0.0, 1.0, 0.001) var stamina_fill_percent: float = 1.0
@export var hp_source: Node = null
# CHANGED: [STAMINA] assign ke node PlayerStats (signal stamina_changed(current, max_value)).
@export var stamina_source: Node = null

@onready var _border: ColorRect = $Border
@onready var _divider: ColorRect = $Divider
@onready var _health_section: Node2D = $HealthSection
@onready var _health_glow: ColorRect = $HealthSection/HealthGlow
@onready var _health_background: ColorRect = $HealthSection/HealthBackground
@onready var _health_fill: ColorRect = $HealthSection/HealthFill
@onready var _stamina_section: Node2D = $StaminaSection
@onready var _stamina_glow: ColorRect = $StaminaSection/StaminaGlow
@onready var _stamina_fill: ColorRect = $StaminaSection/StaminaFill

var _last_health_fill: float = -1.0
# CHANGED: [STAMINA] _last_stamina_fill diganti _last_stamina_current (nilai mentah, bisa negatif).
var _last_stamina_current: float = INF
var _pulse_time: float = 0.0
# CHANGED: [STAMINA] fase pulse stamina terpisah (akumulasi delta x frekuensi), di-reset saat masuk zona negatif.
var _stamina_pulse_phase: float = 0.0
var _stamina_was_negative: bool = false
var _debug_timer: float = 0.0

# CHANGED: [STAMINA] state stamina mentah. Default = nilai PlayerStats V1 (dipakai bila tanpa stamina_source).
var _stamina_current: float = 100.0
var _stamina_max: float = 100.0
var _stamina_min: float = -30.0


func _ready() -> void:
	if debug_enabled:
		_print_debug_setup()

	# CHANGED: [STAMINA] hubungkan sumber stamina SEBELUM visual pertama (nilai awal dibaca langsung,
	# karena urutan _ready antar node tidak terjamin).
	_connect_stamina_source()

	_update_visual()

	if hp_source != null and hp_source.has_signal("hp_changed"):
		hp_source.hp_changed.connect(_on_hp_changed)
		if debug_enabled:
			print("[StatBar] Connected to hp_changed of ", hp_source.name)
	elif debug_enabled:
		print("[StatBar] INFO: hp_source tidak di-assign atau tidak punya signal hp_changed")


# CHANGED: [STAMINA] connect stamina_source seperti hp_source. Nilai awal + batas bawah dibaca dari sumber.
func _connect_stamina_source() -> void:
	if stamina_source == null:
		if debug_enabled:
			print("[StatBar] INFO: stamina_source tidak di-assign, stamina_fill_percent dipakai manual (tanpa zona negatif)")
		return

	if not stamina_source.has_signal("stamina_changed"):
		if debug_enabled:
			print("[StatBar] INFO: stamina_source tidak punya signal stamina_changed")
		return

	if stamina_source.has_method("get_stamina_max"):
		_stamina_max = float(stamina_source.call("get_stamina_max"))

	if stamina_source.has_method("get_stamina_min"):
		_stamina_min = float(stamina_source.call("get_stamina_min"))

	if stamina_source.has_method("get_stamina_current"):
		_stamina_current = float(stamina_source.call("get_stamina_current"))

	stamina_source.stamina_changed.connect(_on_stamina_changed)

	if debug_enabled:
		print("[StatBar] Connected to stamina_changed of ", stamina_source.name)


func _process(delta: float) -> void:
	# CHANGED: [STAMINA] _pulse_time kembali hanya untuk health pulse (perilaku asli).
	if health_pulse_enabled:
		_pulse_time += delta
		_update_health_pulse()

	# Tanpa stamina_source: turunkan nilai mentah dari stamina_fill_percent (bagian positif).
	if stamina_source == null:
		_stamina_current = stamina_fill_percent * _stamina_max

	if not is_equal_approx(_last_health_fill, health_fill_percent):
		_update_visual()

	if not is_equal_approx(_last_stamina_current, _stamina_current):
		_update_visual()

	# CHANGED: [STAMINA] fase pulse: akumulasi delta x frekuensi saat ini (tidak melompat saat frekuensi berubah),
	# reset ke 0 saat masuk zona negatif.
	var is_negative: bool = _stamina_current < 0.0

	if is_negative and not _stamina_was_negative:
		_stamina_pulse_phase = 0.0

	_stamina_was_negative = is_negative

	if is_negative:
		_stamina_pulse_phase += delta * _get_stamina_pulse_frequency()
		_update_stamina_glow()

	if debug_enabled:
		_debug_timer += delta
		# CHANGED: guard runtime, interval minimal 0.1s (cegah spam jika nilai tersimpan 0.0)
		var interval: float = maxf(debug_print_interval, 0.1)
		if _debug_timer >= interval:
			_debug_timer = 0.0
			_print_debug_runtime()


func _on_hp_changed(current_hp: float, max_hp: float) -> void:
	if debug_enabled:
		print("[StatBar] hp_changed: %.2f / %.2f" % [current_hp, max_hp])
	if max_hp <= 0.0:
		health_fill_percent = 0.0
	else:
		health_fill_percent = clampf(current_hp / max_hp, 0.0, 1.0)


# CHANGED: [STAMINA] terima nilai mentah. Tidak ada print per panggilan (sinyal dikirim tiap frame regen).
func _on_stamina_changed(current: float, max_value: float) -> void:
	_stamina_current = current
	_stamina_max = max_value

	if stamina_source != null and stamina_source.has_method("get_stamina_min"):
		_stamina_min = float(stamina_source.call("get_stamina_min"))

	if max_value <= 0.0:
		stamina_fill_percent = 0.0
	else:
		stamina_fill_percent = clampf(current / max_value, 0.0, 1.0)


# CHANGED: [STAMINA] persen zona negatif: 0 saat stamina 0, 1 saat stamina = batas bawah.
func _get_stamina_negative_percent() -> float:
	var min_abs: float = absf(_stamina_min)

	if min_abs <= 0.001:
		return 0.0

	return clampf(-_stamina_current / min_abs, 0.0, 1.0)


# CHANGED: [STAMINA] persen zona positif: 1 saat penuh, 0 saat stamina 0.
func _get_stamina_positive_percent() -> float:
	if _stamina_max <= 0.001:
		return 0.0

	return clampf(_stamina_current / _stamina_max, 0.0, 1.0)


func _update_visual() -> void:
	_last_health_fill = health_fill_percent
	_last_stamina_current = _stamina_current


	var health_clamped: float = clampf(health_fill_percent, 0.0, 1.0)

	var health_w: float = health_bar_size.x
	var health_h: float = health_bar_size.y
	var stamina_w: float = health_w
	var stamina_h: float = stamina_height

	var total_h: float = health_h + gap_between_bars + divider_thickness + stamina_h

	# Anchor: health di atas, stamina di bawah
	# Origin (0, 0) = kiri-atas health
	var origin: Vector2 = Vector2(-health_w / 2.0, -total_h)

	# === Health Section ===
	_health_section.position = origin

	# Health Background (hanya health)
	_health_background.size = Vector2(health_w, health_h)
	_health_background.position = Vector2.ZERO
	_health_background.color = health_background_color

	# Health Fill
	var health_fill_w: float = health_w * health_clamped
	_health_fill.size = Vector2(health_fill_w, health_h)
	_health_fill.position = Vector2.ZERO
	_health_fill.color = health_base_color.lerp(health_min_color, 1.0 - health_clamped)

	# Health Glow
	if health_glow_follows_fill:
		_health_glow.size = Vector2(health_fill_w, health_h)
	else:
		_health_glow.size = Vector2(health_w, health_h)
	_health_glow.position = Vector2.ZERO

	# === Divider ===
	var divider_y: float = origin.y + health_h + gap_between_bars
	_divider.size = Vector2(health_w, divider_thickness)
	_divider.position = Vector2(origin.x, divider_y)
	_divider.color = divider_color

	# === Stamina Section ===
	var stamina_y: float = divider_y + divider_thickness
	_stamina_section.position = Vector2(origin.x, stamina_y)

	# CHANGED: [STAMINA] lebar zona negatif = skala logika stamina (|min| / max), dibaca dari source.
	var neg_zone_w: float = stamina_w * clampf(absf(_stamina_min) / maxf(_stamina_max, 0.001), 0.0, 1.0)
	
	var fill_x: float = 0.0
	var fill_w: float = 0.0
	var fill_color: Color = stamina_base_color

	if _stamina_current >= 0.0:
		# Positif: lebar penuh dari x = 0. Warna konstan (tidak menggelap saat stamina turun).
		fill_w = stamina_w * _get_stamina_positive_percent()
		fill_color = stamina_base_color
	else:
		# Negatif: maks neg_zone_w, memanjang ke kanan. base di 0%, min di 100%.
		var neg_percent: float = _get_stamina_negative_percent()
		fill_w = neg_zone_w * neg_percent
		fill_color = stamina_base_color.lerp(stamina_min_color, neg_percent)

	_stamina_fill.size = Vector2(fill_w, stamina_h)
	_stamina_fill.position = Vector2(fill_x, 0.0)
	_stamina_fill.color = fill_color

	# Stamina Glow mengikuti rect fill. Alpha diatur di _update_stamina_glow().
	_stamina_glow.size = Vector2(fill_w, stamina_h)
	_stamina_glow.position = Vector2(fill_x, 0.0)

	# CHANGED: [STAMINA] glow dipanggil tiap visual berubah (termasuk _ready).
	_update_stamina_glow()

	# === Border (mengelilingi total) ===
	_border.size = Vector2(health_w + border_thickness * 2.0, total_h + border_thickness * 2.0)
	_border.position = Vector2(origin.x - border_thickness, origin.y - border_thickness)
	_border.color = border_color


func _update_health_pulse() -> void:
	if not health_glow_enabled:
		_health_glow.color = Color(0, 0, 0, 0)
		return

	if health_fill_percent > health_pulse_threshold:
		# Glow redup konstan
		var c: Color = health_glow_color
		c.a = health_glow_static_alpha
		_health_glow.color = c
		return

	# Hitung frekuensi berdasarkan fill_percent
	var t: float = (health_pulse_threshold - health_fill_percent) / health_pulse_threshold
	t = clampf(t, 0.0, 1.0)
	var freq: float = lerpf(health_pulse_base_frequency, health_pulse_max_frequency, t)

	# Pulse
	var pulse_value: float = (sin(_pulse_time * TAU * freq) + 1.0) * 0.5
	var intensity: float = pulse_value * health_pulse_amplitude

	var c2: Color = health_glow_color
	c2.a = clampf(intensity, 0.0, 1.0)
	_health_glow.color = c2


# CHANGED: [STAMINA] stamina >= 0: glow konstan (stamina_glow_alpha). stamina < 0: pulse
# (frekuensi naik dari base ke max sesuai persen zona negatif).
# CHANGED: [STAMINA] frekuensi pulse naik dari base ke max seiring persen zona negatif.
func _get_stamina_pulse_frequency() -> float:
	if _stamina_current >= 0.0 or not stamina_negative_pulse_enabled:
		return 0.0

	return lerpf(stamina_negative_pulse_base_frequency, stamina_negative_pulse_max_frequency, _get_stamina_negative_percent())


func _update_stamina_glow() -> void:
	if not stamina_glow_enabled:
		_stamina_glow.color = Color(0, 0, 0, 0)
		return

	var c: Color = stamina_glow_color

	if _stamina_current < 0.0 and stamina_negative_pulse_enabled:
		var pulse_value: float = (sin(_stamina_pulse_phase * TAU) + 1.0) * 0.5
		c.a = clampf(pulse_value * stamina_negative_pulse_amplitude, 0.0, 1.0)
	else:
		c.a = clampf(stamina_glow_alpha, 0.0, 1.0)

	_stamina_glow.color = c


# ============================================================
# DEBUG
# ============================================================

func _print_debug_setup() -> void:
	print("========== [StatBar] SETUP DEBUG ==========")
	print("Node: ", name, " | Parent: ", get_parent().name if get_parent() else "none")
	print("")
	print("--- CHILD ORDER ---")
	for i in range(get_child_count()):
		var child: Node = get_child(i)
		print("  [%d] %s (%s)" % [i, child.name, child.get_class()])
	print("")
	print("--- KONFIGURASI ---")
	print("health_bar_size: ", health_bar_size)
	print("stamina_height: ", stamina_height)
	print("gap_between_bars: ", gap_between_bars)
	print("divider_thickness: ", divider_thickness)
	print("border_thickness: ", border_thickness)
	print("health_fill_percent: ", health_fill_percent)
	print("stamina_fill_percent: ", stamina_fill_percent)
	print("health_pulse_enabled: ", health_pulse_enabled)
	print("health_pulse_threshold: ", health_pulse_threshold)
	print("stamina_glow_alpha: ", stamina_glow_alpha)
	# CHANGED: [STAMINA]
	
	print("stamina_negative_pulse: enabled=%s | %.2f - %.2f Hz | amplitude %.2f" % [
		stamina_negative_pulse_enabled,
		stamina_negative_pulse_base_frequency,
		stamina_negative_pulse_max_frequency,
		stamina_negative_pulse_amplitude
	])
	print("stamina_source: ", stamina_source.name if stamina_source != null else "none")
	print("==========================================")


func _print_debug_runtime() -> void:
	var freq: float = 0.0
	if health_pulse_enabled and health_fill_percent <= health_pulse_threshold:
		var t: float = (health_pulse_threshold - health_fill_percent) / health_pulse_threshold
		t = clampf(t, 0.0, 1.0)
		freq = lerpf(health_pulse_base_frequency, health_pulse_max_frequency, t)

	# CHANGED: [STAMINA] frekuensi pulse stamina negatif.
	var stamina_freq: float = 0.0
	if _stamina_current < 0.0 and stamina_negative_pulse_enabled:
		stamina_freq = lerpf(stamina_negative_pulse_base_frequency, stamina_negative_pulse_max_frequency, _get_stamina_negative_percent())

	print("--- [StatBar] RUNTIME ---")
	print("health_fill: %.2f | stamina_fill: %.2f" % [health_fill_percent, stamina_fill_percent])
	# CHANGED: [STAMINA]
	print("stamina: %.2f / %.1f (min %.1f) | zona %s | neg %.2f | pos %.2f" % [
		_stamina_current,
		_stamina_max,
		_stamina_min,
		"NEGATIF" if _stamina_current < 0.0 else "POSITIF",
		_get_stamina_negative_percent(),
		_get_stamina_positive_percent()
	])
	print("HealthFill: size=%s pos=%s color=%s" % [_health_fill.size, _health_fill.position, _health_fill.color])
	print("HealthBg:   size=%s pos=%s color=%s" % [_health_background.size, _health_background.position, _health_background.color])
	print("HealthGlow: size=%s pos=%s color=%s" % [_health_glow.size, _health_glow.position, _health_glow.color])
	print("Divider:    size=%s pos=%s" % [_divider.size, _divider.position])
	print("StaminaFill: size=%s pos=%s color=%s" % [_stamina_fill.size, _stamina_fill.position, _stamina_fill.color])
	print("StaminaGlow: size=%s pos=%s color=%s" % [_stamina_glow.size, _stamina_glow.position, _stamina_glow.color])
	print("Border:     size=%s pos=%s" % [_border.size, _border.position])
	print("Pulse freq: %.2f Hz | Stamina pulse freq: %.2f Hz" % [freq, stamina_freq])
	print("------------------------")
