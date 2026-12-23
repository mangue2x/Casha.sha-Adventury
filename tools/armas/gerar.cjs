// Arte provisória das armas novas (v0.13), desenhada em texto.
// Uso, na raiz do projeto: node tools/armas/gerar.cjs
// Gera mao/ (16x16), ataque/ (12 quadros de 32x32, cabo em 10,16) e projeteis/.
const zlib = require("zlib"), fs = require("fs");
const DIR = "assets/weapons/";
const COLORS = {
  O: "191523", G: "ffd064", o: "db8141", b: "7a4a2c", W: "effaff", S: "aebed5", s: "747f9f", d: "41445f",
  c: "1ab8c7", C: "8ffdf2", r: "d63a3a", R: "962a34", p: "6a3fb0", P: "c79aff", g: "4a8a4a", y: "e8c98a", k: "f27a9a",
};
// O desenho aponta para a direita; o contorno sai sozinho. `mid` é a linha da mão.
const WEAPONS = {
  adaga: { mid: 2, move: "corte", art: ["..G", "..GWWWW", "bbGSSSSS", "..Gssss", "..G"] },
  machado: { mid: 3, move: "corte", art: ["........WWS", ".......WWSS", ".......WSS", "bbobbobbSb", ".......WSS", ".......WWSS", "........WWS"] },
  lanca: { mid: 1, move: "estocada", art: ["..........WWS", "bobbobbobGSSWW", "..........ssS"] },
  manopla: { mid: 3, move: "estocada", art: ["...rrrr", "..rkkrrr", "oorrrrrGW", "oGrrrrrGW", "ooRRRRRGW", "..RRRRR"] },
  cimitarra: { mid: 3, move: "corte", art: ["..........W", "........WWS", "..G..WWWSS", "bbGWWSSSs", "..Gssss"] },
  arco: { mid: 5, move: "tiro", art: ["..Soo", "..S.oo", "..S..oo", "..S...o", "..S...ob", "SbbbbbbbbbW", "..S...ob", "..S...o", "..S..oo", "..S.oo", "..Soo"] },
  cajado: { mid: 2, move: "magia", art: [".........CC", "........GCWc", "bobbobbbGCCc", "........Gccc", ".........cc"] },
  grimorio: { mid: 4, move: "magia", art: ["..pppppp", ".pPppppGy", ".ppGGppyy", ".pGppGpyy", ".pGppGpyy", ".ppGGppyy", ".pPppppGy", "..pppppp"] },
  catalisador: { mid: 3, move: "magia", art: ["......GG", ".....kCCk", "....GkCWkG", "ooooGkkkkG", "....GkrkkG", ".....krrk", "......GG"] },
  chinelo: { mid: 2, move: "corte", art: ["..ccccccccc", ".cCrrCCCCCCc", ".cCCrrCCCCCc", ".cCrrCCCCCCc", "..ccccccccc"] },
  colher: { mid: 2, move: "corte", art: [".........SSS", "........SWWSS", "SsSsSsSsSWSSS", "........SSSss", ".........sss"] },
  peixe: { mid: 3, move: "corte", art: ["c....cccc", "cc..cCCCCc", ".cccCCCCOCc", "..ccCCCCCCk", ".cccWWWWWc", "cc..cWWWc", "c....ccc"] },
  panela: { mid: 4, move: "corte", art: ["......dddd", ".....dssssd", "....dssssssd", "....dsSssssd", "bbbbdsSssssd", "....dssssssd", "....dssssssd", ".....dssssd", "......dddd"] },
  vassoura: { mid: 3, move: "estocada", art: [".........yyyy", "........yGyGy", "........ryyyyy", "bobbobbbrGyGyG", "........ryyyyy", "........yGyGy", ".........yyyy"] },
  cajado_estagiario: { mid: 2, move: "magia", art: [".........rr", "......yyyrWr", "gGgGgGgGyrrr", "......yyyRRr", ".........RR"] },
};
// Tiros reaproveitados, com os canais de cor trocados: [origem, ordem].
const SHOTS = { arco: ["besta", [0, 1, 2]], cajado: ["varinha", [1, 0, 2]], grimorio: ["varinha", [0, 1, 2]],
  catalisador: ["varinha", [2, 1, 0]], cajado_estagiario: ["varinha", [2, 0, 1]] };
const ANGLES = [0, -30, -70, -95, -50, 0, 42, 60, 52, 32, 12, 0];
const THRUST = [0, -1, -2, -2, 1, 5, 4, 2, 1, 0, 0, 0];

