// "Bom Dia, Meu Patrão", o forró da banda da praça: composição e instrumentos
// feitos aqui, sem gravação nem banco de sons de ninguém. Precisa do ffmpeg.
//   node tools/audio/praca.cjs
//
// Sai em duas versões do mesmo tamanho: a do trio completo e a sem fole, só com
// zabumba e triângulo. As duas repetem sem emenda. A escrita é a de bares.cjs;
// aqui cada compasso tem quatro tempos, que são as oito batidas do baião.
const { spawnSync } = require("node:child_process");
const path = require("node:path");
const { PLAY, Mix, SR, chordOf, drumsOf, hit, highpass, hz, lowpass, melody, randomOf, room, voicing } = require("./bares.cjs");

const OUT = path.join(__dirname, "../../assets/audio/musica/praca");
const SONG = {
  seed: 71, bpm: 184, key: "G", scale: [0, 2, 4, 5, 7, 9, 10],  // o sétimo grau baixo é o sotaque
  parts: {
    intro: { chords: "G F G G", tune: "1':.5 1':.5 1':.5 7:.5 5:1 3:1 7:.5 7:.5 7:.5 6:.5 4:1 2:1 1:.5 2:.5 3:.5 4:.5 5:.5 6:.5 7:1 5:3 -:1" },
    a: {
      chords: "G G F G G C F G",
      tune: "1:.5 3:.5 5:1 5:.5 6:.5 5:1 7:1 6:.5 5:.5 3:1 5:1 4:.5 6:.5 1':1 7:.5 6:.5 4:1 5:3 -:1 " +
        "1:.5 3:.5 5:1 5:.5 6:.5 5:1 1':1 7:.5 6:.5 4:1 6:1 7:.5 6:.5 4:.5 2:.5 4:1 7,:1 1:3 -:1",
    },
    b: {
      chords: "C G F G C G Dm G",
      tune: "1':.5 1':.5 1':1 6:.5 1':.5 6:1 5:.5 5:.5 7:1 5:1 3:1 4:.5 4:.5 6:1 1':.5 7:.5 6:1 5:2 3:1 5:1 " +
        "3':.5 2':.5 1':1 6:1 1':1 2':.5 1':.5 7:1 5:1 3:1 2:.5 4:.5 6:1 7:.5 6:.5 4:1 1:3 -:1",
    },
    // Os dois da cozinha conversam e a sanfona só responde.
    pausa: { chords: "G G G G", tune: "-:8 1':.5 7:.5 5:.5 3:.5 1:1 -:1 -:4" },
  },
  form: ["intro", "a", "a:terca", "b", "a:terca", "pausa", "b:terca", "a", "intro:terca", "b", "a:terca", "pausa"],
};

/** Triângulo preso na mão (seco) e solto (canta). */
function triangleOf(rnd) {
  const ring = (long, gain) => hit(rnd, long * 4, (t) => gain * Math.exp(-t / long) *
    (Math.sin(6.283 * 3950 * t) + 0.75 * Math.sin(6.283 * 6410 * t) + 0.5 * Math.sin(6.283 * 8870 * t) + 0.3 * Math.sin(6.283 * 11300 * t)));
  return { preso: ring(0.018, 0.3), solto: ring(0.17, 0.34) };
}

/** Zabumba: a maceta no couro de cima e o bacalhau, a varinha, no de baixo. */
function zabumbaOf(rnd) {
  const skin = (f, drop, long, slap) => hit(rnd, long * 5, (t, n) =>
    Math.sin(6.283 * (f * t + drop * 0.035 * (1 - Math.exp(-t / 0.035)))) * Math.exp(-t / long) + n * slap * Math.exp(-t / 0.004));
  return {
    solta: lowpass(skin(62, 48, 0.2, 0.3), 1800), presa: lowpass(skin(74, 40, 0.07, 0.3), 1800),
    bacalhau: highpass(hit(rnd, 0.12, (t, n) => (0.8 * n + 0.4 * Math.sin(6.283 * 410 * t)) * Math.exp(-t / 0.014)), 350),
  };
}

function third(midi) {
  const tonic = 7;
  let m = midi - 1, seen = 0;
  while (seen < 2) { if (SONG.scale.includes((((m - tonic) % 12) + 12) % 12)) seen++; m--; }
  return m + 1;
}

