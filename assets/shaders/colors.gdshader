shader_type canvas_item;

//gradient texture for gradient map:
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D transition_palette : source_color, filter_nearest;
uniform sampler2D night_palette : source_color, filter_nearest;

instance uniform float modulation : hint_range(0.0, 1.5) = 1.0;

uniform float time_of_day : hint_range(0.0, 1.0) = 1.0;


void fragment() {
	// Called for every pixel the material is visible on.
	vec4 tex_color = texture(TEXTURE, UV);
	float grayscale = clamp(tex_color.r * modulation, 0.0, 1.0);
	vec4 day_color = texture(palette, vec2(grayscale, 0.0));
	vec4 mid_color = texture(transition_palette, vec2(grayscale, 0.0));
	vec4 night_color = texture(night_palette, vec2(grayscale, 0.0));
	
	vec4 final_color;
	
	//sunrise / sunset last 2 hrs instead of 6:
	if (time_of_day < 0.2083) {
		final_color = night_color;
	} else if (time_of_day < 0.25) {
		float t = smoothstep(0.2083, 0.25, time_of_day);
		final_color = mix(night_color, mid_color, t);
	} else if (time_of_day < 0.2917) {
		float t = smoothstep(0.25, 0.2917, time_of_day);
		final_color = mix(mid_color, day_color, t);
	} else if (time_of_day < 0.7083) {
		final_color = day_color;
	} else if (time_of_day < 0.75) {
		float t = smoothstep(0.7083, 0.75, time_of_day);
		final_color = mix(day_color, mid_color, t);
	} else if (time_of_day < 0.7917) {
		float t = smoothstep(0.75, 0.7917, time_of_day);
		final_color = mix(mid_color, night_color, t);
	} else {
		final_color = night_color;
	}
	
	COLOR = vec4(final_color.rgb, tex_color.a * final_color.a);
}
