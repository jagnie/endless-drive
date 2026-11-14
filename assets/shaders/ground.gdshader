shader_type canvas_item;

uniform float time_of_day : hint_range(0.0, 1.0) = 0.5;

uniform vec4 day_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 mid_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 night_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	float time = time_of_day;
	vec4 ground_color;
	
	if (time < 0.2083) {
		ground_color = night_color;
	} else if (time < 0.25) {
		float t = smoothstep(0.2083, 0.25, time);
		ground_color = mix(night_color, mid_color, t);
	} else if (time < 0.2917) {
		float t = smoothstep(0.25, 0.2917, time);
		ground_color = mix(mid_color, day_color, t);
	} else if (time < 0.7083) {
		ground_color = day_color;
	} else if (time < 0.75) {
		float t = smoothstep(0.7083, 0.75, time);
		ground_color = mix(day_color, mid_color, t);
	} else if (time < 0.7917) {
		float t = smoothstep(0.75, 0.7917, time);
		ground_color = mix(mid_color, night_color, t);
	} else {
		ground_color = night_color;
	}
	COLOR = vec4(ground_color.rgb, ground_color.a * COLOR.a);
}
