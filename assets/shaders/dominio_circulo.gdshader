shader_type canvas_item;
// O cenário do domínio só aparece dentro do círculo que abre em volta do dono.
// As contas são nas coordenadas do mapa, em pixels inteiros da arte.

uniform vec2 center;
uniform float radius = 100000.0;
uniform float flatness = 0.8;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 away = floor(spot) + 0.5 - floor(center);
	if (length(vec2(away.x, away.y / flatness)) > radius) {
		discard;
	}
}
