extends PanelContainer
class_name StatDistributionPanel

@export var player_stats: PlayerStats
@export var warning_overlay_scene: PackedScene

@onready var _header: Label = $VBoxContainer/HeaderLabel
@onready var _limits_label: Label = $VBoxContainer/LimitsLabel
@onready var _auto_free_label: Label = $VBoxContainer/AutoFreeLabel
# CHANGED: FreeModeToggle sekarang di dalam FreeModeRow.
@onready var _free_toggle: CheckBox = $VBoxContainer/FreeModeRow/FreeModeToggle

# Anchor Radio Buttons (Inline)
var _anchor_group: ButtonGroup = ButtonGroup.new()
@onready var _radio_str: CheckBox = $VBoxContainer/StrRow/RadioSTR
@onready var _radio_res: CheckBox = $VBoxContainer/ResRow/RadioRES
@onready var _radio_sta: CheckBox = $VBoxContainer/StaRow/RadioSTA

# Rows
@onready var _str_slider: HSlider = $VBoxContainer/StrRow/HSlider
@onready var _str_box: LineEdit = $VBoxContainer/StrRow/LineEdit
@onready var _str_warn: Label = $VBoxContainer/StrRow/WarningIcon

@onready var _res_slider: HSlider = $VBoxContainer/ResRow/HSlider
@onready var _res_box: LineEdit = $VBoxContainer/ResRow/LineEdit
@onready var _res_warn: Label = $VBoxContainer/ResRow/WarningIcon

@onready var _sta_slider: HSlider = $VBoxContainer/StaRow/HSlider
@onready var _sta_box: LineEdit = $VBoxContainer/StaRow/LineEdit
@onready var _sta_warn: Label = $VBoxContainer/StaRow/WarningIcon

@onready var _reset_btn: Button = $VBoxContainer/ResetButton

var _is_updating_ui: bool = false
var _is_warning_cooldown: bool = false
var _slider_normal_style: StyleBoxFlat
var _slider_red_style: StyleBoxFlat
var _last_text: Dictionary = {"STR": "", "RES": "", "STA": ""}

func _ready() -> void:
	if not is_instance_valid(player_stats):
		push_warning("StatDistributionPanel: player_stats belum di-wire.")
		return
		
	_setup_styles()
	
	# Setup Radio Group
	_radio_str.button_group = _anchor_group
	_radio_res.button_group = _anchor_group
	_radio_sta.button_group = _anchor_group
	_radio_str.pressed.connect(_on_anchor_radio_pressed.bind("STR"))
	_radio_res.pressed.connect(_on_anchor_radio_pressed.bind("RES"))
	_radio_sta.pressed.connect(_on_anchor_radio_pressed.bind("STA"))
	
	player_stats.distribution_changed.connect(_refresh_ui)
	
	_str_slider.value_changed.connect(_on_slider_changed.bind("STR"))
	_res_slider.value_changed.connect(_on_slider_changed.bind("RES"))
	_sta_slider.value_changed.connect(_on_slider_changed.bind("STA"))
	
	_str_box.text_submitted.connect(_on_box_submitted.bind("STR"))
	_str_box.focus_exited.connect(_on_box_focus_exit.bind("STR"))
	_res_box.text_submitted.connect(_on_box_submitted.bind("RES"))
	_res_box.focus_exited.connect(_on_box_focus_exit.bind("RES"))
	_sta_box.text_submitted.connect(_on_box_submitted.bind("STA"))
	_sta_box.focus_exited.connect(_on_box_focus_exit.bind("STA"))
	
	_free_toggle.toggled.connect(_on_free_toggled)
	_reset_btn.pressed.connect(_on_reset_pressed)
	
	_refresh_ui()

func _setup_styles() -> void:
	_slider_normal_style = StyleBoxFlat.new()
	_slider_normal_style.bg_color = Color(0.2, 0.6, 1.0) # Biru
	_slider_red_style = StyleBoxFlat.new()
	_slider_red_style.bg_color = Color(1.0, 0.2, 0.2) # Merah

func _refresh_ui() -> void:
	if not is_instance_valid(player_stats): return
	_is_updating_ui = true
	
	var is_free = player_stats.is_free_mode()
	var auto_free = player_stats.is_auto_free_mode()
	
	# Update Header & Toggle
	if auto_free:
		_header.text = "STAT DISTRIBUTION (Auto Free Mode)"
		_free_toggle.disabled = true
		_free_toggle.set_pressed_no_signal(true)
		_radio_str.disabled = true; _radio_res.disabled = true; _radio_sta.disabled = true
		_auto_free_label.visible = true
		_limits_label.text = "BASE CUSTOM ACTIVE"
	elif is_free:
		_header.text = "STAT DISTRIBUTION (Free Mode)"
		_free_toggle.disabled = false
		_free_toggle.set_pressed_no_signal(true)
		_radio_str.disabled = true; _radio_res.disabled = true; _radio_sta.disabled = true
		_auto_free_label.visible = false
		_limits_label.text = "MIN 1% / 0.02X | MAX 500% / 10.0X"
	else:
		_header.text = "STAT DISTRIBUTION"
		_free_toggle.disabled = false
		_free_toggle.set_pressed_no_signal(false)
		_radio_str.disabled = false; _radio_res.disabled = false; _radio_sta.disabled = false
		_auto_free_label.visible = false
		_limits_label.text = "MIN 25% / 0.5X | MAX 100% / 2.0X"
		
	if not is_free:
		_radio_str.set_pressed_no_signal(player_stats.anchor == "STR")
		_radio_res.set_pressed_no_signal(player_stats.anchor == "RES")
		_radio_sta.set_pressed_no_signal(player_stats.anchor == "STA")
		
	var mults = player_stats.get_dist_multipliers()
	# CHANGED: persen = base x mult.
	var base = player_stats.get_base_distribution()
	# CHANGED: null guard.
	if base == null:
		_is_updating_ui = false
		return
	
	_update_row("STR", mults["str"], base.str_percent, _str_slider, _str_box, _str_warn, is_free)
	_update_row("RES", mults["res"], base.resilience_percent, _res_slider, _res_box, _res_warn, is_free)
	_update_row("STA", mults["sta"], base.stamina_percent, _sta_slider, _sta_box, _sta_warn, is_free)
	
	_is_updating_ui = false

