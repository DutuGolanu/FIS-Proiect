extends CharacterBody2D

@export var reaction_time: float = 2.0
@export var stay_duration: float = 5.0
@export var epsilon: float = -0.5 #pana la 60 de grade marja de eroare + sau -

@export var player: CharacterBody2D
var warning_sound: AudioStreamPlayer2D
var active: bool = false
var checking: bool = false
var back_timer: float = 0.0
var orientation : Vector2

signal caught
signal escaped

func _ready() -> void:
	player = get_node("../PlayerCharacter")
	warning_sound = $warning_sound

func start_encounter(enemy_orientation : Vector2) -> void:
	orientation = enemy_orientation
	active = true
	checking = false
	back_timer = 0.0
	visible = true

	#Sunet de avertizare cand apare
	warning_sound.play()

	await get_tree().create_timer(reaction_time).timeout
	checking = true

func _process(delta: float) -> void:
	if not active or not checking:
		return
	if player == null:
		print("player e null")

	if is_player_facing_me():
		active = false
		checking = false
		print("Te-ai uitat la el! Jumpscare.")
		caught.emit()
	else:
		back_timer += delta
		if back_timer >= stay_duration:
			active = false
			checking = false
			print("A plecat.")
			escaped.emit()
			queue_free()

func get_player_look_dir() -> Vector2:
	return Vector2.RIGHT.rotated(player.global_rotation).normalized()

func is_player_facing_me() -> bool:
	return orientation * -1 == player.last_facing_direction
