shader_type canvas_item;
// Keeps one side of a diagonal line, so two copies of a word make two halves.

uniform float side = 1.0;    // 1 keeps the part below the line, -1 the part above
uniform float start = 112.0; // height of the line at the left edge
uniform float slope = 0.18;  // how steeply it climbs to the right
uniform float gap = 0.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float below = at.y - (start - at.x * slope);
	c.a *= step(gap * 0.5, below * side + 0.0001);
	COLOR = c;
}
