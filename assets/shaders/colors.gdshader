shader_type canvas_item;

//gradient texture for gradient map:
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D night_palette : source_color, filter_nearest;

instance uniform float modulation : hint_range(0.0, 1.5) = 1.0;

uniform float daylight : hint_range(0.0, 1.0) = 1.0;

instance uniform float modulation : hint_range(0.0, 1.5) = 1.0;

void fragment() {
	// Called for every pixel the material is visible on.
	vec4 tex_color = texture(TEXTURE, UV);
<<<<<<< Updated upstream
	float grayscale = tex_color.r;
	grayscale *= modulation;
	vec4 mapped_color = texture(palette, vec2(grayscale, 0.0));
	COLOR = vec4(mapped_color.rgb, tex_color.a * mapped_color.a);
=======
	float grayscale = clamp(tex_color.r * modulation, 0.0, 1.0);
	vec4 day_color = texture(palette, vec2(grayscale, 0.0));
	vec4 night_color = texture(night_palette, vec2(grayscale, 0.0));
	
	vec4 final_color = mix(night_color, day_color, daylight);
	
	COLOR = vec4(final_color.rgb, tex_color.a * final_color.a);
>>>>>>> Stashed changes
}