function image(w, h) { return { w, h, px: Buffer.alloc(w * h * 4) }; }
function get(im, x, y) {
  return x < 0 || y < 0 || x >= im.w || y >= im.h || !im.px[(y * im.w + x) * 4 + 3] ? null : im.px.subarray((y * im.w + x) * 4, (y * im.w + x) * 4 + 4);
}
function put(im, x, y, rgba) { if (x >= 0 && y >= 0 && x < im.w && y < im.h) im.px.set(rgba, (y * im.w + x) * 4); }
function rgba(hex, a = 255) { return [...Buffer.from(hex, "hex"), a]; }

function held(def) {
  const im = image(16, 16);
  def.art.forEach((row, y) => [...row].forEach((ch, x) => { if (ch !== ".") put(im, x + 1, y + 7 - def.mid, rgba(COLORS[ch])); }));
  const edge = [];
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++)
    if (!get(im, x, y) && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => get(im, x + dx, y + dy))) edge.push([x, y]);
  edge.forEach(([x, y]) => put(im, x, y, rgba(COLORS.O)));
  return im;
}

function attack(def, base) {
  const out = image(384, 32);
  let tip = 0;
  for (let i = 0; i < base.px.length; i += 4) if (base.px[i + 3]) tip = Math.max(tip, (i / 4) % 16);
  for (let f = 0; f < 12; f++) {
    const turn = def.move === "corte" ? ANGLES[f] * Math.PI / 180 : 0;
    const shift = def.move === "estocada" ? THRUST[f] : def.move !== "corte" && f === 5 ? -1 : 0;
    const set = (x, y, color) => { if (x >= 0 && x < 32) put(out, f * 32 + x, y, color); };
    if (def.move === "corte" && f >= 4 && f <= 8) {
      const to = turn, from = f === 4 ? -1.9 : ANGLES[Math.max(3, f - 2)] * Math.PI / 180;
      for (let a = from; a <= to; a += 0.04) for (let r = tip - 1; r <= tip + 1; r++)
        set(Math.round(10 + Math.cos(a) * r), Math.round(16 + Math.sin(a) * r), rgba(a > to - 0.6 && f < 8 ? COLORS.W : COLORS.s));
    }
    // Rotação ao contrário: cada ponto do quadro busca a cor no desenho parado.
    for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) {
      const dx = x - 10 - shift, dy = y - 16;
      const sx = Math.round(dx * Math.cos(turn) + dy * Math.sin(turn)) + 2, sy = Math.round(-dx * Math.sin(turn) + dy * Math.cos(turn)) + 7;
      const c = get(base, sx, sy);
      if (c) set(x, y, c);
    }
    if (def.move === "estocada" && (f === 5 || f === 6)) for (const y of [13, 19]) for (let x = 12; x < 24; x++) set(x, y, rgba(COLORS.C));
    if ((def.move === "tiro" || def.move === "magia") && f >= 4 && f <= 6) {
      const glow = rgba(def.move === "tiro" ? COLORS.S : COLORS.P), reach = f - 3;
      for (let r = 1; r <= reach * 2; r++) for (const [dx, dy] of [[1, 0], [0, 1], [0, -1], [0.7, 0.7], [0.7, -0.7]])
        set(Math.round(10 + tip + dx * r), Math.round(16 + dy * r), r < reach ? rgba(COLORS.W) : glow);
    }
  }
  return out;
}

const TABLE = [...Array(256)].map((_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
function crc(b) { let c = ~0; for (const v of b) c = TABLE[(c ^ v) & 255] ^ (c >>> 8); return (~c) >>> 0; }
function chunk(type, data) {
  const size = Buffer.alloc(4), sum = Buffer.alloc(4), body = Buffer.concat([Buffer.from(type, "latin1"), data]);
  size.writeUInt32BE(data.length); sum.writeUInt32BE(crc(body));
  return Buffer.concat([size, body, sum]);
}
function save(file, im) {
  const raw = Buffer.alloc(im.h * (im.w * 4 + 1)), head = Buffer.alloc(13);
  for (let y = 0; y < im.h; y++) im.px.copy(raw, y * (im.w * 4 + 1) + 1, y * im.w * 4, (y + 1) * im.w * 4);
  head.writeUInt32BE(im.w); head.writeUInt32BE(im.h, 4); head[8] = 8; head[9] = 6;
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]));
}
// Só lê PNG RGBA de 8 bits, como os que já estão no projeto.
function load(file) {
  const b = fs.readFileSync(file), im = image(b.readUInt32BE(16), b.readUInt32BE(20)), parts = [];
  if (b[24] !== 8 || b[25] !== 6) throw new Error(file + " não é RGBA de 8 bits");
  for (let p = 8; p < b.length; p += 12 + b.readUInt32BE(p)) if (b.toString("latin1", p + 4, p + 8) === "IDAT") parts.push(b.subarray(p + 8, p + 8 + b.readUInt32BE(p)));
  const raw = zlib.inflateSync(Buffer.concat(parts)), line = im.w * 4;
  for (let y = 0; y < im.h; y++) for (let x = 0; x < line; x++) {
    const left = x > 3 ? im.px[y * line + x - 4] : 0, up = y ? im.px[(y - 1) * line + x] : 0, corner = x > 3 && y ? im.px[(y - 1) * line + x - 4] : 0;
    const guess = left + up - corner, near = [left, up, corner].sort((m, n) => Math.abs(guess - m) - Math.abs(guess - n))[0];
    im.px[y * line + x] = raw[y * (line + 1) + 1 + x] + [0, left, up, (left + up) >> 1, near][raw[y * (line + 1)]];
  }
  return im;
}

