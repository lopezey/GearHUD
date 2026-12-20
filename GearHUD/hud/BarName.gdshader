shader_type canvas_item;
// Embossed Strive health-bar name: stamps into the filled health bar in a
// darkened tone and flips to crisp bright ink wherever the bar has drained.

varying float local_x;
uniform float split_x = -100.0;
uniform float flip = 0.0;
uniform vec4 filled_color : hint_color = vec4(0.42, 0.30, 0.06, 0.85);
uniform vec4 empty_color : hint_color = vec4(0.94, 0.95, 0.96, 0.98);

void vertex() {
	local_x = VERTEX.x;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float over_fill = mix(step(split_x, local_x), step(local_x, split_x), flip);
	vec4 col = mix(empty_color, filled_color, over_fill);
	COLOR = vec4(col.rgb, tex.a * col.a);
}
