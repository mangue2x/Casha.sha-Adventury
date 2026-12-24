// As seis músicas do Bora Bora: composição e instrumentos feitos aqui, sem
// gravação nem banco de sons de ninguém. Precisa do ffmpeg para gravar em OGG.
//   node tools/audio/bares.cjs [musica ...]
//
// Melodia: "grau:tempos". Grau de 1 a 7 na escala da música; ' sobe uma oitava,
// , desce uma; # e b alteram; - é pausa. Acordes: um por compasso, A/B divide.
const { spawnSync } = require("node:child_process");
const path = require("node:path");

const SR = 44100;
const OUT = path.join(__dirname, "../../assets/audio/musica/bares");
const MAJOR = [0, 2, 4, 5, 7, 9, 11];
const MINOR = [0, 2, 3, 5, 7, 8, 10];
const NAMES = { C: 0, "C#": 1, Db: 1, D: 2, Eb: 3, E: 4, F: 5, "F#": 6, G: 7, Ab: 8, "G#": 8, A: 9, Bb: 10, B: 11 };
const SHAPES = { "": [0, 4, 7], m: [0, 3, 7], 7: [0, 4, 7, 10], m7: [0, 3, 7, 10], maj7: [0, 4, 7, 11], dim: [0, 3, 6, 9], sus: [0, 5, 7], m6: [0, 3, 7, 9] };

