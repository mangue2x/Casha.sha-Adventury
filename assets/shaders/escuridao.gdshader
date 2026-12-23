shader_type canvas_item;
// Sala escura: tudo escurece, menos em volta de cada luz. Cada luz é
// (x, y, raio) em pixels do retângulo. O escuro nunca é total, para os avisos
// de perigo continuarem visíveis.

const int LIGHTS = 8;
uniform vec3 lights[LIGHTS];
uniform vec2 extent = vec2(640.0, 360.0);
uniform float strength = 0.8;

void fragment() {
	vec2 at = floor(UV * extent);
	float lit = 0.0;
	for (int i = 0; i < LIGHTS; i++) {
		if (lights[i].z > 0.0) {
			lit = max(lit, 1.0 - smoothstep(lights[i].z * 0.6, lights[i].z, distance(at, lights[i].xy)));
		}
	}
	// Em quatro degraus, para combinar com a arte em pixels.
	lit = floor(lit * 4.0 + 0.5) / 4.0;
	COLOR = vec4(0.04, 0.02, 0.09, strength * (1.0 - lit));
}