function render(withSanfona) {
  const rnd = randomOf(SONG.seed), beat = 60 / SONG.bpm;
  const bars = SONG.form.reduce((s, id) => s + SONG.parts[id.split(":")[0]].chords.split(" ").length, 0);
  const total = Math.round(bars * 4 * beat * SR), mix = new Mix(total / SR + 3, rnd);
  const tri = triangleOf(rnd), zab = zabumbaOf(rnd), swing = 0.045 * beat;
  const human = (at, ms = 6) => Math.max(0, at + (rnd() - 0.5) * 0.002 * ms);
  let bar = 0;
  for (const entry of SONG.form) {
    const [id, mode] = entry.split(":"), part = SONG.parts[id], chords = part.chords.split(" "), start = bar * 4 * beat;
    chords.forEach((name, b) => {
      const t0 = start + b * 4 * beat, closing = b === chords.length - 1, talk = id === "pausa";
      for (let i = 0; i < 8; i++) {
        const open = i % 4 === 2;
        mix.add(human(t0 + i * beat / 2 + (i % 2 ? swing : 0), 4), open ? tri.solto : tri.preso, (open ? 0.42 : 0.24) * (0.85 + rnd() * 0.25), 0.4, 0.12);
      }
      const beats = talk && b % 2 ? [["solta", 0, 0.9], ["presa", 1, 0.6], ["presa", 1.5, 0.75], ["solta", 2.5, 0.9], ["bacalhau", 0.5, 0.4], ["bacalhau", 2, 0.5], ["bacalhau", 3, 0.45], ["bacalhau", 3.5, 0.55]]
        : [["solta", 0, 1], ["presa", 1.5, 0.75], ["bacalhau", 1, 0.32], ["bacalhau", 2, 0.5], ["bacalhau", 3, 0.36], ...(closing ? [["presa", 3, 0.6], ["presa", 3.5, 0.7]] : [["bacalhau", 3.5, 0.25]])];
      for (const [what, t, vel] of beats) mix.add(human(t0 + t * beat, 4), zab[what], vel * (0.9 + rnd() * 0.18) * 0.8, -0.25, what === "bacalhau" ? 0.14 : 0.05);
      if (!withSanfona || talk) return;
      // Mão esquerda da sanfona: baixo no chão e acorde no contratempo.
      const chord = chordOf(name), low = 36 + ((chord.root - 36 % 12 + 24) % 12);
      for (const [t, step] of [[0, 0], [1.5, 7], [2, 0]]) mix.add(human(t0 + t * beat), PLAY.sanfona(rnd, low + step, beat * 0.45, 0.8), 0.6, -0.05, 0.1);
      for (const t of [1, 3]) for (const m of voicing(chord, 57)) mix.add(human(t0 + t * beat), PLAY.sanfona(rnd, m, beat * 0.32, 0.6), 0.28, -0.1, 0.16);
    });
    let at = start;
    const tune = melody(SONG, part.tune), sum = tune.reduce((s, x) => s + x.beats, 0);
    if (Math.abs(sum - chords.length * 4) > 0.001) throw new Error(`${id}: ${sum} tempos para ${chords.length * 4}`);
    for (const note of tune) {
      if (withSanfona && note.midi !== null) {
        const vel = 0.85 + rnd() * 0.12, long = note.beats * beat * 0.88;
        mix.add(human(at), PLAY.sanfona(rnd, note.midi, long, vel), 0.9, 0.08, 0.24);
        if (mode === "terca") mix.add(human(at, 8), PLAY.sanfona(rnd, third(note.midi), long, vel * 0.8), 0.6, 0.02, 0.24);
      }
      at += note.beats * beat;
    }
    bar += chords.length;
  }
  room(mix);
  // O que sobra depois do último compasso cai no começo: a volta não tem emenda.
  for (const side of [mix.l, mix.r]) for (let i = total; i < side.length; i++) side[i - total] += side[i];
  return [mix.l.subarray(0, total), mix.r.subarray(0, total)];
}

function save(id, [l, r], peakOf) {
  const data = Buffer.alloc(l.length * 8);
  let peak = 0;
  for (const side of peakOf) for (const v of side) peak = Math.max(peak, Math.abs(v));
  // Curva suave no lugar do compressor: não depende do que veio antes, então
  // o fim continua encaixando no começo.
  const shape = (v) => Math.tanh(v / peak * 1.1) * 0.6;
  for (let i = 0; i < l.length; i++) { data.writeFloatLE(shape(l[i]), i * 8); data.writeFloatLE(shape(r[i]), i * 8 + 4); }
  const done = spawnSync("ffmpeg", ["-y", "-v", "error", "-f", "f32le", "-ar", String(SR), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact",
    "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "2", path.join(OUT, `${id}.ogg`)], { input: data, maxBuffer: 1 << 28 });
  if (done.status !== 0) throw new Error(String(done.stderr));
  console.log(id, (l.length / SR).toFixed(1) + " s");
}

require("node:fs").mkdirSync(OUT, { recursive: true });
const full = render(true);
save("bom_dia_patrao", full, full);
save("bom_dia_sem_fole", render(false), full);  // mesmo volume da versão completa
