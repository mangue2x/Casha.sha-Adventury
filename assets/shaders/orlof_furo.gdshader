shader_type canvas_item;
// O tiro atravessa a bebida: um furo que abre e fecha, e a onda que corre pelo corpo.
uniform vec4 holes[4];  // centro no desenho, idade 0..1, lado para onde o tiro foi
uniform float flip = 1.0;
varying vec2 at;
varying vec4 tint;

void vertex() {
	at = VERTEX;
	tint = COLOR;
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	vec2 push = vec2(0.0);
	float gap = 99.0;
	for (int i = 0; i < 4; i++) {
		float k = holes[i].z;
		if (k < 0.0) { continue; }
		vec2 d = p - holes[i].xy;
		float r = length(d);
		float front = k * 95.0;
		push += d / max(r, 1.0) * sin((r - front) * 0.3) * exp(-abs(r - front) * 0.07) * 7.0 * (1.0 - k);
		// abre depressa, estica para o lado do tiro e fecha com a borda tremendo
		float open = smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.4, 0.8, k));
		vec2 o = vec2(d.x / (1.05 + 0.3 * open), d.y);
		float turn = atan(o.y, o.x);
		float edge = 9.5 * open * (1.0 + 0.16 * sin(turn * 3.0 + k * 21.0) + 0.09 * sin(turn * 7.0 - k * 30.0));
		if (open > 0.05) { gap = min(gap, length(o) - edge); }
	}
	push.x *= flip;
	vec4 c = texture(TEXTURE, UV - floor(push + 0.5) * TEXTURE_PIXEL_SIZE);
	if (gap < 0.0) {
		c = vec4(0.0);
	} else if (gap < 1.6) {
		c.rgb = vec3(0.17, 0.27, 0.52);
	} else if (gap < 3.8) {
		c.rgb = vec3(1.0);
	}
	COLOR = c * tint;
}
