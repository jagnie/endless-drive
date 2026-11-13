shader_type canvas_item;

//gradient texture for gradient map:
uniform sampler2D palette : source_color, filter_nearest;

instance uniform float modulation : hint_range(0.0, 1.5) = 1.0;

void fragment() {
	// Called for every pixel the material is visible on.
	vec4 tex_color = texture(TEXTURE, UV);
	float grayscale = tex_color.r;
	grayscale *= modulation;
	vec4 mapped_color = texture(palette, vec2(grayscale, 0.0));
	COLOR = vec4(mapped_color.rgb, tex_color.a * mapped_color.a);
}
