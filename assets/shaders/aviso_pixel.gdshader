shader_type canvas_item;
// Aviso de ataque desenhado na grade do jogo: 1 unidade do mundo = 1 pixel da arte.
// O contorno também é da matéria: poça, labareda, lasca, trança, fio. Ele nunca
// corta a área de dano, só passa dela alguns pixels. O miolo chega à borda no acerto.

uniform int shape = 0;            // 0 fatia, 1 faixa, 2 círculo, 3 mira de tiro (sem borda)
uniform int stuff = 0;            // na ordem de WarnMarks.STUFF
uniform vec2 way = vec2(1.0, 0.0);
uniform vec2 size = vec2(20.0);   // fatia: alcance e meio ângulo; faixa: comprimento e largura; círculo: raio
uniform float phase = 0.0;        // 0 a 1 até o golpe
uniform float fade = 0.0;         // depois do golpe: 0 a 1 até sumir, sem borda
uniform float crest = -1.0;       // raio da onda que está correndo
uniform float seed = 0.0;
uniform vec3 base = vec3(0.22, 0.50, 0.42);
uniform vec3 dark = vec3(0.10, 0.22, 0.24);
uniform vec3 glint = vec3(0.62, 0.86, 0.56);
uniform vec3 rim = vec3(1.0, 0.36, 0.18);  // laranja: sai daí; roxo: alguém vai aparecer; verde: cura

const vec3 INK = vec3(0.106, 0.078, 0.141);
const vec3 HOT = vec3(1.0, 0.36, 0.18);
const vec3 CREAM = vec3(1.0, 0.94, 0.77);

varying vec2 at;