for (const [id, def] of Object.entries(WEAPONS)) {
  if (fs.existsSync(DIR + "golpe/" + id + ".png")) continue; // corpo a corpo: tools/sprites/gen_golpe.py
  const base = held(def);
  save(DIR + "mao/" + id + ".png", base);
  save(DIR + "ataque/" + id + ".png", attack(def, base));
}
for (const [id, [source, order]] of Object.entries(SHOTS)) {
  const im = load(DIR + "projeteis/" + source + ".png"), from = Buffer.from(im.px);
  for (let i = 0; i < from.length; i += 4) order.forEach((channel, k) => { im.px[i + k] = from[i + channel]; });
  save(DIR + "projeteis/" + id + ".png", im);
}

// Ids que já têm arte própria (tools/sprites/gen_fusao.py): o gerador não os sobrescreve.
const FINAL = [
  "espadao_artur", "foice_sombria", "maca_real", "laminas_gemeas", "maca_giratoria", "katana_vento", "orbe_solar",
  "cajado_glacial", "harpa_celestial", "cartas_destino", "lanterna_espiritos", "violino_caos", "disparador_plasma",
  "sabre_eletrico", "punho_mecanico", "congelador_portatil", "drone_sentinela", "canhao_gravitacional",
  "alpercata_sertao", "som_automotivo", "cuscuzeira_suprema", "sombrinha_frevo", "bacalhau_encantado",
  "pandeiro_aperreio", "pau_selfie", "controle_remoto", "caranguejo_briga", "ventilador_sertao", "celular_chefia",
  "banana_bumerangue", "orbe_pai_sombras", "chicote_fios_negros", "cetro_rainha_macaca", "martelo_obelisco",
  "ferro_bruto", "aco_da_vila", "cristal_sombrio", "cristal_da_meia_noite", "madeira_ancestral", "cerne_ancestral",
  "perola_abissal", "perola_das_mares", "pedra_ressonancia", "diapasao_vivo", "nucleo_eletrico", "nucleo_estavel",
  "metal_corrompido", "metal_domado", "fragmento_primordial", "luz_primordial_pura", "essencia_nevoa",
  "fragmento_manto", "nucleo_nebuloso", "mecha_encantada", "cristal_furia", "tranca_ancestral", "gosma_real",
  "banana_dourada", "coroa_macaca",
];
// Armas da Ferraria (v0.80): provisórias, com o desenho de uma arma antiga em
// outra cor, até a arte própria chegar. [arma de origem, giro da cor em graus].
const PROVISIONAL = {
  espadao_artur: ["espada", 200], foice_sombria: ["machado", 260], maca_real: ["martelo", 40], laminas_gemeas: ["adaga", 150],
  maca_giratoria: ["martelo", 330], katana_vento: ["cimitarra", 150], orbe_solar: ["catalisador", 60], cajado_glacial: ["cajado", 20],
  harpa_celestial: ["grimorio", 130], cartas_destino: ["grimorio", 80], lanterna_espiritos: ["catalisador", 230], violino_caos: ["grimorio", 290],
  disparador_plasma: ["pistola", 170], sabre_eletrico: ["espada", 60], punho_mecanico: ["manopla", 200], congelador_portatil: ["escopeta", 190],
  drone_sentinela: ["submetralhadora", 90], canhao_gravitacional: ["lancador", 260], alpercata_sertao: ["chinelo", 200],
  som_automotivo: ["lancador", 330], cuscuzeira_suprema: ["panela", 40], sombrinha_frevo: ["vassoura", 280], bacalhau_encantado: ["peixe", 330],
  pandeiro_aperreio: ["manopla", 40], pau_selfie: ["lanca", 300], controle_remoto: ["pistola", 280], caranguejo_briga: ["manopla", 15],
  ventilador_sertao: ["submetralhadora", 190], celular_chefia: ["grimorio", 200], banana_bumerangue: ["besta", 50],
  orbe_pai_sombras: ["catalisador", 270], chicote_fios_negros: ["lanca", 250], cetro_rainha_macaca: ["cajado", 290], martelo_obelisco: ["martelo", 120],
};
// Gira a cor (matriz de matiz) e dá um banho leve nos cinzas, para o metal também mudar.
function tint(im, degrees) {
  const a = degrees * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), out = image(im.w, im.h);
  const wash = [0, 1, 2].map((k) => 128 + 127 * Math.cos(a - k * 2 * Math.PI / 3));
  for (let i = 0; i < im.px.length; i += 4) {
    const [r, g, b] = im.px.subarray(i, i + 3);
    if (!im.px[i + 3]) continue;
    const turned = [
      (0.299 + 0.701 * c + 0.168 * s) * r + (0.587 - 0.587 * c + 0.33 * s) * g + (0.114 - 0.114 * c - 0.497 * s) * b,
      (0.299 - 0.299 * c - 0.328 * s) * r + (0.587 + 0.413 * c + 0.035 * s) * g + (0.114 - 0.114 * c + 0.292 * s) * b,
      (0.299 - 0.3 * c + 1.25 * s) * r + (0.587 - 0.588 * c - 1.05 * s) * g + (0.114 + 0.886 * c - 0.203 * s) * b];
    const light = (r + g + b) / 765, mix = r + g + b < 130 ? 0 : 0.35;
    turned.forEach((v, k) => { out.px[i + k] = Math.max(0, Math.min(255, Math.round(v * (1 - mix) + wash[k] * light * 1.3 * mix))); });
    out.px[i + 3] = im.px[i + 3];
  }
  return out;
}
for (const [id, [source, hue]] of Object.entries(PROVISIONAL)) for (const folder of ["mao/", "ataque/", "projeteis/"])
  if (!FINAL.includes(id) && fs.existsSync(DIR + folder + source + ".png")) save(DIR + folder + id + ".png", tint(load(DIR + folder + source + ".png"), hue));

