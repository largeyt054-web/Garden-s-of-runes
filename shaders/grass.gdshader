shader_type canvas_item;
render_mode unshaded;

uniform vec2 feet = vec2(-1000.0);
uniform vec2 direction = vec2(0.0, 1.0);
uniform float stride = 0.0;
uniform vec3 wakes[8];
uniform bool foreground = false;
varying float root_y;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xy;
	root_y = root.y;
	float tip = 1.0 - UV.y;
	float breeze = sin(TIME * 2.0 + root.x * 0.082 + root.y * 0.10);
	float gust = sin(TIME * 1.2 + root.x * 0.036 - root.y * 0.033);
	vec2 offset = root - feet;
	float press = (1.0 - smoothstep(2.0, 13.0, length(offset))) * stride;
	vec2 bend = (offset / max(2.0, length(offset)) + direction * 0.4) * press * 6.5;
	for (int i = 0; i < 8; i++) {
		vec2 trail = root - wakes[i].xy;
		float dist = length(trail);
		bend += trail / max(2.0, dist) * (1.0 - smoothstep(1.0, 9.0, dist)) * wakes[i].z * 1.8;
	}
	bend.x += breeze * 1.35 + gust * 0.75;
	bend.y += abs(breeze) * 0.45;
	VERTEX += round(clamp(bend, vec2(-8.0), vec2(8.0)) * tip * tip);
}

void fragment() {
	if (foreground != (root_y > feet.y)) {
		discard;
	}
}
