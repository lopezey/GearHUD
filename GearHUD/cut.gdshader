shader_type canvas_item;
// Keeps one side of a diagonal line, so two copies of a word make two halves.

uniform float side = 1.0;    // 1 keeps the part below the line, -1 the part above
uniform float start = 112.0; // height of the line at the left edge
uniform float slope = 0.18;  // how steeply it climbs to the right
uniform float gap = 0.0;
// SLASH! instead shows the whole word up to the red line, as ko_shade does for the art:
// its feet fade to teal, then pink, and the cut leaves a pink band.
uniform float slash = 0.0;
uniform vec2 line_at = vec2(0.0);
uniform vec2 line_out = vec2(1.0, 0.0);
uniform vec2 size = vec2(400.0, 100.0);
uniform float band = 0.0;
uniform float cell = 2.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float below = at.y - (start - at.x * slope);
	if (slash > 0.5) {
		vec2 dots = mod(floor(at / cell), 2.0);
		float dot_at = (dots.x + dots.y * 2.0 - 3.0 * dots.x * dots.y + dots.x * dots.y * 0.5 + 0.5) / 3.0;
		vec3 tint = mix(vec3(0.62, 0.93, 0.92), vec3(0.97, 0.74, 0.84), smoothstep(0.25, 0.65, at.x / size.x));
		tint = mix(c.rgb, tint, step(dot_at, smoothstep(0.55, 0.95, at.y / size.y)));
		tint = mix(tint, vec3(0.95, 0.59, 0.65), step(0.0, below) * step(below, band));
		c.rgb = mix(c.rgb, tint, step(1.5, c.r + c.g + c.b));
		c.a *= step(dot(at - line_at, line_out), 0.0);
	} else {
		c.a *= step(gap * 0.5, below * side + 0.0001);
	}
	COLOR = c;
}
