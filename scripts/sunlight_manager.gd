extends Node

signal time_changed(time_of_day: float)

@export_group("time")
@export var day_in_seconds := 300
@export_range(0.0, 1.0) var start_time := 0.5

var time_of_day := 0.5
var daylight := 1.0


func _ready() -> void:
	time_of_day = start_time


func _process(delta: float) -> void:
	time_of_day += delta/day_in_seconds
	time_of_day = fposmod(time_of_day, 1.0)
	
	# 0.0 - midnight, 0.5 - noon
	var sun_height := sin((time_of_day - 0.25) * TAU)
	daylight = clampf((sun_height + 0.15)/0.5, 0.0, 1.0)
	time_changed.emit(time_of_day)



func get_time_of_day() -> float:
	return time_of_day
	

func get_time() -> String:
	var total_mins := int(time_of_day * 24 * 60)
	var hours := int(total_mins/60)
	var mins := total_mins % 60
	return("%02d:%02d" % [hours, mins])
