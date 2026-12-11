extends RefCounted
class_name ClashResolver

# CHANGED: [REFACTOR] Helper pure math untuk resolusi Clash.
# Tidak menyimpan state, tidak mengakses node, tidak mengubah mekanisme V4.
# Semua fungsi static. Aman dipanggil dari controller mana pun.


# Resolusi Clash: menang/kalah/seri + ratio untuk Near-Clash Slowdown.
#   lost  = own_clash < opponent_clash
#   draw  = is_equal_approx(own, opponent)
#   ratio = clamp(opponent / own, 0, 1) — identik dengan rumus lama
static func resolve(own_clash: float, opponent_clash: float) -> Dictionary:
	var lost: bool = own_clash < opponent_clash
	var draw: bool = is_equal_approx(own_clash, opponent_clash)
	var ratio: float = 1.0

	if own_clash > 0.0:
		ratio = clampf(opponent_clash / own_clash, 0.0, 1.0)

	return {"lost": lost, "draw": draw, "ratio": ratio}


# Angle akhir revert berbasis PROGRESS swing (bukan absolute angle).
#   progress     = |angle_stop - start_angle|
#   new_progress = progress * (1 - revert_ratio)
#   angle_final  = start_angle + direction * new_progress
# Identik dengan implementasi lama di AttackController._get_clash_revert_angle().
static func get_revert_angle(angle_stop: float, start_angle: float,
		direction: float, revert_ratio: float) -> float:
	if is_nan(angle_stop) or is_inf(angle_stop):
		return 0.0

	if is_zero_approx(direction):
		return angle_stop

	var progress: float = absf(angle_stop - start_angle)
	var keep_ratio: float = clampf(1.0 - revert_ratio, 0.0, 1.0)
	var new_progress: float = progress * keep_ratio

	return start_angle + direction * new_progress


# Rasio = clash_kalah / clash_menang. Pemenang INF (ground) = 0. Dua-duanya 0 = 1.0.
# Identik dengan implementasi lama di AttackController._get_clash_ratio().
static func get_ratio(player_clash: float, target_clash: float,
		player_lost: bool) -> float:
	var loser: float = target_clash
	var winner: float = player_clash

	if player_lost:
		loser = player_clash
		winner = target_clash

	if is_inf(winner):
		return 0.0

	if winner <= 0.0:
		return 1.0

	return clampf(loser / winner, 0.0, 1.0)