const SONGS = {
  saudade_de_mainha: {
    seed: 11, bpm: 74, key: "D", scale: MINOR, groove: "balada", lead: "sanfona", second: "violao", pad: 0.8,
    parts: {
      intro: { chords: "Dm Gm A7 Dm", tune: "5:1 4:.5 3:.5 2:1 1:1 1:1 4:1.5 3:.5 2:1 2:.5 3:.5 2:.5 1:.5 7#,:2 1:3 -:1" },
      a: {
        chords: "Dm C Bb A7 Dm Gm A7 Dm",
        tune: "-:1 5:1 5:.5 4:.5 3:.5 4:.5 2:2.5 -:.5 2:.5 3:.5 4:1.5 3:.5 2:.5 1:.5 6,:1 7#,:3 -:1 " +
          "-:.5 1:.5 3:.5 5:.5 1':1.5 7:.5 6:1 5:.5 4:.5 4:1 -:.5 3:.5 2:1 4:.5 3:.5 2:.5 1:.5 7#,:1 1:3 -:1",
      },
      b: {
        chords: "Gm C F Bb Gm Dm A7 Dm",
        tune: "1':1.5 7:.5 6:1 4:1 7:1.5 6:.5 5:1 4:.5 5:.5 3':2 1':1 5:1 6:3 -:.5 6:.5 " +
          "2':1.5 1':.5 7:.5 6:.5 5:.5 4:.5 5:2 3:1 1:1 2:1 3:.5 4:.5 5:.5 4:.5 3:.5 2:.5 1:3 -:1",
      },
    },
    form: ["intro", "a", "a:second", "b", "intro:second", "a", "b", "b:both", "intro:fim"],
  },
  ela_foi_embora: {
    seed: 23, bpm: 88, key: "A", scale: MINOR, groove: "bolero", lead: "guitarra", second: "sanfona", pad: 0.45,
    parts: {
      intro: { chords: "Am F G E7", tune: "1':.5 7:.5 5:.5 3:.5 5:1 -:1 1':.5 6:.5 3:.5 1:.5 3:1 -:1 7:.5 5:.5 4:.5 2:.5 4:1 5:1 7#:.5 5:.5 2:.5 5:.5 7#:1 -:1" },
      a: {
        chords: "Am Am Dm G C F E7 Am",
        tune: "5:.5 5:.5 -:.5 5:.5 6:.5 5:.5 3:1 5:1.5 3:.5 1:1 -:1 4:.5 4:.5 -:.5 4:.5 5:.5 4:.5 1:1 4:1 2:.5 7,:.5 2:1 -:1 " +
          "3:.5 3:.5 -:.5 4:.5 5:1 7:1 6:1.5 5:.5 3:1 1:1 2:.5 3:.5 2:.5 7#,:.5 5,:1 7#,:1 1:2.5 -:1.5",
      },
      b: {
        chords: "F G C Am Dm E7 Am A7",
        tune: "6:1 1':1 1':.5 7:.5 6:1 7:1 2':1 7:1 5:1 3':1.5 2':.5 1':.5 7:.5 5:1 1':3 -:1 " +
          "4':1 3':.5 2':.5 1':1 6:1 7#:1 1':.5 2':.5 7#:1 5:1 1':1.5 5:.5 3:1 5:1 5:.5 6:.5 5:.5 3#:.5 5:2",
      },
      fim: { chords: "Dm E7 Am Am", tune: "4':1 1':1 6:1 4:1 5:1 7#:1 2':1 7#:1 1':4 -:4" },
    },
    form: ["intro", "a", "a:both", "b", "a:second", "b", "intro", "a", "b:both", "fim:fim"],
  },
  ultimo_romantico: {
    seed: 37, bpm: 70, key: "F", scale: MAJOR, groove: "balada", lead: "sax", second: "piano", pad: 1.0,
    parts: {
      intro: { chords: "Fmaj7 Dm7 Gm7 C7", tune: "3:1.5 5:.5 7:2 6:1.5 5:.5 3:2 4:1.5 6:.5 2':2 1':.5 7:.5 5:1 2:2" },
      a: {
        chords: "F Am7 Bb C7 F Dm7 Gm7/C7 F",
        tune: "-:.5 5:.5 3':1.5 2':.5 1':1 7:1 5:2 -:1 -:.5 4:.5 1':1.5 7:.5 6:1 2':1.5 1':.5 7:1 5:1 " +
          "-:.5 5:.5 5':1.5 3':.5 2':1 1':1 6:2 -:.5 6:.5 6:.5 5:.5 4:1 6:1 5:.5 7:.5 1':3 -:1",
      },
      b: {
        chords: "Bb C7 Am7 Dm7 Gm7 C7 F F7",
        tune: "4':1.5 3':.5 2':1 1':1 2':1 5:2 -:1 3':1.5 2':.5 1':1 7:1 1':1 6:2 -:1 " +
          "2':1 2':.5 3':.5 4':1 2':1 5':1.5 4':.5 2':1 7:1 1':2 6:1 5:1 7b:2 5:1 -:1",
      },
    },
    form: ["intro:second", "a", "a:second", "b", "a", "intro", "b", "a:both", "intro:fim"],
  },
  coracao_parcelado: {
    // A estrofe tem doze compassos: um para cada parcela.
    seed: 41, bpm: 94, key: "G", scale: MAJOR, groove: "brega", lead: "orgao", second: "guitarra", pad: 0.5,
    parts: {
      intro: { chords: "G Em C D7", tune: "5:.5 5:.5 6:.5 5:.5 3:1 -:1 5:.5 5:.5 6:.5 5:.5 1:1 -:1 4:.5 4:.5 6:.5 1':.5 6:1 4:1 2:.5 4:.5 6:.5 5:.5 4:1 2:1" },
      a: {
        chords: "G G Em Em C C D7 D7 Bm Em Am/D7 G",
        tune: "3:.5 3:.5 -:.5 3:.5 4:.5 3:.5 2:1 3:1.5 5:.5 5:1 -:1 1':.5 1':.5 -:.5 7:.5 6:.5 5:.5 3:1 6:1.5 5:.5 3:1 -:1 " +
          "4:.5 4:.5 -:.5 4:.5 6:.5 5:.5 4:1 6:1.5 1':.5 1':1 -:1 2':.5 1':.5 7:.5 6:.5 5:1 4:1 2:1 4:1 6:1 -:1 " +
          "5:1 7:1 2':1 7:1 1':1.5 7:.5 5:1 3:1 4:.5 6:.5 1':1 7:.5 6:.5 4:1 1':2.5 -:1.5",
      },
      b: {
        chords: "C D7 G Em Am D7 G G7",
        tune: "1':1 1':.5 2':.5 1':1 6:1 2':1 2':.5 3':.5 2':1 6:1 3':1 2':.5 1':.5 7:1 5:1 5:1 7:1 3':1 -:1 " +
          "1':1 6:.5 1':.5 3':1 1':1 2':1 1':.5 7:.5 6:1 4:1 5:1 3:1 5:1 1':1 7b:1 5:1 4:1 2:1",
      },
    },
    form: ["intro", "a", "b", "intro:second", "a:second", "b:both", "intro", "a:both", "b", "intro:fim"],
  },
  gaia_interdimensional: {
    seed: 59, bpm: 82, key: "E", scale: MINOR, groove: "espacial", lead: "teremim", second: "guitarra", pad: 1.2,
    parts: {
      intro: { chords: "Em C Ab B7", tune: "5:3 6:1 5:3 3:1 4b:2 1:2 2#:2 7#,:2" },
      a: {
        chords: "Em Em Am Em C G F# B7",
        tune: "1:1 5:2 4:.5 3:.5 5:3 -:1 4:1 1':2 7:.5 6:.5 5:3 -:1 6:1.5 5:.5 3:1 1:1 7:1.5 5:.5 3:1 2:1 " +
          "2:1 4#:1 1#':1 4#:1 7#:2.5 5:.5 4#:1",
      },
      b: {
        chords: "C D Bm Em Am Ab Em B7",
        tune: "3':2 1':1 6:1 2':2 7:1 4:1 5:1.5 7:.5 2':1 7:1 1':3 -:1 4':1.5 3':.5 1':1 6:1 1':1.5 6b:.5 4b:1 1':1 7:1 5:1 3:1 1:1 2:1 4#:1 7#:1 -:1",
      },
    },
    form: ["intro", "a", "a:second", "b", "intro", "a", "b:both", "a:second", "intro:fim"],
  },
  // A de Betinho para Nair. Toca depois da missão de mesmo nome.
  musica_dela: {
    seed: 73, bpm: 78, key: "D", scale: MAJOR, groove: "toada", lead: "sanfona", second: "violao", pad: 0.7,
    parts: {
      intro: { chords: "D A7 Bm G/A7", tune: "3:1 4:.5 5:.5 1':2 7:1 6:.5 5:.5 2:2 1:1 3:.5 5:.5 6:2 5:.5 4:.5 3:.5 2:.5 2:1 -:1" },
      a: {
        chords: "D Bm G A7 D Bm G/A7 D",
        tune: "5,:.5 1:.5 2:.5 3:.5 5:1.5 3:.5 2:.5 1:.5 1:2 -:1 6,:.5 1:.5 2:.5 4:.5 6:1.5 4:.5 3:1 2:2 -:1 " +
          "5,:.5 1:.5 2:.5 3:.5 5:1.5 1':.5 7:.5 6:.5 6:2 -:1 4:.5 6:.5 5:.5 4:.5 3:.5 2:.5 7,:1 1:3 -:1",
      },
      b: {
        chords: "G A7 F#m Bm Em A7 D D7",
        tune: "1':1.5 7:.5 6:1 4:1 7:1.5 6:.5 5:1 2:1 3:.5 5:.5 7:1 5:2 6:1.5 5:.5 3:1 1:1 " +
          "2:.5 4:.5 6:1 1':1 6:1 5:1 7:1 2':1 4':1 3':1.5 1':.5 5:1 3:1 7b:1 5:1 1':1 -:1",
      },
      fim: { chords: "G A7 D D", tune: "1':1.5 7:.5 6:1 4:1 3:1 2:1 7,:1 2:1 1:4 -:4" },
    },
    form: ["intro", "a", "a:second", "b", "a:both", "intro:second", "b:both", "a", "fim:fim"],
  },
};

