extends Node2D

signal seed_changed

@export var chunk_scene: PackedScene
@export var player: Node2D
@export var sunlight_manager: Node
@export var ground_material: ShaderMaterial

@export_group("world params")
@export var chunk_width: float = 1400.0
@export var chunks_ahead: int = 3
@export var chunks_behind: int = 1

@export var world_seed := 12345

#seed input spot
@onready var seed_input : LineEdit = $"../CanvasLayer/MarginContainer/VBoxContainer/HBoxContainer/SeedInput"
#biome label
@onready var biome_label: Label = $"../CanvasLayer/MarginContainer/VBoxContainer/HBoxContainer/BiomeLabel"
@onready var moist_label: Label = $"../CanvasLayer/MarginContainer/VBoxContainer/HBoxContainer/MoistureLabel"
@onready var fuel_manager: Node2D = $FuelManager

var chunks: Dictionary = {}



func _ready() -> void:
	self.z_index = 5
	seed_input.text = str(world_seed)
	seed_input.text_submitted.connect(_on_seed_submitted)
	
	if sunlight_manager:
		sunlight_manager.time_changed.connect(update_ground_time)
		update_ground_time(sunlight_manager.get_time_of_day())
	update_chunks()
	init_player_pos()


func init_player_pos() -> void:
	if not chunks.has(0):
		create_chunk(0)
	var terrain_chunk = chunks[0]
	var y : float = terrain_chunk.get_surface_y(0)
	#player.linear_velocity = Vector2.ZERO
	#player.angular_velocity = 0.0
	player.global_position = Vector2(0, y - 300)

func update_ground_time(time: float) -> void:
	ground_material.set_shader_parameter("time_of_day", time)


func _on_seed_submitted(text: String) -> void:
	var input_text := text.strip_edges()
	world_seed = input_text.to_int()
	#remove old chunks
	for chunk in chunks.values():
		chunk.queue_free()
	chunks.clear()
	fuel_manager.reset_spawns()
	create_chunk(0)
	init_player_pos()
	# make new chunks
	update_chunks()
	#$"../TreeManager".regenerate_plants()
	#$"../GrassManager".regenerate_plants()
	#$"../ShrubManager".regenerate_plants()
	seed_changed.emit()
	seed_input.release_focus()


func update_biome_label() -> void:
	var player_x := player.global_position.x
	var chunk_idx := int(floor(player_x/chunk_width))
	if chunks.has(chunk_idx):
		var terrain_chunk = chunks[chunk_idx]
		var biome : String = terrain_chunk.get_biome(player_x)
		var moist : String = terrain_chunk.moisture_type(player_x)
		biome_label.text = biome
		moist_label.text = moist


func _process(_delta: float) -> void:
	if player == null or chunk_scene == null:
		return
	update_chunks()
	update_biome_label()


func update_chunks() -> void:
	if player == null or chunk_scene == null:
		return
	
	var current_chunk := int(floor(player.global_position.x / chunk_width))
	var first_chunk := current_chunk - chunks_behind
	var last_chunk := current_chunk + chunks_ahead
	
	#making the needed chunks
	for chunk_idx in range(first_chunk, last_chunk + 1):
		if not chunks.has(chunk_idx):
			create_chunk(chunk_idx)
	#removing unnecessary chunks that are too far
	for chunk_idx in chunks.keys():
		if chunk_idx < first_chunk or chunk_idx > last_chunk:
			fuel_manager.remove_chunk(chunk_idx)
			chunks[chunk_idx].queue_free()
			chunks.erase(chunk_idx)


func create_chunk(chunk_idx: int) -> void:
	var start_time := Time.get_ticks_usec()
	
	var chunk = chunk_scene.instantiate()
	var offset := float(chunk_idx)*chunk_width
	
	#setting properties vefore the node is added to scene
	chunk.terrain_width = chunk_width
	chunk.world_offset = offset
	chunk.world_seed = world_seed
	#add chunk to world
	chunk.position = Vector2(offset, 0.0)
	chunk.ground_material = ground_material
	add_child(chunk)
	chunks[chunk_idx] = chunk
	fuel_manager.spawn(chunk_idx, chunk, world_seed)
	var time := Time.get_ticks_usec() - start_time
	#print("chunk ", chunk_idx, ": ", time/1000.0, " ms")
