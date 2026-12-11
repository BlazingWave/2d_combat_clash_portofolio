extends Resource
class_name StatDistribution

# CHANGED: Stat Distribution V1. Nilai di sini = BASE (50 = multiplier 1.0).
# Constraint V1: (s/50) x (r/50) x (t/50) = 1.0. Total TIDAK lagi harus 100.
# Layer multiplier (anchor) ada di PlayerStats, bukan di sini (resource ini pure data).

@export_category("Distribution (%)")
# CHANGED: default 40/40/20 -> 50/50/50.
@export_range(0.0, 100.0, 0.1) var str_percent: float = 50.0
@export_range(0.0, 100.0, 0.1) var resilience_percent: float = 50.0
@export_range(0.0, 100.0, 0.1) var stamina_percent: float = 50.0


func get_total() -> float:
	return _clean(str_percent) + _clean(resilience_percent) + _clean(stamina_percent)


# CHANGED: is_total_valid() dihapus (tidak relevan di V1).

# CHANGED: product dari ketiga multiplier (s/50 x r/50 x t/50).
func get_product_multiplier() -> float:
	return (str_percent / 50.0) * (resilience_percent / 50.0) * (stamina_percent / 50.0)


# CHANGED: validasi constraint V1: product == 1.0.
func is_product_valid() -> bool:
	return is_equal_approx(get_product_multiplier(), 1.0)


func get_str_share() -> float:
	return _get_share(str_percent)


func get_resilience_share() -> float:
	return _get_share(resilience_percent)


func get_stamina_share() -> float:
	return _get_share(stamina_percent)


func _get_share(value: float) -> float:
	var total: float = get_total()

	if total <= 0.0:
		return 0.0

	return _clean(value) / total


func _clean(value: float) -> float:
	return maxf(value, 0.0)
