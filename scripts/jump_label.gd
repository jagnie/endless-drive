extends Label

var player: Node2D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _process(delta: float) -> void:
	if player == null:
		return
	text = str("jump: ", (1 + ((player.jump_force - 500.0)/1000.0)), "x")
