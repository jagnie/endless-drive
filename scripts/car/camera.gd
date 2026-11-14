extends Camera2D

@onready var player: RigidBody2D = $".."

@export var horizontal_smoothing := 3.0
@export var vertical_smoothing := 0.2
@export var look_ahead := 0.0

var target_position := Vector2.ZERO

func _ready() -> void:
	global_position = player.global_position


func _process(delta: float) -> void:
	target_position = player.global_position
	
	target_position.x += clampf(player.linear_velocity.x * 0.4, -look_ahead, look_ahead)
	global_position.x = lerpf(global_position.x, target_position.x, 1.0 - exp(-horizontal_smoothing * delta))
	global_position.y = lerpf(global_position.y, target_position.y, 1.0 - exp(-vertical_smoothing * delta))