// Materiais (16x16): minério, barra e troféu de chefe. 1 a 4 vão do claro ao escuro.
const SHAPES = {
  minerio: ["......33", "....332233", "...32112234", "..3211222334", ".32122332234", ".32223112334", ".33232122344", "..3332223344", "...444433444"],
  barra: ["....22222222", "...2111111123", "..21111111233", ".222222222333", ".233333332334", ".23333333234", ".2333333324", ".444444444"],
  trofeu: ["......11", ".....1221", "....122223", "...12211223", "..1221122233", "...22222233", "....222333", ".....2333", "......34"],
};
const MATERIALS = {
  ferro_bruto: ["minerio", "aebed5"], aco_da_vila: ["barra", "c4d4ea"], cristal_sombrio: ["minerio", "8a5bb8"], cristal_da_meia_noite: ["barra", "6a3fb0"],
  madeira_ancestral: ["minerio", "a9744a"], cerne_ancestral: ["barra", "c98a4a"], perola_abissal: ["minerio", "3f8fd6"], perola_das_mares: ["barra", "8fd6ee"],
  pedra_ressonancia: ["minerio", "ee7fae"], diapasao_vivo: ["barra", "ff9ac4"], nucleo_eletrico: ["minerio", "f0c341"], nucleo_estavel: ["barra", "ffe27a"],
  metal_corrompido: ["minerio", "6b5a78"], metal_domado: ["barra", "8f7aa6"], fragmento_primordial: ["minerio", "f4f0c9"], luz_primordial_pura: ["barra", "fffbe0"],
  essencia_nevoa: ["trofeu", "b9b6d8"], fragmento_manto: ["trofeu", "5a4a8a"], nucleo_nebuloso: ["trofeu", "8f6aff"], mecha_encantada: ["trofeu", "7a4a5c"],
  cristal_furia: ["trofeu", "e2405a"], tranca_ancestral: ["trofeu", "c9557a"], gosma_real: ["trofeu", "7ac94a"], banana_dourada: ["trofeu", "ffcb54"],
  coroa_macaca: ["trofeu", "ff9a3a"],
};
const SHADE = { 1: 1.3, 2: 1, 3: 0.72, 4: 0.5 };
fs.mkdirSync("assets/materials", { recursive: true });
for (const [id, [shape, hex]] of Object.entries(MATERIALS)) {
  if (FINAL.includes(id)) continue;
  const im = image(16, 16), base = [...Buffer.from(hex, "hex")], edge = [];
  SHAPES[shape].forEach((row, y) => [...row].forEach((ch, x) => {
    if (ch !== ".") put(im, x + 1, y + 3, [...base.map((v) => Math.min(255, Math.round(v * SHADE[ch]))), 255]);
  }));
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++)
    if (!get(im, x, y) && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => get(im, x + dx, y + dy))) edge.push([x, y]);
  edge.forEach(([x, y]) => put(im, x, y, rgba(COLORS.O)));
  save("assets/materials/" + id + ".png", im);
}