// --- Utilidades

function randomOf(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const hz = (midi) => 440 * 2 ** ((midi - 69) / 12);

function chordOf(name) {
  const m = /^([A-G][#b]?)(.*)$/.exec(name);
  return { root: NAMES[m[1]], shape: SHAPES[m[2]] };
}

function melody(song, text) {
  return text.trim().split(/\s+/).map((token) => {
    const [head, beats] = token.split(":");
    if (head === "-") return { midi: null, beats: +beats };
    let midi = 60 + ((NAMES[song.key] + 5) % 12) - 5 + song.scale[+head[0] - 1];
    for (const c of head.slice(1)) midi += { "'": 12, ",": -12, "#": 1, b: -1 }[c];
    return { midi, beats: +beats };
  });
}

// --- Mesa: dois canais, com um envio para a sala (reverberação)

class Mix {
  constructor(seconds, rnd) {
    const n = Math.ceil(seconds * SR);
    this.l = new Float32Array(n); this.r = new Float32Array(n); this.wet = new Float32Array(n);
    this.rnd = rnd;
  }
  add(at, sound, gain, pan = 0, send = 0.2) {
    const from = Math.max(0, Math.round(at * SR));
    const gl = gain * Math.cos((pan + 1) * Math.PI / 4), gr = gain * Math.sin((pan + 1) * Math.PI / 4);
    const n = Math.min(sound.length, this.l.length - from);
    for (let i = 0; i < n; i++) {
      const v = sound[i];
      this.l[from + i] += v * gl; this.r[from + i] += v * gr; this.wet[from + i] += v * gain * send;
    }
  }
}

function lowpass(x, cut) {
  const a = 1 - Math.exp(-2 * Math.PI * cut / SR);
  let y = 0;
  for (let i = 0; i < x.length; i++) x[i] = y += a * (x[i] - y);
  return x;
}
function highpass(x, cut) {
  const a = 1 - Math.exp(-2 * Math.PI * cut / SR);
  let y = 0;
  for (let i = 0; i < x.length; i++) { y += a * (x[i] - y); x[i] -= y; }
  return x;
}
/** Ressonância: dá o corpo da caixa do instrumento. */
function body(x, freq, q, amount) {
  const w = 2 * Math.PI * freq / SR, r = Math.exp(-w / (2 * q)), b1 = 2 * r * Math.cos(w), b2 = -r * r, g = (1 - r) * amount * 2 * Math.sin(w);
  let y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) {
    const y = g * x[i] + b1 * y1 + b2 * y2;
    y2 = y1; y1 = y; x[i] += y;
  }
  return x;
}

// --- Instrumentos. Cada um devolve o som de uma nota.

/** Corda dedilhada: ruído que dá voltas num atraso e perde brilho. */
function string(rnd, midi, seconds, { bright = 0.5, pick = 0.18, decay = 3.5 }) {
  const f = hz(midi), n = Math.ceil((seconds + 0.25) * SR), out = new Float32Array(n);
  const damp = 0.5 + bright * 0.42;
  const period = SR / f - (1 - damp), size = Math.floor(period), frac = period - size;
  const line = new Float32Array(size + 2);
  let low = 0;
  for (let i = 0; i < size + 1; i++) { low += (0.25 + bright * 0.7) * (rnd() * 2 - 1 - low); line[i] = low; }
  const comb = Math.max(1, Math.floor(size * pick)), plucked = line.slice();
  for (let i = comb; i < size + 1; i++) line[i] = plucked[i] - 0.8 * plucked[i - comb];
  const loss = 0.001 ** (1 / (f * decay)), hold = Math.floor(seconds * SR);
  let p = 0, last = 0, ap = 0, apx = 0;
  const c = (1 - frac) / (1 + frac);
  for (let i = 0; i < n; i++) {
    const v = line[p];
    const soft = damp * v + (1 - damp) * last;
    last = v;
    const y = c * soft + apx - c * ap;
    apx = soft; ap = y;
    line[p] = y * loss * (i > hold ? 0.985 : 1);
    if (++p >= size) p = 0;
    out[i] = v * Math.min(1, i / 40);
  }
  const fade = Math.min(n, Math.floor(0.06 * SR));
  for (let i = 0; i < fade; i++) out[n - 1 - i] *= i / fade;
  return out;
}

/** Toda nota dedilhada sai com o mesmo pico, senão a grave engole a aguda. */
function level(x, peak) {
  let top = 0;
  for (let i = 0; i < x.length; i++) top = Math.max(top, Math.abs(x[i]));
  for (let i = 0; i < x.length; i++) x[i] *= peak / top;
  return x;
}

/** Soma de harmônicos com envelope, vibrato e, se quiser, sopro. */
function tone(rnd, midi, seconds, o) {
  const f = hz(midi), n = Math.ceil((seconds + o.release) * SR), out = new Float32Array(n);
  const top = Math.min(o.partials.length, Math.floor(15000 / f));
  for (const cents of o.detune ?? [0]) {
    const phase = Array.from({ length: top }, () => rnd() * 6.283);
    const wob = rnd() * 6.283, base = f * 2 ** (cents / 1200) / SR;
    let turn = 0;
    const from = o.slide ? hz(o.slide) / f : 1;
    for (let i = 0; i < n; i++) {
      const t = i / SR;
      const vib = o.vibrato * Math.min(1, Math.max(0, (t - o.late) / 0.3)) * Math.sin(6.283 * o.rate * t + wob);
      const glide = from === 1 ? 1 : 1 + (from - 1) * Math.exp(-t / 0.035);
      turn += base * glide * (1 + vib);
      if (turn > 1) turn -= 1;
      let v = 0;
      // Os agudos entram depois e somem antes, como num sopro de verdade.
      const open = Math.min(1, t / (o.attack * 1.6 + 0.001));
      for (let k = 0; k < top; k++) v += o.partials[k] * (k ? open ** (k * 0.35) : 1) * SINE[((turn * (k + 1) + phase[k] / 6.283) * TABLE) & MASK];
      out[i] += v;
    }
  }
  const hold = seconds * SR, voices = (o.detune ?? [0]).length;
  let air = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    let env = Math.min(1, t / o.attack);
    env = env * env * (3 - 2 * env) * (o.sustain + (1 - o.sustain) * Math.exp(-t / o.fall));
    if (i > hold) env *= Math.max(0, 1 - (i - hold) / (o.release * SR)) ** 2;
    air += 0.35 * (rnd() * 2 - 1 - air);
    out[i] = (out[i] / Math.sqrt(voices) + air * (o.breath ?? 0)) * env;
  }
  return out;
}
const TABLE = 8192, MASK = TABLE - 1, SINE = Float32Array.from({ length: TABLE }, (_, i) => Math.sin(6.283185307 * i / TABLE));
const saw = (count, tilt) => Array.from({ length: count }, (_, k) => 1 / (k + 1) ** tilt);
/** Harmônicos com formantes: a cor fixa que diferencia sax de sanfona. */
const voiced = (midi, count, tilt, formants) => saw(count, tilt).map((a, k) => {
  const f = hz(midi) * (k + 1);
  return a * formants.reduce((s, [at, wide, gain]) => s + gain * Math.exp(-(((f - at) / wide) ** 2)), 0.28);
});

const PLAY = {
  sanfona: (r, m, s, v) => tone(r, m, s, { partials: voiced(m, 26, 0.75, [[900, 700, 0.9], [2300, 900, 0.7]]), detune: [-7, 6], attack: 0.045, fall: 0.6, sustain: 0.82, release: 0.09, vibrato: 0.0022, rate: 5.2, late: 0.25, breath: 0.03 }).map((x) => x * 0.16 * v),
  sax: (r, m, s, v, slide) => lowpass(tone(r, m - 12, s, { partials: voiced(m - 12, 30, 0.85, [[620, 380, 1.2], [1500, 600, 0.8], [2800, 700, 0.3]]), attack: 0.05, fall: 0.5, sustain: 0.8, release: 0.14, vibrato: 0.0065, rate: 5.1, late: 0.3, breath: 0.16, slide: slide && slide - 12 }), 5200).map((x) => x * 0.2 * v),
  orgao: (r, m, s, v) => tone(r, m, s, { partials: [1, 0.75, 0.55, 0.32, 0.06, 0.2, 0, 0.16], detune: [-3, 3], attack: 0.012, fall: 0.4, sustain: 0.88, release: 0.07, vibrato: 0.0035, rate: 6.2, late: 0.05, breath: 0.01 }).map((x) => x * 0.13 * v),
  teremim: (r, m, s, v, slide) => tone(r, m, s, { partials: [1, 0.3, 0.14, 0.05, 0.03], attack: 0.09, fall: 1, sustain: 0.92, release: 0.22, vibrato: 0.011, rate: 5.6, late: 0.12, breath: 0.015, slide }).map((x) => x * 0.24 * v),
  violao: (r, m, s, v) => level(body(body(string(r, m, s, { bright: 0.35 + 0.2 * v, pick: 0.28, decay: 3 }), 105, 4, 0.9), 220, 4, 0.8), 0.45 * v),
  guitarra: (r, m, s, v) => {
    const x = string(r, m, s, { bright: 0.7, pick: 0.13, decay: 4.5 });
    for (let i = 0; i < x.length; i++) x[i] = Math.tanh(x[i] * 1.8) * 0.6 * (1 + 0.12 * Math.sin(i * 6.283 * 5.4 / SR));
    return level(body(lowpass(x, 4200), 480, 2, 0.6), 0.46 * v);
  },
  piano: (r, m, s, v) => {
    // Piano elétrico: uma lâmina que bate noutra (FM) e um sininho no ataque.
    const f = hz(m), n = Math.ceil((s + 0.3) * SR), out = new Float32Array(n), long = 1.6 * (60 / m);
    for (let i = 0; i < n; i++) {
      const t = i / SR, w = 6.283185 * f * t;
      const env = Math.min(1, t / 0.004) * Math.exp(-t / long) * (t > s ? Math.max(0, 1 - (t - s) / 0.3) : 1);
      out[i] = (Math.sin(w + 1.1 * v * Math.exp(-t / 0.5) * Math.sin(w)) + 0.13 * Math.exp(-t / 0.08) * Math.sin(w * 14.02)) * env * 0.26 * v;
    }
    return out;
  },
  cordas: (r, m, s, v) => lowpass(lowpass(tone(r, m, s, { partials: saw(18, 1), detune: [-11, -4, 5, 12], attack: 0.35, fall: 1, sustain: 0.95, release: 0.5, vibrato: 0.002, rate: 4.6, late: 0.4, breath: 0.01 }), 2400), 3600).map((x) => x * 0.055 * v),
  baixo: (r, m, s, v) => {
    const x = string(r, m, s, { bright: 0.18, pick: 0.32, decay: 2.2 }), f = hz(m);
    for (let i = 0; i < x.length; i++) {
      const t = i / SR;
      x[i] = Math.tanh(x[i] * 1.2 + 0.55 * Math.sin(6.283185 * f * t) * Math.min(1, t / 0.008) * Math.exp(-t / 0.9) * (t > s ? Math.max(0, 1 - (t - s) / 0.12) : 1));
    }
    return lowpass(x, 1500).map((y) => y * 0.62 * v);
  },
};

function hit(rnd, seconds, make) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  for (let i = 0; i < out.length; i++) out[i] = make(i / SR, rnd() * 2 - 1);
  const fade = 200;
  for (let i = 0; i < fade; i++) out[out.length - 1 - i] *= i / fade;
  return out;
}
function drumsOf(rnd) {
  const skin = (f, drop, len, slap) => hit(rnd, len * 4, (t, n) =>
    Math.sin(6.283 * (f * t + drop * 0.03 * (1 - Math.exp(-t / 0.03)))) * Math.exp(-t / len) + n * slap * Math.exp(-t / 0.006));
  return {
    bumbo: lowpass(skin(48, 70, 0.13, 0.25), 2600),
    caixa: highpass(hit(rnd, 0.3, (t, n) => 0.5 * Math.sin(6.283 * 188 * t) * Math.exp(-t / 0.05) + 0.55 * n * Math.exp(-t / 0.075)), 140),
    aro: body(hit(rnd, 0.12, (t, n) => (Math.sin(6.283 * 1650 * t) * 0.6 + Math.sin(6.283 * 480 * t) * 0.5 + n * 0.3) * Math.exp(-t / 0.012)), 900, 4, 0.5),
    chimbal: highpass(highpass(hit(rnd, 0.07, (t, n) => n * Math.exp(-t / 0.016)), 6500), 5000),
    aberto: highpass(highpass(hit(rnd, 0.35, (t, n) => n * Math.exp(-t / 0.1)), 6500), 5000),
    maraca: highpass(hit(rnd, 0.1, (t, n) => n * Math.min(1, t / 0.012) * Math.exp(-t / 0.022)), 4200),
    conga: skin(196, 26, 0.12, 0.3), congao: skin(142, 20, 0.17, 0.2), tapa: highpass(skin(300, 30, 0.035, 0.9), 200),
    triangulo: hit(rnd, 1.1, (t) => (Math.sin(6.283 * 4120 * t) + 0.7 * Math.sin(6.283 * 6730 * t) + 0.4 * Math.sin(6.283 * 9410 * t)) * 0.3 * Math.exp(-t / 0.28)),
    prato: highpass(hit(rnd, 2.4, (t, n) => n * Math.exp(-t / 0.6)), 4500),
  };
}

