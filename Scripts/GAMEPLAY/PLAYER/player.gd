extends CharacterBody2D
enum PlayerState {
	GROUNDED,
	AIRBORNE
}

var player_state: PlayerState = PlayerState.GROUNDED


@export var move_speed: float = 300.0
@export var gravity: float = 1200.0
@export var jump_force: float = 500.0

func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO

	# Gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	# Movement
	if Input.is_action_pressed("move_left"):
		direction.x -= 1

	if Input.is_action_pressed("move_right"):
		direction.x += 1

	if direction != Vector2.ZERO:
		direction = direction.normalized()

	velocity.x = direction.x * move_speed

	# Jump
	if is_on_floor() and Input.is_action_pressed("jump"):
		velocity.y = -jump_force

	move_and_slide()
	
	if is_on_floor():
		player_state = PlayerState.GROUNDED
	else:
		player_state = PlayerState.AIRBORNE
		
	
