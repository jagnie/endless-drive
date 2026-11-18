extends ProgressBar

var player: Node2D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _process(delta: float) -> void:
	if player == null:
		return
	
	max_value = player.max_fuel
	value = player.fuel
	