// Batidas de um compasso: instrumento, tempo (0 a 4), força, lado.
const GROOVES = {
  toada: [["bumbo", 0, 0.8], ["bumbo", 1.5, 0.5], ["bumbo", 2, 0.6], ["aro", 3, 0.35], ["congao", 1.5, 0.25, -0.3], ["conga", 3.5, 0.25, -0.35],
    ...[0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5].map((t) => ["triangulo", t, t % 1 ? 0.12 : 0.05, 0.4]), ...[1, 3].map((t) => ["maraca", t, 0.25, 0.3])],
  balada: [["bumbo", 0, 0.9], ["bumbo", 1.5, 0.5], ["bumbo", 2, 0.75], ["aro", 1, 0.55], ["aro", 3, 0.6],
    ...[0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5].map((t) => ["chimbal", t, t % 1 ? 0.22 : 0.32, 0.3]), ["conga", 2.5, 0.3, -0.35], ["congao", 3.5, 0.32, -0.3]],
  bolero: [["bumbo", 0, 0.75], ["bumbo", 2.5, 0.5], ["aro", 2, 0.4],
    ...[0, 0.5, 0.75, 1, 1.5, 2, 2.5, 3, 3.5].map((t) => ["maraca", t, t % 1 ? 0.35 : 0.55, 0.4]),
    ["tapa", 0.5, 0.3, -0.4], ["conga", 1, 0.35, -0.4], ["conga", 1.5, 0.25, -0.4], ["tapa", 2, 0.3, -0.4], ["congao", 3, 0.5, -0.35], ["congao", 3.5, 0.45, -0.35]],
  brega: [["bumbo", 0, 0.95], ["bumbo", 1.5, 0.6], ["bumbo", 2, 0.85], ["bumbo", 3.5, 0.4], ["caixa", 1, 0.5], ["caixa", 3, 0.55],
    ...[0, 0.5, 1, 1.5, 2, 2.5, 3].map((t) => ["chimbal", t, t % 1 ? 0.4 : 0.28, 0.3]), ["aberto", 3.5, 0.2, 0.3],
    ["conga", 0.75, 0.25, -0.4], ["conga", 1.75, 0.3, -0.4], ["congao", 2.75, 0.35, -0.35], ["triangulo", 0.5, 0.1, 0.5], ["triangulo", 2.5, 0.1, 0.5]],
  espacial: [["bumbo", 0, 0.85], ["bumbo", 2.5, 0.5], ["caixa", 2, 0.35], ["triangulo", 3, 0.16, 0.6],
    ...[0.5, 1, 1.5, 2, 2.5, 3, 3.5].map((t) => ["maraca", t, 0.3, t % 1 ? 0.5 : -0.5]), ["congao", 1.5, 0.35, -0.4], ["conga", 3.25, 0.28, 0.35], ["conga", 3.5, 0.33, 0.35]],
};
const BASS = {
  toada: [[0, 0, 1.4], [1.5, 7, 0.45], [2, 0, 0.9], [3, 7, 0.9]],
  balada: [[0, 0, 1.4], [1.5, 0, 0.45], [2, 7, 1.4], [3.5, 7, 0.4]],
  bolero: [[0, 0, 1.4], [2, 7, 0.9], [3, 12, 0.9]],
  brega: [[0, 0, 0.9], [1.5, 0, 0.4], [2, 7, 0.9], [3, 12, 0.45], [3.5, 7, 0.4]],
  espacial: [[0, 0, 2.2], [2.5, 7, 0.45], [3, 0, 0.9]],
};

