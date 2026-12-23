// Os sons de ambiente: tudo calculado aqui, sem gravação de ninguém. Cada um é
// uma volta sem emenda. Precisa do ffmpeg para gravar em OGG.
//   node tools/audio/ambiente.cjs [som ...]
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const { randomOf } = require("./bares.cjs");

const SR = 44100;
const OUT = path.join(__dirname, "../../assets/audio/ambiente");
const TAU = Math.PI * 2;
const BLEND = SR * 2; // o fim do ruído se mistura ao começo

const seconds = (s) => Math.round(s * SR);

/** Ruído que dá a volta sem estalo, filtrado entre duas frequências. */
function noise(n, rnd, low, high) {
  const raw = new Float32Array(n + BLEND);
  let a = 0, b = 0, c = 0, d = 0;
  const up = 1 - Math.exp((-TAU * high) / SR), down = 1 - Math.exp((-TAU * low) / SR);
  for (let i = 0; i < raw.length; i++) {
    const x = rnd() * 2 - 1;
    a += up * (x - a); b += up * (a - b);   // tira o agudo
    c += down * (b - c); d += down * (c - d); // e o grave
    raw[i] = b - d;
  }
  const out = raw.slice(0, n);
  for (let i = 0; i < BLEND; i++) {
    const p = i / BLEND;
    out[i] = raw[i] * Math.sqrt(p) + raw[n + i] * Math.sqrt(1 - p);
  }
  return level(out, 0.2);
}

/** Ruído quase com nota, como o de um inseto: ressoa só em volta de uma frequência. */
function ring(n, rnd, freq, sharp) {
  const raw = new Float32Array(n + BLEND), w = (TAU * freq) / SR, k = Math.sin(w) / (2 * sharp), a0 = 1 + k;
  let y1 = 0, y2 = 0, x1 = 0, x2 = 0;
  for (let i = 0; i < raw.length; i++) {
    const x = rnd() * 2 - 1, y = (k * (x - x2) + 2 * Math.cos(w) * y1 - (1 - k) * y2) / a0;
    x2 = x1; x1 = x; y2 = y1; y1 = y; raw[i] = y;
  }
  const out = raw.slice(0, n);
  for (let i = 0; i < BLEND; i++) out[i] = raw[i] * Math.sqrt(i / BLEND) + raw[n + i] * Math.sqrt(1 - i / BLEND);
  return level(out, 0.2);
}

/** Leva o som a um volume médio (RMS). */
function level(buf, target) {
  let sum = 0;
  for (const v of buf) sum += v * v;
  const g = target / Math.sqrt(sum / buf.length || 1);
  for (let i = 0; i < buf.length; i++) buf[i] *= g;
  return buf;
}

/** Onda lenta de 0 a 1 que dá voltas inteiras no som. */
const slow = (n, turns, shift = 0) => (i) => 0.5 + 0.5 * Math.sin(TAU * (turns * i / n + shift));

/** Soma um som curto; o que passa do fim continua no começo. */
function put(mix, at, length, pan, wave) {
  const n = mix.l.length, count = seconds(length), from = seconds(at);
  for (let i = 0; i < count; i++) {
    const v = wave(i / SR, i / count), j = (from + i) % n;
    mix.l[j] += v * Math.sqrt(1 - pan); mix.r[j] += v * Math.sqrt(pan);
  }
}

function lay(mix, buf, gain, side = 0) {
  const n = buf.length;
  for (let i = 0; i < n; i++) {
    const g = typeof gain === "function" ? gain(i) : gain;
    mix.l[i] += buf[i] * g; mix.r[i] += buf[(i + side) % n] * g;
  }
}

/** Ecos que também dão a volta. */
function echo(mix, delay, back, times) {
  const n = mix.l.length, l = mix.l.slice(), r = mix.r.slice();
  for (let k = 1; k <= times; k++) {
    const g = back ** k, d = seconds(delay * k);
    for (let i = 0; i < n; i++) {
      const j = (i + d) % n;
      mix.l[j] += (k % 2 ? r[i] : l[i]) * g; mix.r[j] += (k % 2 ? l[i] : r[i]) * g;
    }
  }
}

const arch = (p) => Math.sin(Math.PI * p) ** 0.7;

/** Um canto: notas curtas que escorregam de uma altura a outra. */
function bird(mix, rnd, at, pan, loud, kind) {
  const base = kind.pitch * (0.94 + rnd() * 0.12);
  for (let k = 0; k < kind.notes; k++) {
    let turn = 0;
    put(mix, at + k * kind.step, kind.length, pan, (t, p) => {
      const f = base * (1 + kind.slide * (p - 0.5)) * (1 + kind.trill * Math.sin(TAU * 28 * t)) * (kind.fall ? 1 - 0.05 * k : 1);
      turn += (TAU * f) / SR;
      return loud * arch(p) * (Math.sin(turn) + 0.12 * Math.sin(2 * turn));
    });
  }
}

