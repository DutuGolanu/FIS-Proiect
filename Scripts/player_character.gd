extends CharacterBody2D


const SPEED = 600.0
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
var last_facing_direction : Vector2


func _physics_process(delta: float) -> void:
	var direction_x := Input.get_axis("move_left", "move_right")
	var direction_y := Input.get_axis("move_up", "move_down")

	if Global.is_equipped("lanterna"):
		var mouse_dx := get_global_mouse_position().x - global_position.x
		if mouse_dx < -20.0:
			animated_sprite_2d.flip_h = true
		elif mouse_dx > 20.0:
			animated_sprite_2d.flip_h = false
	else:
		if direction_x < 0:
			animated_sprite_2d.flip_h = true

			last_facing_direction = Vector2(direction_x,0)
		elif direction_x > 0:
			animated_sprite_2d.flip_h = false
			last_facing_direction = Vector2(direction_x,0)

	if direction_x or direction_y:
		animated_sprite_2d.play("run")
	else:
		animated_sprite_2d.play("default")

	if direction_x:
		velocity.x = direction_x * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
	if direction_y:
		velocity.y = direction_y * SPEED
	else:
		velocity.y = move_toward(velocity.y, 0, SPEED)
	if direction_x and direction_y:
		velocity.x = direction_x * (SPEED / sqrt(2))
		velocity.y = direction_y * (SPEED / sqrt(2))

	move_and_slide()