/** Notas do acorde perto do meio do teclado, para a mão andar pouco. */
function voicing(chord, center) {
  return chord.shape.map((s) => {
    let m = chord.root + s;
    while (m < center - 6) m += 12;
    return m;
  }).sort((a, b) => a - b);
}

// --- Montagem

function render(song) {
  const rnd = randomOf(song.seed), beat = 60 / song.bpm;
  const bars = song.form.reduce((s, id) => s + song.parts[id.split(":")[0]].chords.split(" ").length, 0);
  const mix = new Mix(bars * 4 * beat + 3.5, rnd), drums = drumsOf(rnd);
  const human = (at, ms = 7) => at + (rnd() - 0.5) * 0.002 * ms;
  const push = (name, at, midi, seconds, vel, gain, pan, send, slide) => mix.add(at, PLAY[name](rnd, midi, seconds, vel, slide), gain, pan, send);
  let bar = 0;
  song.form.forEach((entry, index) => {
    const [id, mode] = entry.split(":"), part = song.parts[id], chords = part.chords.split(" "), start = bar * 4 * beat;
    const first = index === 0, last = mode === "fim";
    chords.forEach((name, b) => {
      const t0 = start + b * 4 * beat, halves = name.split("/").map(chordOf), span = 4 / halves.length;
      const closing = last && b === chords.length - 1;
      halves.forEach((chord, h) => {
        const at = t0 + h * span * beat;
        for (const m of voicing(chord, 60)) push("cordas", human(at), m, span * beat * 0.98, 1, song.pad * (id === "b" ? 1.15 : 0.85), (m % 5) / 5 - 0.4, 0.45);
        // Acompanhamento: arpejo de violão, e o teclado marca o contratempo.
        const notes = voicing(chord, 57), arp = [0, 1, 2, 1, 3, 2, 1, 2];
        if (!closing) for (let i = 0; i < span * 2; i++) {
          const m = notes[arp[i] % notes.length] + (arp[i] >= notes.length ? 12 : 0);
          push("violao", human(at + i * beat / 2), m, beat * 0.9, 0.55 + 0.25 * (i % 4 === 0) + rnd() * 0.12, 0.42, -0.45, 0.2);
        }
        if (id === "b" || song.groove === "brega") for (const t of span === 4 ? [1, 2.5, 3] : [1])
          for (const m of notes) push("piano", human(at + t * beat), m + 12, beat * 0.45, 0.5, 0.3, 0.4, 0.25);
        if (closing) for (const [i, m] of [...notes, notes[0] + 12].entries()) push("violao", at + i * 0.07, m, 3.2, 0.8, 0.5, -0.3, 0.35);
        const low = 28 + ((chord.root - 28 % 12 + 24) % 12);
        const line = closing ? [[0, 0, 3.6]] : BASS[song.groove].filter(([t]) => t < span);
        for (const [t, step, long] of line) {
          const up = step === 7 && chord.shape[2] === 6 ? 6 : step;
          push("baixo", human(at + t * beat, 4), low + up, long * beat, 0.85 + rnd() * 0.12, 0.62, 0, 0.04);
        }
      });
      if (closing) { mix.add(t0, drums.bumbo, 0.6, 0, 0.1); mix.add(t0, drums.prato, 0.1, 0.2, 0.4); return; }
      if (first && b < 2) return;  // a música começa sozinha e a cozinha entra depois
      const fill = b === chords.length - 1 && !first;
      for (const [name2, t, vel, pan = 0] of GROOVES[song.groove]) {
        if (fill && t >= 3 && name2 !== "bumbo") continue;
        mix.add(human(t0 + t * beat, name2 === "bumbo" ? 3 : 8), drums[name2], vel * (0.88 + rnd() * 0.2) * 0.5, pan, name2 === "bumbo" ? 0.03 : 0.16);
      }
      if (fill) [["conga", 3], ["conga", 3.25], ["congao", 3.5], ["congao", 3.75]].forEach(([d, t], i) => mix.add(human(t0 + t * beat), drums[d], 0.2 + i * 0.05, -0.3 + i * 0.2, 0.2));
      if (b === 0 && id === "b") mix.add(t0, drums.prato, 0.13, 0.25, 0.3);
    });
    // A voz da frente, e a segunda que responde uma terça abaixo.
    let at = start, before = null;
    const wanted = chords.length * 4, tune = melody(song, part.tune), sum = tune.reduce((s, x) => s + x.beats, 0);
    if (Math.abs(sum - wanted) > 0.001) throw new Error(`${id}: a melodia tem ${sum} tempos e a harmonia, ${wanted}`);
    for (const note of tune) {
      if (note.midi !== null) {
        const long = note.beats * beat, strong = ((at - start) / beat) % 2 < 0.01, vel = (strong ? 0.95 : 0.82) + rnd() * 0.08;
        const lead = mode === "second" ? song.second : song.lead, sung = human(at + 0.012, 9);
        const slide = before !== null && Math.abs(before - note.midi) <= 4 && rnd() < 0.6 ? before : undefined;
        push(lead, sung, note.midi + (LIFT[lead] ?? 0), long * 0.93, vel, LEAD[lead], 0.08, 0.34, slide && slide + (LIFT[lead] ?? 0));
        if (mode === "both" && note.beats >= 0.5) push(song.second, human(at + 0.02, 9), third(song, note.midi) + (LIFT[song.second] ?? 0), long * 0.88, vel * 0.8, LEAD[song.second] * 0.6, -0.35, 0.36);
        before = note.midi;
      } else before = null;
      at += note.beats * beat;
    }
    bar += chords.length;
  });
  return room(mix);
}
const LIFT = { sanfona: 0, sax: 0, orgao: 12, teremim: 0, violao: 0, guitarra: 12, piano: 0 };
const LEAD = { sanfona: 0.82, sax: 0.8, orgao: 0.95, teremim: 0.76, violao: 1.9, guitarra: 1.15, piano: 1.05 };

