shader_type canvas_item;

uniform vec4 sector_color : source_color = vec4(0.16, 0.72, 0.90, 1.0);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	COLOR = vec4(sector_color.rgb, tex.a * sector_color.a) * v_modulate;
}
