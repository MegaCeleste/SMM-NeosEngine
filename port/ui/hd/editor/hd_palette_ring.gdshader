shader_type canvas_item;

uniform vec4 ring_color : source_color = vec4(0.84, 0.94, 0.99, 1.0);
uniform vec4 dash_color : source_color = vec4(0.62, 0.85, 0.95, 1.0);
uniform vec4 center_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// ring_*.svg encodes outer ring (#d000c0 -> R=0.816, B=0.753),
	// dashed spokes (#8400c0 -> R=0.518, B=0.753), and inner circle (#0000ff -> R=0.0, B=1.0).
	float ring_mix = smoothstep(0.54, 0.79, tex.r);
	vec3 outer = mix(dash_color.rgb, ring_color.rgb, ring_mix);
	float center_mix = smoothstep(0.77, 0.98, tex.b);
	vec3 rgb = mix(outer, center_color.rgb, center_mix);
	float alpha = tex.a * mix(mix(dash_color.a, ring_color.a, ring_mix), center_color.a, center_mix);
	COLOR = vec4(rgb, alpha) * v_modulate;
}
