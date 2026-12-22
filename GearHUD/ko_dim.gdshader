shader_type canvas_item;
// Darkens and softly blurs whatever is already on screen under this shape.

uniform float amount = 1.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 1.5 * amount;
	vec3 c = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			c += textureLod(SCREEN_TEXTURE, SCREEN_UV + vec2(float(x), float(y)) * px, 0.0).rgb;
		}
	}
	COLOR = vec4(mix(c / 9.0, vec3(0.08, 0.08, 0.10), 0.5 * amount), 1.0);
}
