extends Resource
class_name PlantFamily

@export_group("plants")
@export var plant_Scenes: Array[PackedScene]

@export_group("allowed biomes")
@export var allowed_terrain: Array[StringName] = [
	&"plains", &"hills", &"mountains"
]
@export var allowed_moisture: Array[StringName] = [
	&"dry", &"temperate", &"wet"
]

@export_group("terrain density")
@export var terrain_density: Dictionary = {
	"plains" : 1.0,
	"hills": 1.0,
	"mountains": 1.0
}

@export_group("moisture density")
@export var moisture_density: Dictionary = {
	"dry" : 1.0,
	"temperate": 1.0,
	"wet": 1.0
}

@export_group("spawning")
@export var spacing := 200.0
@export var random_offset := 50.0
@export var seed_offset := 100
@export_range(0.0, 1.0) var flip_chance := 0.4

func get_density(terrain: String, moisture: String) -> float:
	if StringName(terrain) not in allowed_terrain:
		return 0.0
	if StringName(moisture) not in allowed_moisture:
		return 0.0
	var terrain_multiplier := float(terrain_density.get(terrain, 1.0))
	var moisture_multiplier := float(moisture_density.get(moisture, 1.0))
	return maxf(0.0, terrain_multiplier * moisture_multiplier)
