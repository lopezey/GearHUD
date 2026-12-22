shader_type canvas_item;
// The combo numbers grow with every hit, so their edges are cut to whole pixels here.

void fragment() {
	vec4 c = texture(TEXTURE, UV, -0.8);
	vec3 shade = floor(c.rgb * 8.0 + 0.5) / 8.0;
	COLOR = vec4(shade, step(0.5, c.a));
}