const BIRDS = [
  { pitch: 3400, notes: 4, step: 0.16, length: 0.09, slide: 0.3, trill: 0 },
  { pitch: 2500, notes: 2, step: 0.34, length: 0.26, slide: -0.22, trill: 0, fall: true },
  { pitch: 4300, notes: 7, step: 0.085, length: 0.05, slide: 0.5, trill: 0 },
  { pitch: 2900, notes: 1, step: 0.5, length: 0.55, slide: 0.1, trill: 0.05 },
];

const SOUNDS = {
  // Pássaros espaçados, para a vila e os caminhos.
  passaros: [36, 5, (mix, n, rnd) => {
    for (let at = 1; at < 35; at += 1.6 + rnd() * 3.2) bird(mix, rnd, at, 0.1 + rnd() * 0.8, 0.05 + rnd() * 0.12, BIRDS[Math.floor(rnd() * BIRDS.length)]);
    echo(mix, 0.13, 0.28, 3);
  }],
  // Mata fechada: folhas, cigarras que vão e vêm e um sapo longe.
  mata: [32, 6, (mix, n, rnd) => {
    const leaf = slow(n, 3), near = slow(n, 2, 0.3), far = slow(n, 3, 0.8);
    lay(mix, noise(n, rnd, 350, 1100), (i) => 0.2 + 0.3 * leaf(i), 9000);
    lay(mix, ring(n, rnd, 4300, 14), (i) => 0.3 * near(i) ** 2 * (0.6 + 0.4 * Math.sin((TAU * 46 * i) / SR)), 300);
    lay(mix, ring(n, rnd, 6100, 18), (i) => 0.14 * far(i) ** 2 * (0.5 + 0.5 * Math.sin((TAU * 31 * i) / SR)), 5000);
    for (const at of [4.2, 4.9, 13.5, 14.1, 14.8, 25.3]) {
      put(mix, at, 0.22, 0.75, (t, p) => 0.05 * arch(p) * Math.sin(TAU * 310 * t) * (0.5 + 0.5 * Math.sin(TAU * 38 * t)));
    }
  }],
  // Vento em lugar aberto, em rajadas.
  vento: [30, 7, (mix, n, rnd) => {
    const a = slow(n, 2), b = slow(n, 5, 0.4);
    lay(mix, noise(n, rnd, 120, 520), (i) => 0.25 + 0.55 * a(i) * (0.5 + 0.5 * b(i)), 12000);
    lay(mix, noise(n, rnd, 700, 1500), (i) => 0.02 + 0.16 * (a(i) * b(i)) ** 2, 7000);
  }],
  // Água parada na beira: marola e gotas.
  agua: [24, 8, (mix, n, rnd) => {
    const a = slow(n, 9), b = slow(n, 14, 0.2);
    lay(mix, noise(n, rnd, 260, 900), (i) => 0.12 + 0.3 * a(i) * b(i), 4000);
    lay(mix, noise(n, rnd, 1200, 3200), (i) => 0.02 + 0.08 * (a(i) * b(i)) ** 2, 2500);
    for (let at = 0.3; at < 23.5; at += 0.25 + rnd() * 0.9) {
      const f = 420 + rnd() * 700, loud = 0.02 + rnd() * 0.05;
      put(mix, at, 0.07 + rnd() * 0.05, 0.2 + rnd() * 0.6, (t, p) => loud * (1 - p) ** 2 * Math.sin(TAU * f * t * (1 + 1.6 * p)));
    }
  }],
  // Mar: seis ondas que quebram e recolhem.
  ondas: [36, 9, (mix, n, rnd) => {
    const crash = (i, shift) => {
      const p = (6 * i / n + shift) % 1;
      return p < 0.35 ? (p / 0.35) ** 2 : ((1 - p) / 0.65) ** 1.6;
    };
    lay(mix, noise(n, rnd, 90, 420), (i) => 0.25 + 0.4 * crash(i, 0), 6000);
    lay(mix, noise(n, rnd, 700, 3000), (i) => 0.03 + 0.28 * crash(i, 0.03) ** 2, 3000);
  }],
  // Pedra funda: ar grave e gotas com eco.
  caverna: [40, 10, (mix, n, rnd) => {
    for (let at = 1.5; at < 38; at += 2.2 + rnd() * 4.5) {
      const f = 900 + rnd() * 900, loud = 0.14 + rnd() * 0.2;
      put(mix, at, 0.16, 0.15 + rnd() * 0.7, (t, p) => loud * Math.exp(-9 * p) * Math.sin(TAU * f * t * (1 + 0.35 * p)));
    }
    echo(mix, 0.29, 0.5, 6);
    const a = slow(n, 3), b = slow(n, 2, 0.5);
    lay(mix, noise(n, rnd, 45, 170), (i) => 0.4 + 0.3 * a(i), 15000);
    lay(mix, noise(n, rnd, 280, 460), (i) => 0.03 + 0.07 * b(i) ** 2, 9000);
  }],
  // Chuva no chão e nas folhas, sem rajada, com gotas mais perto.
  chuva: [28, 12, (mix, n, rnd) => {
    const a = slow(n, 3), b = slow(n, 5, 0.6);
    lay(mix, noise(n, rnd, 900, 5200), (i) => 0.42 + 0.1 * a(i), 9000);
    lay(mix, noise(n, rnd, 180, 700), (i) => 0.16 + 0.08 * b(i), 5000);
    for (let at = 0.05; at < 27.9; at += 0.02 + rnd() * 0.09) {
      const f = 1400 + rnd() * 2600, loud = 0.02 + rnd() ** 3 * 0.09;
      put(mix, at, 0.012 + rnd() * 0.02, rnd(), (t, p) => loud * (1 - p) ** 2 * Math.sin(TAU * f * t * (1 - 0.3 * p)));
    }
  }],
  // Noite: grilos em turnos, cada um com a sua nota, e um sapo longe.
  grilos: [30, 13, (mix, n, rnd) => {
    [[4150, 0.62, 0.2, 0.3], [4480, 0.81, 0.75, 0.22], [3890, 1.13, 0.5, 0.16]].forEach(([f, every, pan, loud], who) => {
      const turns = Math.round(30 / every);
      for (let k = 0; k < turns; k++) {
        if ((k + who * 5) % 13 > 9) continue; // de vez em quando ele cala
        for (let c = 0; c < 3; c++) put(mix, k * (30 / turns) + c * 0.045, 0.032, pan, (t, p) => loud * 0.3 * arch(p) * Math.sin(TAU * f * t));
      }
    });
    for (const at of [3.1, 3.7, 11.8, 19.4, 20.1, 20.8]) {
      put(mix, at, 0.24, 0.85, (t, p) => 0.05 * arch(p) * Math.sin(TAU * 240 * t) * (0.5 + 0.5 * Math.sin(TAU * 32 * t)));
    }
    lay(mix, noise(n, rnd, 200, 700), 0.05, 7000);
  }],
  // Um trovão só: estalo, tombo e o ronco que some. Não é uma volta.
  trovao: [7, 14, (mix, n, rnd) => {
    const low = noise(n, rnd, 35, 160), mid = noise(n, rnd, 200, 900);
    const roll = [0, 0.35, 0.9, 1.7, 2.6].map((at) => [at, 0.5 + rnd() * 0.5]);
    const shape = (s) => roll.reduce((sum, [at, g]) => sum + (s < at ? 0 : g * Math.min(1, (s - at) / 0.06) * Math.exp(-(s - at) * 1.1)), 0);
    lay(mix, low, (i) => shape(i / SR) * Math.min(1, (7 - i / SR) / 1.5), 800);
    lay(mix, mid, (i) => 0.5 * Math.exp((-i / SR) * 3.2) * Math.min(1, i / 400), 300);
  }],
  // Brasa: calor grave e estalos.
  brasa: [28, 11, (mix, n, rnd) => {
    const a = slow(n, 4);
    lay(mix, noise(n, rnd, 70, 320), (i) => 0.22 + 0.18 * a(i), 5000);
    for (let at = 0.1; at < 27.8; at += 0.03 + rnd() ** 3 * 0.8) {
      const f = 1200 + rnd() * 2600, loud = 0.03 + rnd() ** 4 * 0.25;
      put(mix, at, 0.012 + rnd() * 0.02, 0.2 + rnd() * 0.6, (t, p) => loud * (1 - p) ** 3 * (0.5 * Math.sin(TAU * f * t) + rnd() - 0.5));
    }
  }],
};

