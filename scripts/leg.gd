extends Marker2D

@export var min_dist := 100 #minimal distance of legs from body so that the legs dont glitch NaN-style
@export var flipped := true

@onready var joint1 : Marker2D = $Joint1
@onready var joint2 : Marker2D = $Joint1/Joint2
@onready var hand : Marker2D = $Joint1/Joint2/Hand

var len_upper : float = 0
var len_middle : float = 0
var len_lower : float = 0

#for animation:
var goal_pos := Vector2()
var int_pos := Vector2() #intermediate position
var start_pos := Vector2()
var step_height := 40.0
var step_duration := 0.5
var step_time := 0.0

func _ready() -> void:
	len_upper = joint1.position.x
	len_middle = joint2.position.x
	len_lower = hand.position.x
	
	if flipped:
		$Sprite.flip_h = true
		$Joint1/Sprite.flip_h = true
		$Joint1/Joint2/Sprite.flip_h = true


func _process(delta: float) -> void:
	step_time += delta
	var target_pos := Vector2()
	#how far we are through a step
	var t := step_time / step_duration
	#if we're less than halfway through a step:
	if t < 0.5:
		target_pos = start_pos.lerp(int_pos, t/0.5)
	#if we;re more than halfway through  a step:
	elif t < 1.0:
		target_pos = int_pos.lerp(goal_pos, (t-0.5)/0.5)
	else:
		target_pos = goal_pos
	update_IK(target_pos)
	#update_IK(get_global_mouse_position())


# c^2 = a^2 + b^2 -2*a*b*cos(a,b)
func law_of_cos(a: float, b: float, c:float) -> float:
	if 2*a*b == 0:
		return 0.0
	return acos((a*a + b*b - c*c)/(2*a*b))


#side side side calculation (gives us the angles of a triangle from the side length):
func SSS_calc(side_a: float, side_b: float, side_c: float) -> Dictionary:
	if side_c >= side_a + side_b:
		return {"A": 0, "B": 0, "C": 0}
	var angle_a : float = law_of_cos(side_b, side_c, side_a)
	var angle_b : float = law_of_cos(side_c, side_a, side_b) + PI
	var angle_c : float = PI - angle_a - angle_b
	
	if flipped:
		angle_a *= -1
		angle_b *= -1
		angle_c *= -1
	
	return {"A": angle_a, "B": angle_b, "C": angle_c}


func update_IK(target_pos : Vector2):
	var offset : Vector2 = target_pos - global_position
	var dist_to_target : float = offset.length()
	if dist_to_target < min_dist:
		offset = (offset/dist_to_target) * min_dist
		dist_to_target = min_dist
	#base rotation:
	var base_r : float = offset.angle()
	var len_total : float = len_upper + len_middle + len_lower
	#"dummy" side because the leg has two joints
	var len_dummy_side : float = (len_upper + len_middle) * clamp(dist_to_target / len_total, 0.0, 1.0)
	
	var base_angles := SSS_calc(len_dummy_side, len_lower, dist_to_target)
	var next_angles := SSS_calc(len_upper, len_middle, len_dummy_side)
	
	global_rotation = base_angles.B + next_angles.B  + base_r
	joint1.rotation = next_angles.C
	joint2.rotation = base_angles.C + next_angles.A


func step(g_pos : Vector2, duration: float = 0.5):
	if goal_pos == g_pos:
		return
	goal_pos = g_pos
	
	step_duration = max(duration, 0.05)
	
	var hand_pos : Vector2 = hand.global_position
	var highest : float = goal_pos.y
	if hand_pos.y < highest:
		highest = hand_pos.y
	#horizontal middle:
	var mid : float = (goal_pos.x + hand_pos.x) / 2.0
	start_pos = hand_pos
	#intermittent position is on the y:
	int_pos = Vector2(mid, highest - step_height)
	#reset step time:
	step_time = 0.0