/** A nota da escala duas casas abaixo. */
function third(song, midi) {
  const tonic = NAMES[song.key];
  let m = midi - 1, seen = 0;
  while (seen < 2) { if (song.scale.includes((((m - tonic) % 12) + 12) % 12)) seen++; m--; }
  return m + 1;
}

/** Sala pequena de bar: oito ecos que se perdem, dois filtros que espalham. */
function room(mix) {
  const n = mix.l.length, src = highpass(mix.wet, 180);
  [[mix.l, 0], [mix.r, 23]].forEach(([out, spread]) => {
    const wet = new Float32Array(n);
    for (const size of [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]) {
      const line = new Float32Array(size + spread);
      let p = 0, low = 0;
      for (let i = 0; i < n; i++) {
        const v = line[p];
        low = v * 0.72 + low * 0.28;
        line[p] = src[i] * 0.05 + low * 0.83;
        if (++p >= line.length) p = 0;
        wet[i] += v;
      }
    }
    for (const size of [556, 441, 341, 225]) {
      const line = new Float32Array(size + spread);
      let p = 0;
      for (let i = 0; i < n; i++) {
        const v = line[p], x = wet[i];
        line[p] = x + v * 0.5; wet[i] = v - x;
        if (++p >= line.length) p = 0;
      }
    }
    for (let i = 0; i < n; i++) out[i] += wet[i] * 1.1;
  });
  return mix;
}

