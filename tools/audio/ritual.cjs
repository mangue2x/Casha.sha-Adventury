// Os sons do Ritual da Casha: calculados aqui, sem gravação de ninguém.
// Grava em WAV, sem precisar do ffmpeg.
//   node tools/audio/ritual.cjs
const fs = require("node:fs");
const path = require("node:path");
const { hit, highpass, lowpass, randomOf, SR } = require("./bares.cjs");

const OUT = path.join(__dirname, "../../assets/audio/ritual");
const TAU = Math.PI * 2;
const note = (semitones) => 440 * 2 ** (semitones / 12);

/** Junta sons: [[em que segundo, som, volume]]. */
function join(seconds, parts) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  for (const [at, sound, gain] of parts) {
    const from = Math.round(at * SR);
    for (let i = 0; i < sound.length && from + i < out.length; i++) out[from + i] += sound[i] * gain;
  }
  return out;
}

const bell = (r, f, long) => hit(r, long * 4, (t) => (Math.sin(TAU * f * t) + 0.45 * Math.sin(TAU * f * 2.76 * t) * Math.exp(-t / long * 2) + 0.2 * Math.sin(TAU * f * 5.4 * t) * Math.exp(-t / long * 5)) * Math.exp(-t / long) * Math.min(1, t / 0.002));
/** Coro sem boca: três vozes quase iguais que entram e saem devagar. */
const choir = (r, f, seconds, rise = 0.3) => lowpass(hit(r, seconds, (t) => [0.996, 1, 1.005].reduce((sum, d) => sum + Math.sin(TAU * f * d * t) + 0.3 * Math.sin(TAU * f * 2 * d * t), 0) / 3 * Math.min(1, t / rise) * Math.min(1, (seconds - t) / 0.35)), 2600);
/** Metal de fanfarra: harmônicos que abrem no ataque, com um vibrato leve. */
const brass = (r, f, seconds) => lowpass(hit(r, seconds, (t) => {
  let sum = 0;
  const open = Math.min(1, t / 0.05), w = f * t + 0.003 * f * Math.sin(TAU * 5.5 * t) / 5.5;
  for (let k = 1; k <= 9; k++) sum += Math.sin(TAU * k * w) / k * Math.min(1, open * 9 / k * 0.6);
  return sum * Math.min(1, t / 0.018) * Math.min(1, (seconds - t) / 0.09) * (0.75 + 0.25 * Math.exp(-t / 0.2));
}), 4200);
const drum = (r, long) => lowpass(hit(r, long * 4, (t, n) => (Math.sin(TAU * (62 * t + 5 * (1 - Math.exp(-t / 0.03)))) + 0.25 * n * Math.exp(-t / 0.02)) * Math.exp(-t / long)), 900);
const wind = (r, seconds, shape) => lowpass(highpass(hit(r, seconds, (t, n) => n * shape(t / seconds)), 500), 3200);
const sparkle = (r, seconds, count, low) => join(seconds, Array.from({ length: count }, (_, i) => [i / count * seconds * 0.7 + r() * 0.05, bell(r, note(low + [0, 4, 7, 11, 12, 16, 19][Math.floor(r() * 7)]), 0.12), 0.3]));

const SOUNDS = {
  // Cresce por 4,2 s e para quando a família vai aparecer.
  despertar: [0.42, (r) => join(4.3, [
    [0, choir(r, note(-24), 4.25, 2.6), 0.7], [0.8, choir(r, note(-17), 3.45, 2.2), 0.5], [1.8, choir(r, note(-12), 2.45, 1.8), 0.4],
    [0, wind(r, 4.25, (p) => p ** 2.2 * Math.min(1, (1 - p) * 14)), 0.45],
    ...Array.from({ length: 22 }, (_, i) => [4.2 * (1 - (1 - i / 22) ** 1.6), bell(r, note([3, 7, 10, 14][i % 4] + 12 * Math.floor(i / 11)), 0.16), 0.05 + 0.008 * i])])],
  nome: [0.2, (r) => join(0.16, [[0, bell(r, 1480, 0.025), 1]])],
  comum: [0.4, (r) => join(1.9, [[0, bell(r, note(3), 0.42), 0.8], [0.02, bell(r, note(-9), 0.5), 0.4], [0.3, bell(r, note(10), 0.3), 0.25]])],
  rara: [0.45, (r) => join(2.2, [[0, wind(r, 0.7, (p) => Math.sin(Math.PI * p ** 0.6) ** 2), 0.3], [0, choir(r, note(-9), 1.9, 0.1), 0.35],
    ...[-2, 3, 7, 10, 15].map((n, i) => [i * 0.09, bell(r, note(n), 0.4), 0.5]), [0.5, sparkle(r, 1.4, 9, 15), 0.35]])],
  epica: [0.5, (r) => join(2.7, [[0, drum(r, 0.28), 1.2], [0, choir(r, note(-21), 2.4, 0.06), 0.6], [0, choir(r, note(-14), 2.4, 0.08), 0.5], [0.12, choir(r, note(-6), 2.2, 0.12), 0.4],
    [0, wind(r, 0.9, (p) => (1 - p) ** 2), 0.4], ...[-9, -2, 3, 6, 10, 15].map((n, i) => [0.1 + i * 0.1, bell(r, note(n), 0.45), 0.4]), [0.8, sparkle(r, 1.6, 12, 12), 0.35]])],
  // Ré maior: chamada, resposta e o acorde aberto no fim.
  lendaria: [0.55, (r) => join(3.6, [[0, drum(r, 0.3), 1.1], [0.9, drum(r, 0.3), 1.1], [1.05, drum(r, 0.4), 0.8],
    [0, brass(r, note(-7), 0.26), 0.5], [0.3, brass(r, note(-7), 0.12), 0.45], [0.45, brass(r, note(-3), 0.2), 0.5], [0.68, brass(r, note(0), 0.2), 0.55],
    ...[-19, -7, -3, 0, 5].map((n, i) => [0.92, brass(r, note(n), 1.9), i === 4 ? 0.55 : 0.32]),
    [0.92, choir(r, note(-7), 2.3, 0.15), 0.4], [0.92, choir(r, note(0), 2.3, 0.15), 0.35], [1.1, sparkle(r, 2.2, 18, 17), 0.4]])],
};

fs.mkdirSync(OUT, { recursive: true });
Object.entries(SOUNDS).forEach(([id, [peak, make]], k) => {
  const x = make(randomOf(700 + k)), n = x.length, tail = Math.round(0.05 * SR);
  let top = 0;
  for (const v of x) top = Math.max(top, Math.abs(v));
  const wav = Buffer.alloc(44 + n * 2);
  wav.write("RIFF", 0); wav.writeUInt32LE(36 + n * 2, 4); wav.write("WAVEfmt ", 8); wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22); wav.writeUInt32LE(SR, 24); wav.writeUInt32LE(SR * 2, 28);
  wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write("data", 36); wav.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) wav.writeInt16LE(Math.round(x[i] / top * peak * Math.min(1, (n - i) / tail) * 32767), 44 + i * 2);
  fs.writeFileSync(path.join(OUT, `${id}.wav`), wav);
  console.log(id, (n / SR).toFixed(2) + " s");
});
