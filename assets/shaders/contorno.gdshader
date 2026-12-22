shader_type canvas_item;
// Contorno brilhante de 1 px em volta do desenho: vermelho nos inimigos comuns
// e da cor do modificador nos elites.

uniform vec4 glow : source_color = vec4(1.0);

void fragment() {
	float near = 0.0;
	near = max(near, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	near = max(near, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	near = max(near, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	near = max(near, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	float beat = 0.7 + 0.3 * sin(TIME * 5.0);
	// Fora do contorno, COLOR segue intacta: clarão de acerto e lentidão são cores dela.
	if (COLOR.a < 0.5 && near > 0.9) {
		COLOR = vec4(glow.rgb, beat * glow.a);
	}
}
