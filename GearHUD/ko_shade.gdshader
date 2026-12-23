shader_type canvas_item;
// Strive's SLASH! fades to teal, then pink, along the feet of its letters. Done with
// whole-pixel dots, so it stays sharp. The letters climb by 0.17, as in bake_art.py.

const float RISE = 0.17;
uniform float tinted = 1.0;
// Nothing shows past the red line: a point on it, and the way out from it.
uniform vec2 line_at = vec2(9999.0, 0.0);
uniform vec2 line_out = vec2(1.0, 0.0);
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV * size);
	float climb = size.x * RISE;
	float low = (px.y + px.x * RISE - climb) / (size.y - climb);
	vec2 cell = mod(px, 2.0);
	float dot_at = (cell.x + cell.y * 2.0 - 3.0 * cell.x * cell.y + cell.x * cell.y * 0.5 + 0.5) / 3.0;
	vec3 tint = mix(vec3(0.62, 0.93, 0.92), vec3(0.97, 0.74, 0.84), smoothstep(0.25, 0.65, UV.x));
	float on = step(dot_at, smoothstep(0.62, 1.05, low)) * step(2.7, tex.r + tex.g + tex.b) * tinted;
	tex.a *= step(dot(at - line_at, line_out), 0.0);
	COLOR = vec4(mix(tex.rgb, tint, on), tex.a) * COLOR;
}
