extends RefCounted
class_name TargetFilter

# CHANGED: [REFACTOR] Helper pure untuk filter target (self, faction, ground).
# Tidak menyimpan state, tidak mengakses node selain yang di-pass sebagai parameter.
# Semua fungsi static.
#
# Catatan: _clash_resolved_targets checks BUKAN filter murni (itu state clash).
# Biarkan di AttackController. Helper ini hanya 3 filter murni.


# true jika target adalah self (hitbox milik target adalah ancestor dari target).
# Contoh: player menyerang hitbox sendiri -> true.
static func is_self(target: Node, hitbox: Area2D) -> bool:
	if target == null or hitbox == null:
		return false

	return target.is_ancestor_of(hitbox)


# true jika target se-faction dengan pemilik controller.
# own_faction = &"" berarti belum resolve; return false (tidak memblokir).
static func is_friendly(target: Node, own_faction: StringName) -> bool:
	if target == null:
		return false

	if own_faction == &"":
		return false

	return target.is_in_group(own_faction)


# true jika target adalah ground.
static func is_ground(target: Node, ground_group: StringName) -> bool:
	if target == null:
		return false

	return target.is_in_group(ground_group)
