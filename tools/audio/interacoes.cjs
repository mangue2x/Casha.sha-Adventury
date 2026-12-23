// Os sons curtos de mexer no cenário: calculados aqui, sem gravação de ninguém.
// Grava em WAV, sem precisar do ffmpeg.
//   node tools/audio/interacoes.cjs
const fs = require("node:fs");
const path = require("node:path");
const { hit, highpass, lowpass, body, randomOf, SR } = require("./bares.cjs");

const OUT = path.join(__dirname, "../../assets/audio/interacoes");
const TAU = Math.PI * 2;
const PEAK = 0.5;

/** Junta sons curtos: [[em que segundo, som, volume]]. */
function join(seconds, parts) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  for (const [at, sound, gain] of parts) {
    const from = Math.round(at * SR);
    for (let i = 0; i < sound.length && from + i < out.length; i++) out[from + i] += sound[i] * gain;
  }
  return out;
}

/** Batida em madeira: pele curta com duas ressonâncias. */
const wood = (rnd, f, long) => body(body(hit(rnd, long * 7, (t, n) => (0.7 * Math.sin(TAU * f * t) + 0.5 * n * Math.exp(-t / 0.004)) * Math.exp(-t / long)), f * 2.1, 6, 0.6), f * 3.4, 6, 0.4);
/** Rangido: estalinhos que aceleram e param. */
function creak(rnd, seconds, f, from, to) {
  const parts = [];
  for (let at = 0; at < seconds; at += 1 / (from + (to - from) * (at / seconds))) parts.push([at, wood(rnd, f * (1 + at / seconds * 0.25), 0.006), 0.35 + rnd() * 0.3]);
  return join(seconds + 0.1, parts);
}
/** Folhas ou papel: sopros de ruído agudo. */
const rustle = (rnd, seconds, cut) => highpass(hit(rnd, seconds, (t, n) => n * Math.sin(Math.PI * t / seconds) ** 2 * (0.5 + 0.5 * Math.sin(TAU * 23 * t))), cut);
const bell = (rnd, f, long) => hit(rnd, long * 5, (t) => (Math.sin(TAU * f * t) + 0.5 * Math.sin(TAU * f * 2.76 * t) + 0.25 * Math.sin(TAU * f * 5.4 * t)) * Math.exp(-t / long) * Math.min(1, t / 0.001));
const drop = (rnd, f, long) => hit(rnd, long * 5, (t) => Math.sin(TAU * (f * t + f * 1.4 * t * t / (2 * long * 3))) * Math.exp(-t / long) * Math.min(1, t / 0.003));

const SOUNDS = {
  banco: (r) => join(0.5, [[0, wood(r, 150, 0.04), 0.8], [0.09, creak(r, 0.22, 320, 60, 25), 0.35]]),
  rede: (r) => join(0.9, [[0, rustle(r, 0.4, 900), 0.3], [0.12, creak(r, 0.6, 240, 26, 48), 0.6]]),
  lampiao: (r) => join(0.6, [[0, bell(r, 1900, 0.018), 0.35], [0.05, lowpass(hit(r, 0.5, (t, n) => n * Math.min(1, t / 0.05) * Math.exp(-t / 0.11)), 900), 1.6]]),
  fruta: (r) => join(0.6, [[0, rustle(r, 0.32, 1800), 0.6], [0.26, wood(r, 210, 0.025), 0.6]]),
  poco: (r) => join(1.3, [[0, creak(r, 0.4, 280, 20, 34), 0.35], [0.45, lowpass(hit(r, 0.5, (t, n) => n * Math.min(1, t / 0.01) * Math.exp(-t / 0.12)), 1600), 1.1],
    [0.62, drop(r, 520, 0.05), 0.4], [0.8, drop(r, 740, 0.04), 0.3], [1.02, drop(r, 610, 0.04), 0.2]]),
  placa: (r) => join(0.35, [[0, wood(r, 270, 0.022), 0.8], [0.1, wood(r, 250, 0.02), 0.35]]),
  segredo: (r) => join(1.0, [0, 0.07, 0.13, 0.24, 0.31].map((at, i) => [at, bell(r, [2150, 2610, 2380, 2900, 3220][i], 0.07), 0.45])),
  pista: (r) => join(0.5, [[0, rustle(r, 0.18, 2600), 0.6], [0.2, rustle(r, 0.24, 2200), 0.45]]),
  porta: (r) => join(0.6, [[0, wood(r, 170, 0.035), 0.9], [0.17, wood(r, 176, 0.035), 0.75]]),
  carinho: (r) => join(0.7, [[0, rustle(r, 0.25, 1200), 0.28], [0.22, rustle(r, 0.25, 1300), 0.24], [0.3, bell(r, 1318, 0.09), 0.14], [0.42, bell(r, 1760, 0.1), 0.14]]),
};

fs.mkdirSync(OUT, { recursive: true });
Object.entries(SOUNDS).forEach(([id, make], k) => {
  const x = make(randomOf(100 + k)), n = x.length, tail = Math.round(0.03 * SR);
  let top = 0;
  for (const v of x) top = Math.max(top, Math.abs(v));
  const wav = Buffer.alloc(44 + n * 2);
  wav.write("RIFF", 0); wav.writeUInt32LE(36 + n * 2, 4); wav.write("WAVEfmt ", 8); wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22); wav.writeUInt32LE(SR, 24); wav.writeUInt32LE(SR * 2, 28);
  wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write("data", 36); wav.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) wav.writeInt16LE(Math.round(x[i] / top * PEAK * Math.min(1, (n - i) / tail) * 32767), 44 + i * 2);
  fs.writeFileSync(path.join(OUT, `${id}.wav`), wav);
  console.log(id, (n / SR).toFixed(2) + " s");
});
