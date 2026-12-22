shader_type canvas_item;
// The dark smear behind a health-bar name, only where the bar has drained.

varying vec2 at;
uniform vec2 size = vec2(60.0, 10.0);
uniform float split_x = -100.0;
uniform float flip = 0.0;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 px = floor(at);
	float drained = mix(1.0 - step(split_x, at.x), step(split_x, at.x), flip);
	// Ragged ends, a different length on every row.
	float rag = 3.0 + 4.0 * fract(sin(px.y * 12.99) * 43.75);
	float ends = step(rag, px.x) * step(rag, size.x - px.x);
	COLOR = vec4(0.03, 0.03, 0.04, 0.78 * drained * ends);
}