function render(id) {
  const [length, seed, make] = SOUNDS[id], n = seconds(length);
  const mix = { l: new Float32Array(n), r: new Float32Array(n) };
  make(mix, n, randomOf(seed));
  return mix;
}

function save(id) {
  const mix = render(id), n = mix.l.length, data = Buffer.alloc(n * 8);
  // Todos com o mesmo volume médio; o pico nunca passa de 0,8.
  let sum = 0, peak = 0;
  for (let i = 0; i < n; i++) {
    sum += mix.l[i] ** 2 + mix.r[i] ** 2;
    peak = Math.max(peak, Math.abs(mix.l[i]), Math.abs(mix.r[i]));
  }
  const g = Math.min(0.09 / Math.sqrt(sum / (2 * n)), 0.8 / peak);
  for (let i = 0; i < n; i++) { data.writeFloatLE(mix.l[i] * g, i * 8); data.writeFloatLE(mix.r[i] * g, i * 8 + 4); }
  const done = spawnSync("ffmpeg", ["-y", "-v", "error", "-f", "f32le", "-ar", String(SR), "-ac", "2", "-i", "-", "-map_metadata", "-1",
    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "1", path.join(OUT, `${id}.ogg`)], { input: data, maxBuffer: 1 << 28 });
  if (done.status !== 0) throw new Error(String(done.stderr));
  console.log(id, `${n / SR} s`, `${Math.round(fs.statSync(path.join(OUT, `${id}.ogg`)).size / 1024)} KB`);
}

if (require.main === module) {
  fs.mkdirSync(OUT, { recursive: true });
  const wanted = process.argv.slice(2);
  for (const id of wanted.length ? wanted : Object.keys(SOUNDS)) save(id);
}
