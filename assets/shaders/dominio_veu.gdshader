shader_type canvas_item;
// Entrada e saída dos domínios: a sala antiga escurece na cor do domínio, e a
// borda do círculo acende por onde ele passa.

uniform vec2 center;
uniform float radius = 0.0;
uniform float flatness = 0.8;
uniform float strength = 0.0;
uniform vec4 dark : source_color;
uniform vec4 rim : source_color;
uniform vec4 glow : source_color;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 away = floor(spot) + 0.5 - floor(center);
	float far = length(vec2(away.x, away.y / flatness)) - radius;
	if (radius > 0.0 && far <= 0.0) {
		discard;
	}
	COLOR = vec4(dark.rgb, strength);
	if (radius > 0.0 && far <= 5.0) {
		COLOR = far <= 2.0 ? glow : rim;
	}
}
