shader_type canvas_item;
// A vista de quem bebeu demais: a imagem ondula e se divide em duas. Com
// strength em 0, nada muda. Os passos são inteiros, para a arte em pixels.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.0;
uniform float turn = 0.0;
uniform vec2 extent = vec2(640.0, 360.0);

void fragment() {
	vec2 pixel = 1.0 / extent;
	float row = floor(UV.y * extent.y / 2.0);
	float wave = floor(sin(row * 0.07 + turn * 2.6) * 5.0 * strength + 0.5);
	vec2 at = SCREEN_UV + vec2(wave, 0.0) * pixel;
	vec2 apart = floor(vec2(cos(turn * 1.7) * 9.0, sin(turn * 2.3) * 4.0) * strength + 0.5) * pixel;
	vec3 one = texture(screen, clamp(at + apart, vec2(0.0), vec2(1.0))).rgb;
	vec3 two = texture(screen, clamp(at - apart, vec2(0.0), vec2(1.0))).rgb;
	vec3 seen = mix(one, two, 0.5);
	COLOR = vec4(mix(seen, seen * vec3(1.06, 1.02, 0.78), strength), 1.0);
}
