shader_type canvas_item;
// Contorno brilhante de 1 px em volta do desenho, para os inimigos de elite.

uniform vec4 glow : source_color = vec4(1.0);

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float near = 0.0;
	near = max(near, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	near = max(near, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	near = max(near, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	near = max(near, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	float beat = 0.7 + 0.3 * sin(TIME * 5.0);
	COLOR = own.a < 0.5 && near > 0.9 ? vec4(glow.rgb, beat) : own;
}