func _update_row(stat: String, mult: float, base_percent: float, slider: HSlider, box: LineEdit, warn_icon: Label, is_free: bool) -> void:
	if is_free:
		slider.min_value = 0.02
		slider.max_value = 10.0
	else:
		if stat != player_stats.anchor:
			var anchor_val = player_stats._get_anchor_mult()
			slider.min_value = maxf(0.5, 0.5 / anchor_val)
			slider.max_value = minf(2.0, 2.0 / anchor_val)
		else:
			slider.min_value = 0.5
			slider.max_value = 2.0
			
	slider.set_value_no_signal(mult)
	
	# CHANGED: base x mult (menggantikan mult * 50.0).
	var percent = base_percent * mult
	box.text = "%.1f%%" % percent
	_last_text[stat] = box.text
	
	# Cek batas ekstrem (Bebas dari stamina)
	var is_red = (percent < 25.0 or percent > 100.0)
	
	# Ubah warna slider & ikon
	if is_red:
		slider.add_theme_stylebox_override("grabber_area", _slider_red_style)
		slider.add_theme_stylebox_override("grabber_area_highlight", _slider_red_style)
		slider.modulate = Color(1.0, 0.4, 0.4) # Tint handle jadi merah
		warn_icon.modulate.a = 1.0
	else:
		slider.add_theme_stylebox_override("grabber_area", _slider_normal_style)
		slider.add_theme_stylebox_override("grabber_area_highlight", _slider_normal_style)
		slider.modulate = Color.WHITE
		warn_icon.modulate.a = 0.0

func _on_anchor_radio_pressed(stat: String) -> void:
	if _is_updating_ui: return
	if player_stats.anchor == stat:
		return # Sudah aktif
		
	player_stats.set_anchor(stat)
	_refresh_ui()

func _on_slider_changed(value: float, stat: String) -> void:
	if _is_updating_ui: return
	
	if player_stats.is_free_mode():
		player_stats.set_multipliers_raw(_str_slider.value, _res_slider.value, _sta_slider.value)
	else:
		if stat == player_stats.anchor:
			player_stats.set_anchor_value(value)
		else:
			player_stats.set_secondary_value(stat, value)
			
	if not player_stats.is_free_mode():
		var anchor_val = player_stats._get_anchor_mult()
		var min_v = maxf(0.5, 0.5 / anchor_val)
		var max_v = minf(2.0, 2.0 / anchor_val)
		if stat != player_stats.anchor:
			if is_equal_approx(value, min_v) or is_equal_approx(value, max_v):
				_show_warning("Batas tercapai! Nilai tidak bisa lebih ekstrem.")

func _on_box_submitted(new_text: String, stat: String) -> void:
	_apply_box_value(new_text, stat)

func _on_box_focus_exit(stat: String) -> void:
	var box = _str_box if stat == "STR" else (_res_box if stat == "RES" else _sta_box)
	if box.text == _last_text[stat]:
		return
	_apply_box_value(box.text, stat)

func _apply_box_value(text: String, stat: String) -> void:
	if _is_updating_ui: return
	if text.strip_edges().is_empty():
		_refresh_ui()
		return
		
	var cleaned = text.replace("%", "").strip_edges()
	if not cleaned.is_valid_float():
		_refresh_ui()
		return
		
	var percent = cleaned.to_float()
	
	# CHANGED: Dapatkan base percent untuk stat yang diedit
	var base = player_stats.get_base_distribution()
	var base_val = 50.0
	if base != null:
		base_val = base.str_percent if stat == "STR" else (base.resilience_percent if stat == "RES" else base.stamina_percent)
		
	if base_val <= 0.0:
		_refresh_ui()
		return
		
	# CHANGED: mult = percent / base_val (bukan / 50.0)
	var mult = percent / base_val
	
	if player_stats.is_free_mode():
		var s = mult if stat == "STR" else _str_slider.value
		var r = mult if stat == "RES" else _res_slider.value
		var t = mult if stat == "STA" else _sta_slider.value
		player_stats.set_multipliers_raw(s, r, t)
	else:
		if stat == player_stats.anchor:
			player_stats.set_anchor_value(mult)
		else:
			player_stats.set_secondary_value(stat, mult)
	_refresh_ui()

func _on_free_toggled(toggled_on: bool) -> void:
	if _is_updating_ui: return
	player_stats.set_free_mode(toggled_on)
	_refresh_ui()

func _on_reset_pressed() -> void:
	player_stats.reset_distribution()
	player_stats.set_anchor("STR")
	if not player_stats.is_auto_free_mode():
		player_stats.set_free_mode(false)
	_refresh_ui()

func _show_warning(msg: String) -> void:
	if _is_warning_cooldown:
		return # Abaikan jika masih dalam masa cooldown
		
	if is_instance_valid(warning_overlay_scene):
		_is_warning_cooldown = true
		var overlay = warning_overlay_scene.instantiate()
		get_tree().root.add_child(overlay)
		overlay.show_msg(msg)
		
		# Tunggu 3 detik sebelum bisa memicu warning lagi. Ubah angka 3.0 jika ingin durasi berbeda.
		await get_tree().create_timer(3.0).timeout
		_is_warning_cooldown = false