float rnd(vec2 p) {
	return fract(sin(dot(p + seed, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer(vec2 p) {
	ivec2 c = ivec2(int(mod(p.x, 4.0)), int(mod(p.y, 4.0)));
	int grid[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(grid[c.y * 4 + c.x]) + 0.5) / 16.0;
}

// Ruído em volta do centro, para a poça não ser um círculo.
float wobble(float angle, float knots) {
	float t = (angle / TAU + 0.5) * knots;
	float a = rnd(vec2(mod(floor(t), knots), 3.0));
	float b = rnd(vec2(mod(floor(t) + 1.0, knots), 3.0));
	return mix(a, b, smoothstep(0.0, 1.0, fract(t)));
}

// Quanto o contorno passa da área em cada nó da borda; f vai de 0 a 1 entre dois nós.
float knob(float k, float next, float f) {
	float a = rnd(vec2(k, 21.0));
	float peak = 1.0 - abs(2.0 * f - 1.0);
	float beat = floor(phase * 12.0);
	if (stuff == 0) { return 5.0 * mix(a, rnd(vec2(next, 21.0)), smoothstep(0.0, 1.0, f)); }
	if (stuff == 1) { return (3.0 + 3.0 * a) * (1.0 - f) * (1.0 - f); }
	if (stuff == 2) { return 6.0 * clamp(size.x / 40.0, 1.0, 1.7) * mix(a, rnd(vec2(next, 21.0)), f); }
	if (stuff == 3) { return (3.0 + 2.5 * a) * sqrt(max(0.0, 1.0 - (2.0 * f - 1.0) * (2.0 * f - 1.0))); }
	if (stuff == 4) { return 1.5 + 1.5 * sin(f * TAU); }
	if (stuff == 5) { return (2.0 + 5.0 * rnd(vec2(k, beat))) * peak * sqrt(peak); }
	if (stuff == 6) { return 2.0 * floor(3.9 * rnd(vec2(k, floor(beat / 3.0)))); }
	if (stuff == 7) { return shape == 1 ? 0.0 : 4.0 * f * f; }
	if (stuff == 9) { return 1.2 + 1.2 * sin(f * TAU) + max(0.0, 5.0 - abs(f - 0.5) * 15.0); }
	if (stuff == 10) { return (2.5 + 5.0 * a) * (f < 0.35 ? f / 0.35 : (1.0 - f) / 0.65); }
	return 0.0;
}

float around(float walk, float whole, bool closed) {
	float step_ = float[](13.0, 11.0, 9.0, 12.0, 9.0, 8.0, 6.0, 14.0, 10.0, 15.0, 10.0, 8.0, 7.0, 16.0, 16.0)[stuff];
	float n = max(4.0, floor(whole / step_ + 0.5));
	float u = walk / whole * n;
	float k = floor(u);
	return knob(closed ? mod(k, n) : k, closed ? mod(k + 1.0, n) : k + 1.0, u - k);
}

// Ponta da faixa: a, de -1 a 1, é o lugar na largura.
float nose(float a, float tall) {
	float b = min(1.0, abs(a));
	if (stuff == 1) { return tall * (1.0 - abs(2.0 * fract((a + 1.0) * 1.5) - 1.0)); }
	if (stuff == 2 || stuff == 9 || stuff == 5) { return tall * 0.4 * (1.0 - b) + around((a + 1.0) * size.y / 2.0, size.y, false); }
	if (stuff == 6) { return 2.0 * floor(4.0 * rnd(vec2(floor((a + 1.0) * size.y / 8.0), floor(phase * 6.0)))); }
	if (stuff == 7 || stuff == 10 || stuff == 12 || stuff == 13) { return tall * (1.0 - b); }
	return tall * sqrt(max(0.0, 1.0 - b * b));
}

// Distância até o contorno, positiva dentro.
float room(vec2 p) {
	float len = length(p);
	if (shape == 2) {
		float small = min(1.0, size.x / 26.0);
		return size.x + small * around((atan(p.y, p.x) / TAU + 0.5) * TAU * size.x, TAU * size.x, true) - len;
	}
	float along = dot(p, way);
	float across = dot(p, vec2(-way.y, way.x));
	if (shape == 1) {
		float half_ = size.y / 2.0;
		float a = across / half_;
		float small = clamp(size.y / 20.0, 0.5, 1.0);
		float sides = half_ + small * around(along + (across > 0.0 ? 5.0 : 0.0), size.x, false) - abs(across);
		if (stuff == 7 || stuff == 12) {  // folha de lança: engrossa no meio
			sides += 4.0 * sin(PI * clamp(along / size.x, 0.0, 1.0));
		}
		float ahead = size.x + nose(a, min(half_, 10.0)) - along;
		return min(sides, min(ahead, along + 3.0 * (1.0 - a * a)));
	}
	float turn = atan(across, along);
	float side = size.y - abs(turn);
	float flank = side > PI / 2.0 ? len : len * sin(side);
	float edge = size.x + around((turn + size.y) * size.x, 2.0 * size.y * size.x, false);
	return min(edge - len, flank + 0.5 * around(len, size.x, false) * step(6.0, len));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	float len = length(p);
	float along = dot(p, way);
	float across = dot(p, vec2(-way.y, way.x));
	float turn = atan(across, along);
	float inside = shape == 3 ? 0.0 : room(p);
	vec4 ink = vec4(0.0);
	bool late = phase >= 0.75;

	if (inside > 0.0) {
		if (fade <= 0.0) {
			ink = vec4(INK, 0.16 + 0.14 * phase);
		}
		float dist = shape == 1 ? along : len;
		float front = size.x * phase;
		// Caminho do golpe (run) e lado dele (lat): garras e lâminas correm por aqui.
		float run = shape == 1 ? along : (turn + (shape == 0 ? size.y : PI)) * size.x * 0.7;
		float span = shape == 1 ? size.x : (shape == 0 ? size.y : PI) * 2.0 * size.x * 0.7;
		if (shape == 2) {         // no círculo são quatro lâminas girando juntas
			span /= 4.0;
			run = mod(run, span);
		}
		float lat = shape == 1 ? across + size.y / 2.0 : len;
		float wide = shape == 1 ? size.y : size.x;
		if (stuff == 0) {         // gosma: escorre do corpo até a borda
			float edge = shape == 1 ? rnd(vec2(floor(across / 4.0), 3.0)) : wobble(turn, 14.0);
			float gap = (size.x + 3.0) * phase * (0.72 + 0.28 * mix(edge, 1.0, phase * phase)) - dist;
			if (gap > 0.0) {
				ink = vec4(gap < 1.2 ? dark : (gap < 2.4 ? glint : base), gap < 2.4 ? 1.0 : 0.88);
				vec2 cell = floor(p / 5.0);
				vec2 spot = p - cell * 5.0 - 2.5;
				float pop = fract(rnd(cell) + phase * 1.6);
				if (gap >= 2.4 && rnd(cell + 7.0) > 0.45 && abs(spot.x) + abs(spot.y) < 0.6 + 2.0 * pop && pop < 0.8) {
					ink = vec4(mix(base, glint, 0.5), 1.0);
				}
			}
		} else if (stuff == 1) {  // garras: riscam o chão, uma falange por vez
			float rows = wide > 40.0 ? 5.0 : 3.0;
			float row = clamp(floor(lat / (wide / rows)), 0.0, rows - 1.0);
			float bend = floor(3.0 * rnd(vec2(floor(run / 9.0), row))) - 1.0;
			float off = lat - (row + 0.5) * wide / rows - bend * 0.8;
			float tip = 3.0 + (span - 3.0) * phase - 5.0 * abs(row - 1.0) * (1.0 - phase);
			float chunk = fract(run / 18.0 + row * 0.33);
			float thick = chunk < 0.12 ? 0.0 : (chunk < 0.25 || chunk > 0.88 ? 0.7 : 1.3);
			if (run < tip) {
				if (abs(off) < thick) {
					ink = vec4(tip - run < 9.0 ? CREAM : dark, 1.0);
				} else if (off > 0.0 && off < thick + 1.0) {
					ink = vec4(glint, 1.0);
				} else if (rnd(floor(p / 2.0)) > 0.93) {
					ink = vec4(base, 0.9);
				}
			}
		} else if (stuff == 2 || stuff == 4 || stuff == 9) {  // rachadura, fios de cabelo, raízes
			bool hair = stuff == 4;
			float arms = shape == 1 ? max(2.0, floor(size.y / 7.0)) : (hair ? 15.0 : (stuff == 9 ? 7.0 : 9.0));
			float knee = floor(dist / 8.0);
			float slot;
			float unit;               // pixels por braço
			float id;
			if (shape == 1) {
				unit = size.y / arms;
				slot = (across + size.y / 2.0) / unit;
				id = clamp(floor(slot), 0.0, arms - 1.0);
			} else {
				unit = TAU / arms * len;
				slot = (turn / TAU + 0.5) * arms;
				id = mod(floor(slot), arms);
			}
			float sway;
			if (hair) {
				sway = 0.24 * sin(dist / 6.0 + id * 2.1 + phase * 7.0);
			} else {
				float a = rnd(vec2(knee, shape == 1 ? id : 1.0)) - 0.5;
				float b = rnd(vec2(knee + 1.0, shape == 1 ? id : 1.0)) - 0.5;
				sway = 0.62 * mix(a, b, fract(dist / 8.0));
			}
			float push = (rnd(vec2(id, 9.0)) - 0.5) * (shape == 1 ? 0.1 : 0.2);
			float gap = abs(fract(slot) - 0.5 + sway + push) * unit;
			float thick = hair ? 0.8 : mix(stuff == 9 ? 2.4 : 2.0, 0.8, dist / size.x);
			float tip = front * (hair ? 0.8 + 0.2 * mix(rnd(vec2(id, 5.0)), 1.0, phase) : 1.0);
			if (dist < tip) {
				if (gap < thick) {
					ink = vec4(tip - dist < 6.0 && dist > 9.0 ? CREAM : (stuff == 2 ? dark : (mod(id, 2.0) < 1.0 ? base : mix(base, glint, 0.45))), 1.0);
				} else if (gap < thick + 1.0) {
					ink = vec4(stuff == 2 ? glint : dark, 0.95);
				} else if (stuff == 9 && gap < thick + 3.4 && fract(dist / 11.0 + id * 0.3) < 0.28) {
					ink = vec4(glint, 1.0);   // folhas nos nós da raiz
				} else if (stuff == 2 && rnd(floor(p / 2.0)) > 0.955) {
					ink = vec4(glint, 0.9);
				}
			}
			if (stuff == 2 && shape == 2 && size.x > 40.0 && fade <= 0.0) {  // o tremor, em anéis reticulados
				if (fract(len / 22.0 - phase * 4.0) > 0.8 && bayer(p) < 0.45 && ink.a < 0.8) {
					ink = vec4(1.0, 0.80, 0.33, 0.75);
				}
			}
		} else if (stuff == 3) {  // fumaça: rolos que incham atrás da frente
			float best = -1.0;
			vec2 lean = vec2(0.0);
			for (int i = -1; i <= 1; i++) {
				for (int j = -1; j <= 1; j++) {
					vec2 cell = floor(p / 8.0) + vec2(float(i), float(j));
					vec2 mid = (cell + 0.5) * 8.0 + (vec2(rnd(cell), rnd(cell + 5.0)) - 0.5) * 5.0;
					float far = shape == 1 ? dot(mid, way) : length(mid);
					float ball = clamp((front + 5.0 - far) * 0.5, 0.0, 6.4) * (0.75 + 0.25 * sin(phase * 9.0 + rnd(cell) * 6.0));
					float deep = ball - length(p - mid);
					if (deep > best) {
						best = deep;
						lean = p - mid;
					}
				}
			}
			if (best > 0.0) {
				ink = vec4(best < 1.0 ? dark : (lean.x + lean.y < -2.0 ? glint : base), 0.92);
			}
		} else if (stuff == 5) {  // brasa: o chão tosta e a chama corre na frente
			float lick = 5.0 * rnd(vec2(floor((shape == 1 ? across : turn * size.x) / 3.0), floor(phase * 12.0)));
			float gap = front + 2.0 + lick * (1.0 - phase) - dist;
			if (gap > 0.0) {
				ink = vec4(gap < 1.5 ? CREAM : (gap < 4.0 ? glint : (gap < 7.0 ? base : dark)), gap < 7.0 ? 1.0 : 0.85);
				vec2 cell = floor(p / 2.0);
				if (gap >= 7.0 && rnd(cell) > 0.86) {
					ink = vec4(fract(rnd(cell + 3.0) + phase * 3.0) < 0.5 ? base : glint, 1.0);
				}
			}
		} else if (stuff == 6) {  // zeros e uns acendendo do corpo até a borda
			vec2 cell = floor(p / vec2(6.0, 8.0));
			vec2 dot_ = floor(p - cell * vec2(6.0, 8.0));
			vec2 mid = (cell + 0.5) * vec2(6.0, 8.0);
			float far = shape == 1 ? dot(mid, way) : length(mid);
			float gap = front + 3.0 - far;
			if (gap > 0.0) {
				ink = vec4(dark, 0.85);
				bool one = fract(rnd(cell) + floor(phase * 6.0) * 0.37) < 0.5;
				bool lit = one ? dot_.x == 2.0 : ((dot_.x == 1.0 || dot_.x == 3.0) || (dot_.x == 2.0 && (dot_.y == 1.0 || dot_.y == 6.0)));
				if (lit && dot_.y >= 1.0 && dot_.y <= 6.0) {
					ink = vec4(gap < 9.0 ? CREAM : (rnd(cell + 2.0) > 0.6 ? glint : base), 1.0);
				}
			}
		} else if (stuff == 7) {  // corte: uma lua fina que a lâmina abre no ar
			float tip = span * min(1.0, phase * 1.05);
			float t = run / max(1.0, tip);
			if (t > 0.0 && t < 1.0) {
				float belly = sin(PI * pow(t, 1.6));   // mais grossa perto da ponta
				float deep = shape == 1 ? abs(across) - size.y * 0.42 * belly : abs(len - size.x * (0.86 - 0.16 * belly)) - size.x * 0.17 * belly;
				float back_ = shape == 1 ? across : size.x * (0.86 - 0.16 * belly) - len;
				if (deep < 0.0) {
					ink = vec4(deep > -1.2 ? dark : (back_ < 0.0 ? CREAM : (t > 0.55 ? glint : base)), t < 0.4 && bayer(p) > t * 2.5 ? 0.0 : 1.0);
				}
			}
		} else if (stuff == 8) {  // queda: a sombra do que vem de cima cresce
			float gap = size.x * (0.25 + 0.75 * phase) - len;
			if (gap > 0.0 && (gap > 4.0 || bayer(p) < 0.55)) {
				ink = vec4(dark, 0.55 + 0.35 * phase);
			}
			float beat = fract(phase * 3.0);
			if (abs(len - size.x * (1.0 - beat)) < 0.8 && bayer(p) < 0.6) {
				ink = vec4(glint, 1.0);
			}
		} else if (stuff == 10) { // gelo: lascas que crescem para fora
			vec2 cell = floor(p / 7.0);
			vec2 spot = p - cell * 7.0 - 3.5;
			vec2 cut = rnd(cell) > 0.5 ? vec2(0.8, 0.6) : vec2(-0.6, 0.8);
			float far = (shape == 1 ? dot((cell + 0.5) * 7.0, way) : length((cell + 0.5) * 7.0)) + 4.0 * rnd(cell + 4.0);
			float side = dot(spot, cut);
			if (front + 3.0 > far) {
				ink = vec4(abs(side) < 0.7 ? CREAM : (side > 0.0 ? base : glint), 0.92);
				if (max(abs(spot.x), abs(spot.y)) > 3.0) {
					ink = vec4(dark, 0.9);
				}
			}
		} else if (stuff == 14) { // corte que toma a sala: um risco só, a sombra que se abre dele, e a lâmina enorme
			float gap = abs(across);
			float t = clamp(along / size.x, 0.0, 1.0);
			float full = size.y * 0.5;
			if (fade <= 0.0) {
				float head = size.x * phase / 0.22;
				float wide = full * smoothstep(0.15, 0.85, phase); // o chão escurece até a sala inteira
				ink = vec4(dark, gap < wide ? 0.42 : 0.0);
				if (gap < wide && wide - gap < 14.0 && bayer(p) > (wide - gap) / 14.0) {
					ink.a = 0.0;
				}
				float thin = 2.0 * pow(4.0 * t * (1.0 - t), 0.3);
				if (along < head) {
					if (gap < thin) {
						ink = vec4(head - along < 26.0 || (late && fract(phase * 14.0) < 0.5) ? CREAM : base, 1.0);
					} else if (gap < thin + 1.0) {
						ink = vec4(INK, 0.7);
					}
				}
			} else {
				float open = fade < 0.1 ? fade / 0.1 : (fade < 0.3 ? 1.0 : pow(max(0.0, 1.0 - (fade - 0.3) / 0.45), 2.0));
				float blade = full * 0.95 * open * pow(4.0 * t * (1.0 - t), 0.85);
				float edge = blade - gap;
				if (edge > 0.0 && blade > 1.0) {
					ink = vec4(edge < 2.0 ? CREAM : (edge < 7.0 ? base : (edge < 9.0 ? glint : INK)), 1.0);
					// fios de luz dentro do vão, no sentido do corte
					float lane_ = floor(gap / 13.0);
					if (edge > 12.0 && mod(gap, 13.0) < 1.0 && fract(along / size.x * 3.0 + lane_ * 0.37 - fade * 4.0) < 0.35) {
						ink = vec4(base, 1.0);
					}
					if (gap < 5.0 * (1.0 - fade * 2.5)) {
						ink = vec4(CREAM, 1.0);
					}
				} else if (gap < 1.0 && bayer(p) > (fade - 0.5) * 2.0) {
					ink = vec4(base, 1.0);
				}
			}
		} else if (stuff == 12 && shape == 1) {  // corte avulso: uma linha só; no golpe o talho aparece inteiro nela
			float t = clamp(along / size.x, 0.0, 1.0);
			float gap = abs(across);
			ink = vec4(0.0);
			if (fade <= 0.0) {
				float head = size.x * phase / 0.22;      // risca o chão de uma ponta à outra
				float thin = 0.65 + 0.5 * sin(PI * t);   // mais fina nas pontas, como o próprio corte
				if (along > 0.0 && along < min(head, size.x)) {
					if (gap < thin) {
						ink = vec4(head - along < 16.0 || (late && fract(phase * 14.0) < 0.5) ? CREAM : base, 1.0);
					} else if (gap < thin + 1.0) {
						ink = vec4(INK, 0.8);
					}
				}
			} else {
				float open = fade < 0.1 ? 1.0 : pow(max(0.0, 1.0 - (fade - 0.1) / 0.6), 2.0);
				float blade = 6.0 * open * pow(4.0 * t * (1.0 - t), 0.45);
				if (blade > 0.8 && gap < blade) {        // clarão, depois um vão escuro de beira vermelha
					ink = vec4(fade < 0.16 ? (gap < blade * 0.6 ? CREAM : base) : (blade - gap < 1.4 ? base : (blade - gap < 2.4 ? glint : INK)), 1.0);
				} else if (gap < 0.75 && along > 0.0 && along < size.x && bayer(p) > (fade - 0.5) * 2.0) {
					ink = vec4(base, 1.0);               // a cicatriz some por último
				}
				vec2 star = abs(vec2(along - size.x * 0.5, across));
				float ray = 9.0 * (1.0 - fade / 0.24);   // o brilho do fio da lâmina
				if (star.x * star.y < 1.2 && max(star.x * 0.5, star.y) < ray) {
					ink = vec4(CREAM, 1.0);
				}
			}
		} else if (stuff == 12) { // cortes: fios vermelhos se esticam de ponta a ponta; no golpe cada um se abre
			ink = vec4(dark, fade > 0.0 ? 0.0 : 0.22 + 0.25 * phase);
			float best = 0.0;     // o corte mais aberto fica por cima
			for (int i = 0; i < 7; i++) {
				float id = float(i);
				float whole;      // comprimento do fio
				float s;          // lugar no fio
				float d;          // distância até ele
				float tilt = PI * (id * 3.0 + 0.3 + 0.5 * rnd(vec2(id, 31.0))) / 7.0;
				vec2 run_ = vec2(cos(tilt), sin(tilt));
				float off = (rnd(vec2(id, 37.0)) - 0.5) * size.x * 0.5;
				whole = 2.0 * sqrt(size.x * size.x - off * off);
				s = dot(p, run_) + whole / 2.0;
				d = dot(p, vec2(-run_.y, run_.x)) - off;
				if (mod(id, 2.0) > 0.5) {
					s = whole - s;  // um vem de cada lado
				}
				if (fade <= 0.0) {
					float born = (phase - 0.05 - id * 0.62 / 7.0) / 0.13;
					float head = whole * min(1.0, born);
					if (born > 0.0 && s < head) {
						float hum = born < 2.2 ? sin(s * 0.12 + phase * 90.0) * 1.3 * (1.0 - born / 2.2) : 0.0;  // vibra ao esticar
						float gap_ = abs(d + hum);
						if (gap_ < 0.75) {
							ink = vec4(born < 1.0 && head - s < 14.0 ? CREAM : (late && fract(phase * 14.0) < 0.5 ? glint : base), 1.0);
						} else if (gap_ < 1.8 && ink.a < 0.99) {
							ink = vec4(INK, 0.8);
						}
					}
				} else {
					float age = (fade - id * 0.36 / 7.0) / 0.6;
					float t = clamp(s / whole, 0.0, 1.0);
					float taper = 4.0 * t * (1.0 - t);
					float open = age < 0.0 ? 0.0 : (age < 0.12 ? 1.0 : pow(max(0.0, 1.0 - (age - 0.12) / 0.88), 2.0));
					float wide_ = min(9.0, size.x * 0.16) * open * taper;
					float gap_ = abs(d);
					if (wide_ > 0.8 && gap_ < wide_ && wide_ - gap_ > best) {
						best = wide_ - gap_;
						// nasce como um clarão; ao fechar, o meio vira um vão escuro de beira vermelha
						ink = vec4(age < 0.2 ? (gap_ < wide_ * 0.55 ? CREAM : base) : (wide_ - gap_ < 1.6 ? base : (wide_ - gap_ < 2.6 ? glint : INK)), 1.0);
					} else if (best <= 0.0 && gap_ < 0.75 && bayer(p) > (fade - 0.5) * 2.0) {
						ink = vec4(base, 1.0);   // a cicatriz fina fica um instante
					}
				}
			}
		} else if (stuff == 13) { // papel: vincos em V que marcham para onde o avião vai
			float v = mod(dist + abs(shape == 1 ? across : 0.0) - phase * 48.0, 16.0);
			ink = vec4(dark, 0.45);
			if (v < 1.5) {
				ink = vec4(CREAM, 1.0);
			} else if (v < 5.0 && dist < front + 4.0) {
				ink = vec4(glint, 0.85);
			}
		} else {                  // cura: cruzes subindo
			vec2 cell = floor((p + vec2(0.0, phase * 18.0)) / 12.0);
			vec2 spot = abs(p + vec2(0.0, phase * 18.0) - cell * 12.0 - 6.0);
			if (rnd(cell) > 0.4 && min(spot.x, spot.y) < 1.0 && max(spot.x, spot.y) < 3.0) {
				ink = vec4(glint, 1.0);
			}
		}
		if (fade > 0.0 && stuff != 12 && stuff != 14 && bayer(p) < fade) {
			ink.a = 0.0;
		}
	}
	if (crest >= 0.0) {
		float gap = abs(len - crest + 2.0 * (wobble(turn, 40.0) - 0.5));
		if (gap < 1.2) {
			ink = vec4(CREAM, 1.0);
		} else if (gap < 2.6) {
			ink = vec4(HOT, 1.0);
		} else if (gap < 3.8) {
			ink = vec4(INK, 1.0);
		}
	}
	if (shape == 3) {             // gotas da própria matéria marcham na direção do tiro
		ink = vec4(0.0);
		float step_ = 15.0;
		float beat = fract((along - 12.0) / step_ - phase * 2.0) * step_ - step_ / 2.0;
		float drop = 1.2 + 2.0 * phase + (stuff == 7 || stuff == 1 ? 0.6 : 0.0);
		float gap = stuff == 5 || stuff == 6 || stuff == 0 || stuff == 3 || stuff == 8 ? drop - length(vec2(beat, across)) : drop - abs(beat) * 0.55 - abs(across);
		if (along > 11.0 && along < size.x) {
			if (gap > 1.2) {
				ink = vec4(late ? CREAM : glint, 1.0);
			} else if (gap > 0.0) {
				ink = vec4(base, 1.0);
			} else if (gap > -1.2) {
				ink = vec4(INK, 0.9);
			}
		}
	} else if (fade <= 0.0 && abs(inside) < 10.0 && stuff != 14 && !(stuff == 12 && shape == 1)) {
		vec3 tone = late && fract(phase * 14.0) < 0.5 ? CREAM : (stuff == 12 ? base : rim);
		bool gap = false;         // sombra e cura: traço aberto; papel: linha de dobrar
		float walk = shape == 1 ? (abs(across) > size.y / 2.0 - 3.0 ? along : across) : (turn + PI) * size.x;
		if (stuff == 8 && shape == 2) {
			gap = fract((turn / TAU + 0.5) * 6.0 + phase) > 0.62;
		} else if (stuff == 13 || stuff == 11) {
			gap = mod(walk, 9.0) > 6.0;
		}
		float near = 99.0;        // o vizinho mais de fora (ou de dentro) dá um traço inteiro em qualquer ponta
		float reach = inside > 0.0 && stuff != 12 ? 2.0 : 1.0;  // o fio dos cortes é fino
		float turned = inside > 0.0 ? 1.0 : -1.0;
		near = min(near, turned * room(p + vec2(reach, 0.0)));
		near = min(near, turned * room(p - vec2(reach, 0.0)));
		near = min(near, turned * room(p + vec2(0.0, reach)));
		near = min(near, turned * room(p - vec2(0.0, reach)));
		if (near <= 0.0 && !gap) {
			ink = vec4(inside > 0.0 ? tone : INK, 1.0);
			if (stuff == 4 && inside > 0.0 && mod(walk, 9.0) < 3.0) {
				ink = vec4(late ? tone : glint, 1.0);   // a trança troca de fio
			}
		}
	}
	COLOR = ink;
}