function save(id, mix) {
  const n = mix.l.length, data = Buffer.alloc(n * 8);
  highpass(mix.l, 32); highpass(mix.r, 32);
  let peak = 0;
  for (let i = 0; i < n; i++) peak = Math.max(peak, Math.abs(mix.l[i]), Math.abs(mix.r[i]));
  const fade = SR * 1.5;
  for (let i = 0; i < n; i++) {
    const g = Math.min(1, (n - i) / fade) / peak;
    data.writeFloatLE(mix.l[i] * g, i * 8); data.writeFloatLE(mix.r[i] * g, i * 8 + 4);
  }
  // Compressor leve e volume igual entre as faixas.
  const done = spawnSync("ffmpeg", ["-y", "-v", "error", "-f", "f32le", "-ar", String(SR), "-ac", "2", "-i", "-",
    "-af", "acompressor=threshold=0.18:ratio=2.2:attack=18:release=220:makeup=1.6,loudnorm=I=-18:TP=-1.5:LRA=9", "-ar", String(SR),
    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "2", path.join(OUT, `${id}.ogg`)], { input: data, maxBuffer: 1 << 28 });
  if (done.status !== 0) throw new Error(String(done.stderr));
  console.log(id, `${Math.floor(n / SR / 60)}:${String(Math.round(n / SR) % 60).padStart(2, "0")}`);
}

if (require.main === module) {
  require("node:fs").mkdirSync(OUT, { recursive: true });
  const wanted = process.argv.slice(2);
  for (const id of wanted.length ? wanted : Object.keys(SONGS)) save(id, render(SONGS[id]));
} else module.exports = { Mix, body, chordOf, highpass, hit, lowpass, melody, room, voicing, PLAY, LEAD, LIFT, SONGS, drumsOf, randomOf, render, hz, SR };
