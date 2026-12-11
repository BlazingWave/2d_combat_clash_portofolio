extends RefCounted
class_name ComboSelector

# CHANGED: [REFACTOR] Helper pure untuk pemilihan urutan combo M1.
# Tidak menyimpan state, tidak mengakses node, tidak mengubah mekanisme V4.
# Semua fungsi static.


# Pilih 4 pattern (3 basic + 1 finisher) dari combo_patterns.
# Mengembalikan Array[AttackPattern] berisi tepat 4 pattern, atau Array kosong jika gagal.
# Aturan:
#   - Pattern 1, 2, 3 = basic attacks. Pattern 4 = finisher.
#   - Jika random_count < 2 (kurang dari 2 slot random): pakai urutan Guaranteed.
#   - Jika random_count >= 2: pakai urutan Random (guaranteed diamankan dulu).
#   - Basic attacks tidak boleh duplikat (index 0, 1, 2).
static func select(combo_patterns: Array[AttackPattern], random_slots: Array[bool]) -> Array[AttackPattern]:
	var result: Array[AttackPattern] = []

	if combo_patterns.size() < 4 or random_slots.size() < 4:
		return result

	var random_count: int = 0

	for i in range(3):
		if random_slots[i]:
			random_count += 1

	if random_count < 2:
		result = _prepare_guaranteed(combo_patterns)
	else:
		result = _prepare_random(combo_patterns, random_slots)

	if result.size() != 4:
		return []

	if not _has_no_duplicate_basic(result):
		return []

	return result


# Urutan Guaranteed: pattern 1, 2, 3, 4 sesuai urutan di combo_patterns.
static func _prepare_guaranteed(combo_patterns: Array[AttackPattern]) -> Array[AttackPattern]:
	var result: Array[AttackPattern] = []

	for i in range(4):
		var pattern: AttackPattern = combo_patterns[i]

		if pattern == null:
			return []

		result.append(pattern)

	return result


# Urutan Random: guaranteed diamankan dulu, lalu slot random diisi dari sisa yang belum dipakai.
# Finisher (pattern 4) selalu ditambahkan di akhir.
static func _prepare_random(combo_patterns: Array[AttackPattern], random_slots: Array[bool]) -> Array[AttackPattern]:
	var result: Array[AttackPattern] = []
	var used_patterns: Array[AttackPattern] = []

	# Guaranteed dulu: pastikan tidak duplikat.
	for i in range(3):
		if not random_slots[i]:
			var guaranteed_pattern: AttackPattern = combo_patterns[i]

			if guaranteed_pattern == null:
				return []

			if used_patterns.has(guaranteed_pattern):
				return []

			used_patterns.append(guaranteed_pattern)

	# Isi tiga basic attack sesuai urutan.
	for i in range(3):
		if not random_slots[i]:
			result.append(combo_patterns[i])
			continue

		var available_patterns: Array[AttackPattern] = []

		for j in range(3):
			var candidate: AttackPattern = combo_patterns[j]

			if candidate == null:
				continue

			if not used_patterns.has(candidate):
				available_patterns.append(candidate)

		if available_patterns.is_empty():
			return []

		var selected_pattern: AttackPattern = available_patterns.pick_random()

		result.append(selected_pattern)
		used_patterns.append(selected_pattern)

	# Finisher: pattern 4 selalu.
	var finisher: AttackPattern = combo_patterns[3]

	if finisher == null:
		return []

	result.append(finisher)

	return result


# Cek tidak ada duplikat di 3 basic attack (index 0, 1, 2).
# Finisher (index 3) tidak dicek karena selalu pattern 4 yang unik.
static func _has_no_duplicate_basic(patterns: Array[AttackPattern]) -> bool:
	if patterns.size() != 4:
		return false

	for i in range(3):
		for j in range(i + 1, 3):
			if patterns[i] == patterns[j]:
				return false

	return true
