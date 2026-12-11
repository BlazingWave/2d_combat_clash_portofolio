extends StaticBody2D

signal hp_changed(current_hp: float, max_hp: float)

@export var max_hp: float = 100.0
@export var debug_print_damage: bool = true
@export var flash_on_hit: bool = true
@export var base_clash_force: float = 30.0
@export var debug_print_clash: bool = true

@export_group("Offense (Testing)")
@export var player_target: Node2D
@export var attack_range: float = 100.0
@export var attack_cooldown: float = 2.0

@onready var visual: CharacterVisual = $CharacterVisual
@onready var attack_controller: AttackController = $AttackController

var current_hp: float = 0.0
var _flash_tween: Tween
var _hits_taken: int = 0
var _first_hit_msec: int = 0
var _next_attack_msec: int = 0


func _ready() -> void:
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	if player_target == null:
		player_target = get_tree().get_first_node_in_group("player") as Node2D
	if attack_controller == null:
		print("WARNING: [TargetDummy] node AttackController tidak ditemukan. Dummy tidak bisa menyerang.")
	elif not attack_controller.is_ai_controlled:
		print("WARNING: [TargetDummy] AttackController.is_ai_controlled belum dicentang.")
	if debug_print_clash:
		print("[TargetDummy] Base Clash Force: %.2f" % base_clash_force)


func get_clash_force() -> float:
	if attack_controller != null:
		return attack_controller._get_player_clash_force()
	return maxf(base_clash_force, 0.0)


func take_damage(amount: float, attack_instance_id: int, pattern_index: int) -> void:
	var hp_before: float = current_hp
	current_hp = maxf(current_hp - amount, 0.0)
	if _hits_taken == 0:
		_first_hit_msec = Time.get_ticks_msec()
	_hits_taken += 1
	if debug_print_damage:
		print("DAMAGE     | %s | hit #%d | damage %.2f | HP %.2f -> %.2f / %.2f | instance %d | pattern %d" % [
			name, _hits_taken, amount, hp_before, current_hp, max_hp, attack_instance_id, pattern_index
		])
	hp_changed.emit(current_hp, max_hp)
	if flash_on_hit:
		_flash()
	if current_hp <= 0.0:
		_reset_after_defeat()


func _flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	modulate = Color(1.0, 0.45, 0.45)
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0), 0.15)


func _reset_after_defeat() -> void:
	var time_to_kill: float = (Time.get_ticks_msec() - _first_hit_msec) / 1000.0
	if debug_print_damage:
		print("DEFEATED   | %s | time-to-kill %.2fs | hits %d | HP direset ke %.2f" % [
			name, time_to_kill, _hits_taken, max_hp
		])
	current_hp = max_hp
	_hits_taken = 0
	_first_hit_msec = 0
	hp_changed.emit(current_hp, max_hp)


func _physics_process(_delta: float) -> void:
	if player_target == null or not is_instance_valid(player_target): return
	if attack_controller == null: return
	var dx: float = player_target.global_position.x - global_position.x
	if not attack_controller.is_attacking and absf(dx) > 0.001 and visual != null:
		visual.set_facing(int(signf(dx)))
	if attack_controller.is_attacking: return
	if global_position.distance_to(player_target.global_position) > attack_range: return
	if Time.get_ticks_msec() < _next_attack_msec: return
	_next_attack_msec = Time.get_ticks_msec() + int(maxf(attack_cooldown, 0.0) * 1000.0)
	attack_controller.request_attack()
