shader_type canvas_item;

// The stock banner is one texture. Keep the ring at its new portrait center,
// extending the repeating checker strip through the rest of the original panel.
uniform vec2 center;
uniform vec2 panel;
void fragment() {
	vec2 px = (UV * panel - center) / 0.84 + vec2(128.0,180.0);
	if (px.y >= 352.0) {
		px.y = 320.0 + mod(px.y - 320.0,32.0);
	}
	if (px.x < 0.0 || px.x >= 256.0) {
		px.x = 240.0 + mod(px.x,16.0);
	}
	COLOR = texture(TEXTURE,clamp(px/vec2(256.0,360.0),vec2(0.0),vec2(1.0)));
}
