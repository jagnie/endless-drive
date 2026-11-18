extends Label

var player: Node2D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _process(delta: float) -> void:
	if player == null:
		return
	text = str("fuel: ", int(player.fuel), "/", int(player.max_fuel))
