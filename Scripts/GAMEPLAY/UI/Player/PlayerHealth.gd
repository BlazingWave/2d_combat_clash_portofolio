extends Node
class_name PlayerHealth

signal hp_changed(current_hp: float, max_hp: float)

@export var max_hp: float = 1000.0
@export var debug_print_damage: bool = true

var current_hp: float = 0.0

func _ready() -> void:
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	print("[PlayerHealth] Siap. HP: %.2f / %.2f" % [current_hp, max_hp])

# Fungsi ini yang akan dipanggil saat Player terkena serangan
func take_damage(amount: float, attack_instance_id: int, pattern_index: int) -> void:
	var hp_before: float = current_hp
	current_hp = maxf(current_hp - amount, 0.0)
	
	if debug_print_damage:
		print("[PlayerHealth] DAMAGE | damage %.2f | HP %.2f -> %.2f / %.2f | instance %d | pattern %d" % [
			amount,
			hp_before,
			current_hp,
			max_hp,
			attack_instance_id,
			pattern_index
		])
		
	hp_changed.emit(current_hp, max_hp)
	
	if current_hp <= 0.0:
		_die()

func _die() -> void:
	print("[PlayerHealth] PLAYER MATI!")
	# Sementara: reset HP untuk testing
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
