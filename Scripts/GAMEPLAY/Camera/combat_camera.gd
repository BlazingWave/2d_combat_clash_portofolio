extends Camera2D

@export var move_speed: float = 500.0

func _process(delta: float) -> void:
	var direction := Vector2.ZERO

	if Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1

	if Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1

	if Input.is_key_pressed(KEY_UP):
		direction.y -= 1

	if Input.is_key_pressed(KEY_DOWN):
		direction.y += 1

	if direction != Vector2.ZERO:
		direction = direction.normalized()
		position += direction * move_speed * delta
