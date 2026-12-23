// O som da mata pingando atrás do salão de Igarasselva: 24 segundos que dão a
// volta sem emenda. Precisa do ffmpeg.
//   node tools/audio/mata.cjs
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const SR = 44100, N = SR * 24, OUT = path.join(__dirname, "../../assets/audio/ambiente");
let seed = 91;
const rnd = () => {
  seed = (seed + 0x6d2b79f5) >>> 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const mix = [new Float32Array(N), new Float32Array(N)];

// Folhagem: ruído suave que respira. O fim se mistura ao começo.
const blend = SR * 2;
for (const side of mix) {
  let low = 0, high = 0;
  const raw = new Float32Array(N + blend);
  for (let i = 0; i < raw.length; i++) {
    low += 0.16 * (rnd() * 2 - 1 - low);
    high += 0.02 * (low - high);
    raw[i] = (low - high) * (0.1 + 0.03 * Math.sin((i / N) * 2 * Math.PI * 3));
  }
  for (let i = 0; i < N; i++) {
    const t = i / blend;
    side[i] = i < blend ? raw[i] * Math.sqrt(t) + raw[N + i] * Math.sqrt(1 - t) : raw[i];
  }
}

function drop(at, freq, gain, pan, long) {
  for (let i = 0; i < long * SR * 6; i++) {
    const t = i / SR, v = gain * Math.sin(2 * Math.PI * freq * (t + 0.012 * (1 - Math.exp(-t / 0.02)))) * Math.exp(-t / long) * Math.min(1, t / 0.002);
    const p = (at + i) % N;
    mix[0][p] += v * Math.cos((pan * Math.PI) / 2);
    mix[1][p] += v * Math.sin((pan * Math.PI) / 2);
  }
}
for (let i = 0; i < 420; i++) drop(Math.floor(rnd() * N), 900 + rnd() * 2600, 0.008 + rnd() ** 4 * 0.05, rnd(), 0.008 + rnd() * 0.02);
// Uma goteira de verdade dentro do salão, num balde, e um sapo que responde longe.
for (let i = 0; i < 9; i++) drop(Math.floor((i + rnd() * 0.3) * (N / 9)), 620 + rnd() * 90, 0.09, 0.7, 0.05);
for (const start of [5.2, 13.6, 19.1]) for (let k = 0; k < 5; k++) drop(Math.floor((start + k * 0.17) * SR), 340 + (k % 2) * 45, 0.022, 0.2, 0.035);

const data = Buffer.alloc(N * 8);
for (let i = 0; i < N; i++) { data.writeFloatLE(mix[0][i], i * 8); data.writeFloatLE(mix[1][i], i * 8 + 4); }
fs.mkdirSync(OUT, { recursive: true });
const done = spawnSync("ffmpeg", ["-y", "-v", "error", "-f", "f32le", "-ar", String(SR), "-ac", "2", "-i", "-", "-af", "volume=2.2",
  "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "1", path.join(OUT, "mata_pingando.ogg")], { input: data });
if (done.status !== 0) throw new Error(String(done.stderr));
