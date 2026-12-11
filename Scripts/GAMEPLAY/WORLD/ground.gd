extends StaticBody2D

@export var tile_spacing: float = 60.0
@export var tile_scene_path: NodePath = NodePath("DarkGreyTileCompressed")
@export var collision_path: NodePath = NodePath("CollisionShape2D")

func _ready() -> void:
	update_tiles()

func update_tiles() -> void:
	var tile = get_node(tile_scene_path)
	var collision = get_node(collision_path)

	if collision.shape == null:
		return

	var rectangle = collision.shape as RectangleShape2D
	if rectangle == null:
		return

	var half_width = rectangle.size.x / 2.0
	var required_count = int(ceil(half_width / tile_spacing))

	# Hapus tile hasil duplikasi sebelumnya
	for child in get_children():
		if child.get_meta("generated_tile", false):
			child.queue_free()

	# Tile utama tetap berada di X = 0
	tile.position.x = 0

	# Buat ke kiri dan kanan
	for i in range(1, required_count + 1):
		var left_tile = tile.duplicate()
		left_tile.position.x = -i * tile_spacing
		left_tile.set_meta("generated_tile", true)
		add_child(left_tile)

		var right_tile = tile.duplicate()
		right_tile.position.x = i * tile_spacing
		right_tile.set_meta("generated_tile", true)
		add_child(right_tile)
