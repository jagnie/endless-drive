extends Node2D

@onready var polygon: Polygon2D = $Polygon2D
var noise := FastNoiseLite.new()


func setup(seed: int, offset:float, width:float, spacing:float, depth:float, base_y: float, amplitude: float, frequency:float, seed_offset:int) -> void:
	noise.seed = seed + seed_offset
	noise.frequency = frequency
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var pts := PackedVector2Array()
	var count := int(ceil(width / spacing))
	
	for i in range(count +1):
		var x := minf(i*spacing, width)
		var world_x := offset + x
		var height := noise.get_noise_1d(world_x) * amplitude
		var y := base_y - height
		pts.append(Vector2(x,y))
	pts[0].x -= 1.0
	pts[pts.size()-1].x += 1.0
	pts.append(Vector2(width+1, depth))
	pts.append(Vector2(-1, depth))
	polygon.polygon = pts
