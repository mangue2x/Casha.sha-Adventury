extends SceneTree
## Desenha os brasões das 20 famílias em 16, 32 e 64 pontos.
##   godot --headless --path . -s tools/sprites/brasoes.gd
## Cada brasão é uma lista de formas numa grade de 64: a mesma lista é pintada em
## cada tamanho, sem reduzir imagem, e as formas de detalhe ("d") somem na de 16.
##
## Forma: [tipo, medidas, cor, opções]
##   "p" polígono [x, y, x, y...]   "e" elipse [cx, cy, rx, ry]
##   "l" linha [largura, x, y, x, y...]
## Opções: "o" contorno escuro, "m" repete espelhado, "d" só em 32 e 64,
##   "g" só em 64, "c" não passa da borda do escudo, "f" sem luz nem sombra, "t" fica atrás do escudo.

const OUT := "res://assets/ui/brasoes/"
const INK := Color("1a1024")
const SHIELDS := {
	"classico": [8, 9, 32, 5, 56, 9, 56, 33, 51, 45, 42, 54, 32, 60, 22, 54, 13, 45, 8, 33],
	"pontudo": [9, 6, 20, 10, 32, 5, 44, 10, 55, 6, 57, 30, 50, 44, 32, 61, 14, 44, 7, 30],
	"reto": [9, 7, 55, 7, 55, 46, 44, 55, 32, 60, 20, 55, 9, 46],
	"torneio": [13, 6, 51, 6, 51, 12, 57, 17, 54, 30, 55, 44, 46, 55, 32, 60, 18, 55, 9, 44, 10, 30, 7, 17, 13, 12],
}

## escudo, borda, campo, segunda cor do campo, divisão do campo, formas
var CRESTS := {
	"julius": ["pontudo", "ffcb54", "a3262f", "7d1a2b", "pala", [
		["l", [4, 4, 4, 60, 58], "c9d4e6", "omt"], ["l", [4, 50, 57, 57, 50], "ffcb54", "omt"],
		["p", [32, 14, 37, 17, 43, 15, 45, 21, 51, 23, 49, 30, 53, 35, 48, 39, 48, 46, 42, 46, 38, 52, 32, 49, 26, 52, 22, 46, 16, 46, 16, 39, 11, 35, 15, 30, 13, 23, 19, 21, 21, 15, 27, 17], "d9822b", "o"],
		["e", [23, 24, 4, 4], "ffcb54", "m"], ["e", [32, 33, 12, 12], "ffcb54", ""], ["e", [32, 40, 7, 5], "fff0b8", ""],
		["p", [28, 36, 36, 36, 32, 40], "5a2a1a", "f"], ["l", [2, 32, 39, 32, 43], "5a2a1a", "df"],
		["e", [27, 31, 2, 2], "1a1024", "mf"],
		["p", [20, 12, 18, 2, 25, 7, 32, 0, 39, 7, 46, 2, 44, 12], "ffe27a", "o"], ["e", [32, 8, 2, 2], "e0453a", "df"]]],
	"romulus": ["classico", "e0a93a", "2b3a63", "1f2a4a", "pala", [
		["e", [33, 26, 19, 19], "ffe9a8", "c"], ["e", [40, 23, 17, 17], "2b3a63", "fc"], ["e", [49, 16, 1.5, 1.5], "ffe9a8", "df"], ["e", [46, 27, 1.5, 1.5], "ffe9a8", "gf"],
		["p", [17, 17, 25, 25, 39, 25, 47, 17, 48, 36, 43, 43, 38, 46, 35, 53, 29, 53, 26, 46, 21, 43, 16, 36], "8b98b8", "o"],
		["p", [20, 23, 24, 28, 20, 32], "4c5877", "mf"], ["p", [17, 36, 26, 36, 31, 44, 30, 52, 26, 46, 21, 43], "dfe6f2", "mf"],
		["p", [22, 33, 28, 36, 23, 37], "ffcb54", "mf"], ["p", [29, 47, 35, 47, 33, 51, 31, 51], "1a1024", "f"],
		["l", [3, 26, 9, 32, 5, 38, 9], "ffcb54", "d"]]],
	"liras": ["torneio", "f08cff", "5b2a86", "47206b", "faixa", [
		["l", [5, 28, 48, 20, 42, 17, 32, 21, 23, 17, 15], "ffcb54", "om"], ["l", [4, 18, 21, 46, 21], "ffe27a", "o"],
		["l", [1.4, 26, 22, 28, 46], "fff6da", "mdf"], ["l", [1.4, 32, 22, 32, 46], "fff6da", "f"],
		["e", [32, 48, 9, 6], "e0a93a", "o"], ["e", [32, 48, 3, 2], "5b2a86", "df"], ["e", [17, 14, 3, 3], "ffe27a", "om"],
		["e", [46, 40, 3, 2.4], "8ff0ff", "dfc"], ["l", [1.6, 48.4, 40, 48.4, 31, 52, 33], "8ff0ff", "dfc"], ["e", [16, 48, 2.4, 2], "ff9ad8", "gf"], ["l", [1.6, 18, 48, 18, 41], "ff9ad8", "gf"]]],
	"nerysters": ["pontudo", "73e4ff", "20305e", "2c4482", "ondas", [
		["l", [8, 42, 51, 28, 52, 20, 46, 24, 38, 38, 35, 43, 28, 36, 22, 28, 22], "36c9a8", "o"],
		["l", [2, 40, 52, 28, 53, 21, 47], "b8ffd9", "df"], ["l", [2, 27, 40, 39, 37], "b8ffd9", "df"],
		["p", [30, 15, 20, 16, 13, 23, 17, 28, 27, 28, 32, 25], "36c9a8", "o"], ["e", [23, 20, 2, 2], "ffe14a", "f"], ["l", [1.6, 14, 25, 9, 28], "ff5a7a", "df"],
		["p", [28, 15, 34, 9, 34, 19], "ffcb54", "o"],
		["p", [44, 12, 46, 16, 50, 18, 46, 20, 44, 24, 42, 20, 38, 18, 42, 16], "fff0a8", "f"], ["e", [47, 42, 1.6, 1.6], "fff0a8", "df"], ["e", [15, 36, 1.6, 1.6], "fff0a8", "gf"]]],
	"henbraicos": ["reto", "aebed5", "6b2f8a", "82409f", "banda", [
		["p", [40, 52, 54, 42, 52, 34, 57, 28, 50, 27, 52, 18, 43, 24, 36, 38], "e8d9b0", "o"], ["l", [1.6, 42, 44, 51, 36], "9a7a4a", "df"], ["l", [1.6, 42, 37, 50, 29], "9a7a4a", "df"],
		["p", [17, 54, 20, 42, 18, 34, 20, 22, 29, 15, 39, 18, 42, 28, 40, 42, 44, 54], "f4ead0", "o"],
		["p", [22, 26, 10, 27, 7, 36, 12, 34, 20, 36], "ffb03a", "o"], ["l", [1.6, 11, 31, 20, 31], "9a5a1a", "df"],
		["p", [20, 23, 27, 11, 38, 12, 45, 23, 44, 30, 36, 24, 27, 24], "9fb0cc", "o"], ["l", [2, 28, 14, 37, 21], "e4ecfa", "df"], ["p", [36, 12, 50, 7, 45, 17], "e0453a", "o"],
		["e", [26, 28, 2.4, 2.4], "1a1024", "f"], ["p", [17, 54, 19, 45, 41, 45, 44, 54], "9fb0cc", "o"], ["e", [31, 50, 2, 2], "ffcb54", "df"]]],
	"rodrigues": ["classico", "c98f4e", "1f6f8f", "2a86a8", "esquartelado", [
		["e", [32, 32, 18, 18], "c98f4e", "o"], ["e", [32, 32, 14, 14], "f7e8c4", "f"],
		["p", [32, 32, 21, 21, 32, 28, 43, 21, 36, 32, 43, 43, 32, 36, 21, 43, 28, 32], "8a9bb8", "df"],
		["p", [32, 12, 36, 28, 52, 32, 36, 36, 32, 52, 28, 36, 12, 32, 28, 28], "2b4a7a", "o"], ["p", [32, 12, 36, 28, 32, 32, 28, 28], "e0453a", "f"],
		["e", [32, 32, 3, 3], "ffcb54", ""]]],
	"valkyrios": ["reto", "e4ecfa", "3a4f8f", "2c3c70", "chevron", [
		["p", [20, 34, 7, 30, 1, 14, 9, 20, 8, 8, 15, 16, 17, 6, 24, 22], "ffffff", "om"], ["l", [1.6, 8, 24, 18, 29], "9fb4e0", "mdf"], ["l", [1.6, 12, 17, 20, 26], "9fb4e0", "mdf"],
		["p", [18, 38, 19, 24, 25, 16, 32, 13, 39, 16, 45, 24, 46, 38, 44, 50, 37, 53, 36, 38, 28, 38, 27, 53, 20, 50], "b9c6de", "o"],
		["p", [28, 38, 36, 38, 36, 53, 32, 56, 28, 53], "1a1024", "f"], ["l", [4, 32, 14, 32, 46], "ffcb54", ""], ["l", [4, 19, 33, 45, 33], "ffcb54", ""],
		["e", [25, 40, 2.6, 2], "1a1024", "mf"]]],
	"tururures": ["torneio", "ffb03a", "2f7d5a", "26684a", "banda", [
		["p", [12, 13, 26, 23, 38, 23, 52, 13, 52, 33, 43, 45, 32, 53, 21, 45, 12, 33], "f07a2a", "o"],
		["p", [16, 19, 23, 25, 17, 30], "5a2a1a", "mf"], ["p", [12, 34, 26, 36, 31, 50, 21, 45], "fff3e0", "mf"],
		["p", [20, 32, 27, 34, 22, 37], "1a1024", "mf"], ["e", [32, 50, 3, 2.4], "1a1024", "f"],
		["l", [2, 4, 50, 14, 50], "fff3e0", "dtf"], ["l", [2, 2, 56, 18, 56], "fff3e0", "dtf"], ["l", [2, 29, 26, 32, 32, 35, 26], "ffb878", "gf"]]],
	"pompozos": ["pontudo", "ffd54a", "7a2456", "8f3068", "pala", [
		["p", [32, 46, 8, 30, 14, 16, 24, 11, 32, 9, 40, 11, 50, 16, 56, 30], "1f8f7a", "o"],
		["l", [1.6, 32, 44, 15, 28], "7fe0b0", "mdf"], ["l", [1.6, 32, 44, 22, 18], "7fe0b0", "mdf"],
		["e", [15, 27, 4.4, 4.4], "ffcb54", "m"], ["e", [15, 27, 2.2, 2.2], "2a4ad0", "mf"], ["e", [22, 17, 4.4, 4.4], "ffcb54", "m"], ["e", [22, 17, 2.2, 2.2], "2a4ad0", "mf"],
		["e", [32, 14, 4, 4], "ffcb54", ""], ["e", [32, 14, 2, 2], "2a4ad0", "df"],
		["p", [28, 32, 32, 27, 36, 32, 36, 38, 41, 45, 38, 54, 26, 54, 23, 45, 28, 38], "3a6ff0", "o"], ["e", [32, 30, 5, 5], "3a6ff0", "o"],
		["p", [30, 32, 34, 32, 32, 36], "ffb03a", "f"], ["e", [30, 29, 1.2, 1.2], "ffffff", "mf"], ["l", [1.4, 32, 25, 32, 20], "8fe3ff", "df"]]],
	"matheuses": ["reto", "e0a93a", "2f5a3a", "3b6e48", "faixa", [
		["p", [6, 21, 32, 25, 58, 21, 58, 46, 32, 51, 6, 46], "8a3a2a", "o"], ["p", [10, 18, 24, 17, 32, 22, 32, 47, 24, 43, 10, 43], "fff3d6", "m"],
		["l", [1.6, 14, 25, 27, 27], "a08a6a", "mdf"], ["l", [1.6, 14, 31, 27, 33], "a08a6a", "mdf"], ["l", [1.6, 14, 37, 27, 39], "a08a6a", "mdf"], ["l", [2, 32, 22, 32, 48], "8a6a4a", "f"],
		["p", [52, 6, 50, 18, 42, 28, 37, 34, 38, 27, 43, 15], "8fd0ff", "o"], ["l", [1.6, 49, 12, 36, 37], "ffffff", "df"]]],
	"nicolos": ["classico", "8a6a4a", "33306b", "28255a", "raios", [
		["l", [3, 25, 15, 28, 10, 36, 10, 39, 15], "c98f4e", "o"], ["p", [22, 21, 27, 15, 37, 15, 42, 21], "c98f4e", "o"],
		["p", [21, 22, 43, 22, 45, 44, 19, 44], "ffe27a", "o"], ["p", [32, 24, 38, 34, 36, 41, 32, 43, 28, 41, 26, 34], "ff8c24", "f"], ["p", [32, 31, 35, 37, 32, 42, 29, 37], "fff6c8", "f"],
		["l", [2, 25, 22, 24, 44], "8a5a2b", "mdf"], ["p", [18, 44, 46, 44, 43, 51, 21, 51], "c98f4e", "o"]]],
	"sousas": ["classico", "e8f4ff", "2a78c8", "7fd0ff", "nada", [
		["p", [10, 38, 15, 33, 21, 38, 27, 33, 32, 38, 37, 33, 43, 38, 49, 33, 54, 38, 50, 44, 42, 52, 32, 58, 22, 52, 14, 44], "1b4f9a", "f"], ["l", [3, 11, 36, 16, 32, 21, 37, 27, 32, 32, 37, 37, 32, 43, 37, 48, 32, 53, 36], "e8f4ff", "f"],
		["l", [2.4, 17, 45, 22, 42, 27, 46, 32, 42, 37, 46, 42, 42, 47, 45], "7fd0ff", "df"],
		["p", [15, 21, 22, 14, 33, 12, 41, 19, 49, 12, 48, 28, 41, 22, 33, 29, 22, 28], "ffcb54", "o"], ["e", [22, 20, 2, 2], "1a1024", "f"], ["l", [2, 29, 15, 30, 26], "d9822b", "df"]]],
	"pherlaros": ["reto", "8794ad", "5a3a3a", "6d4848", "banda", [
		["p", [10, 34, 24, 32, 52, 32, 52, 37, 40, 41, 39, 46, 46, 53, 18, 53, 25, 46, 24, 41], "9aa8c0", "o"],
		["l", [4, 33, 28, 49, 13], "a8683a", "o"], ["p", [16, 15, 26, 8, 37, 21, 28, 29], "c9d4e6", "o"],
		["p", [14, 24, 17, 27, 21, 27, 18, 30, 19, 33, 15, 31, 11, 33, 12, 29, 9, 26, 13, 27], "ffb03a", "dfc"], ["e", [44, 27, 1.6, 1.6], "ffe14a", "df"], ["e", [16, 36, 1.4, 1.4], "ffb03a", "gf"]]],
	"joseres": ["torneio", "8a5a2b", "e0a24a", "eab864", "raios", [
		["p", [32, 10, 39, 16, 41, 28, 39, 42, 32, 48, 25, 42, 23, 28, 25, 16], "ffd83a", "o"],
		["l", [1.4, 28, 14, 28, 44], "d08a1a", "mdf"], ["l", [1.4, 24, 21, 40, 21], "d08a1a", "df"], ["l", [1.4, 23, 28, 41, 28], "d08a1a", "df"], ["l", [1.4, 24, 35, 40, 35], "d08a1a", "df"],
		["p", [31, 55, 20, 50, 13, 38, 15, 26, 23, 36, 31, 46], "4f9a3a", "om"], ["l", [1.6, 18, 34, 28, 50], "a8d86a", "mdf"]]],
	"carloz": ["pontudo", "c98f4e", "8f2f2a", "a63d34", "chevron", [
		["p", [24, 24, 13, 24, 6, 17, 6, 7, 12, 14, 22, 17], "f7ecd0", "om"], ["p", [22, 26, 12, 30, 20, 33], "7a4a2a", "om"],
		["p", [21, 20, 43, 20, 45, 31, 40, 43, 40, 51, 24, 51, 24, 43, 19, 31], "8a5530", "o"], ["p", [28, 20, 36, 20, 34, 30, 30, 30], "5a3420", "f"],
		["e", [32, 47, 9, 6], "e8b890", "o"], ["e", [28, 46, 1.8, 1.6], "1a1024", "mf"], ["e", [25, 33, 2, 2], "1a1024", "mf"], ["l", [2, 29, 51, 32, 54, 35, 51], "ffcb54", "df"]]],
	"mauricius": ["reto", "ffb03a", "3f6b8a", "4f80a3", "esquartelado", [
		["l", [5, 42, 27, 51, 27, 51, 42, 42, 43], "e8dcc0", "o"], ["p", [14, 22, 43, 22, 42, 53, 15, 53], "f0a52a", "o"],
		["l", [2, 21, 28, 21, 49], "ffd98a", "f"], ["l", [2, 29, 28, 29, 49], "c97a1a", "df"], ["l", [2, 36, 28, 36, 49], "c97a1a", "df"],
		["p", [12, 24, 11, 17, 17, 12, 23, 13, 28, 9, 35, 12, 41, 12, 46, 18, 44, 25, 38, 24, 36, 31, 32, 24, 24, 25, 20, 29, 17, 24], "fffaf0", "o"], ["e", [49, 13, 2, 2], "fffaf0", "df"], ["e", [52, 19, 1.4, 1.4], "fffaf0", "gf"]]],
	"gomester": ["classico", "7a8a4a", "4a5a34", "5a6c40", "ondas", [
		["p", [48, 43, 58, 48, 59, 52, 47, 49], "a87a5a", "o"], ["p", [17, 34, 6, 38, 5, 43, 12, 46, 20, 45], "d0a07a", "o"], ["p", [14, 34, 17, 25, 21, 34], "d0a07a", "o"], ["e", [12, 39, 1.6, 1.6], "1a1024", "f"],
		["p", [21, 44, 28, 44, 27, 53, 21, 53], "a87a5a", "o"], ["p", [40, 44, 47, 44, 47, 53, 41, 53], "a87a5a", "o"],
		["p", [16, 46, 18, 32, 25, 22, 35, 19, 45, 23, 51, 33, 52, 46], "c08a5a", "o"], ["l", [2, 26, 23, 25, 45], "7a4a2a", "f"], ["l", [2, 32, 20, 32, 45], "7a4a2a", "f"], ["l", [2, 38, 20, 39, 45], "7a4a2a", "f"], ["l", [2, 44, 23, 46, 45], "7a4a2a", "df"]]],
	"isabelos": ["torneio", "f2a93a", "f7dd8a", "efc95c", "colmeia", [
		["e", [18, 25, 10, 7], "e8f8ff", "om"], ["e", [20, 36, 7, 5], "c8e8ff", "om"],
		["p", [32, 18, 39, 24, 41, 36, 37, 47, 32, 54, 27, 47, 23, 36, 25, 24], "ffcb2e", "o"],
		["l", [4, 25, 29, 39, 29], "2a1a2a", "f"], ["l", [4, 24, 37, 40, 37], "2a1a2a", "f"], ["l", [3, 27, 45, 37, 45], "2a1a2a", "f"], ["e", [32, 18, 6, 5], "3a2a3a", "o"], ["l", [1.6, 30, 14, 25, 8], "1a1024", "mdf"], ["e", [29.6, 18, 1.2, 1.2], "ffffff", "mf"]]],
	"malutes": ["pontudo", "a8d86a", "3a5a8a", "4a6fa3", "ondas", [
		["e", [32, 45, 23, 6], "2f8a5a", "o"], ["p", [12, 32, 16, 25, 48, 25, 52, 32, 50, 42, 42, 47, 22, 47, 14, 42], "6fc04a", "o"],
		["e", [21, 22, 7, 7], "6fc04a", "om"], ["e", [21, 22, 4.4, 4.4], "fff6c8", "mf"], ["e", [21, 22, 1.8, 3.2], "1a1024", "mf"],
		["p", [18, 37, 46, 37, 42, 45, 22, 45], "d8f0a0", "f"], ["l", [2, 15, 35, 24, 38, 40, 38, 49, 35], "2f5a2a", "f"], ["e", [29.5, 31, 1.2, 1.2], "2f5a2a", "mdf"],
		["p", [25, 11, 27, 4, 30, 8, 32, 3, 34, 8, 37, 4, 39, 11], "ffcb54", "do"]]],
	"tavaroz": ["classico", "b8a06a", "4a3a6b", "3a2c58", "raios", [
		["p", [15, 11, 25, 17, 39, 17, 49, 11, 49, 30, 47, 44, 40, 53, 24, 53, 17, 44, 15, 30], "8a6242", "o"],
		["p", [16, 32, 21, 38, 21, 48, 17, 43], "5a3a28", "mdf"], ["p", [24, 37, 40, 37, 40, 47, 36, 52, 28, 52, 24, 47], "e8d0a0", "f"], ["l", [1.6, 27, 41, 37, 41], "a07a4a", "df"], ["l", [1.6, 28, 46, 36, 46], "a07a4a", "df"],
		["e", [24, 27, 8, 8], "f4e2b8", "om"], ["e", [24, 27, 4.4, 4.4], "ffb03a", "mf"], ["e", [24, 27, 2.2, 2.2], "1a1024", "mf"],
		["p", [28, 31, 36, 31, 32, 38], "ffcb54", "o"], ["l", [3, 20, 55, 44, 55], "6a4a2a", "o"]]],
}


func _init() -> void:
	for id: String in CRESTS:
		for side: int in [16, 32, 64]:
			var folder := "%s%d/" % [OUT, side]
			DirAccess.make_dir_recursive_absolute(folder)
			_paint(CRESTS[id], side).save_png(folder + id + ".png")
	quit()


func _paint(crest: Array, side: int) -> Image:
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var parts: Array = crest[5]
	for part: Array in parts:
		if "t" in part[3]:
			_shape(image, part, side)
	var shield := _mask("p", SHIELDS[crest[0]], side)
	var rim := {16: 1, 32: 2, 64: 3}[side] as int
	var field := _shrink(shield, rim + (0 if side == 16 else 1), side)
	_fill(image, _grow(shield, side) if side > 16 else shield, INK)
	if side > 16:
		_fill(image, _shrink(shield, 0, side), Color(crest[1]))
		_bevel(image, shield, Color(crest[1]), side)
		_fill(image, _shrink(shield, rim, side), INK)
	for at: Vector2i in field:
		var p := (Vector2(at) + Vector2(0.5, 0.5)) * 64.0 / side
		image.set_pixelv(at, Color(crest[3] if _second(crest[4], p) else crest[2]))
	for part: Array in parts:
		if not "t" in part[3]:
			_shape(image, part, side, field)
	return image


## Divisões do campo, como na heráldica: em quais pontos vai a segunda cor.
func _second(kind: String, p: Vector2) -> bool:
	match kind:
		"pala":
			return p.x > 32
		"faixa":
			return p.y > 24 and p.y < 44
		"banda":
			return absf(p.x - p.y) < 9
		"esquartelado":
			return (p.x > 32) != (p.y > 32)
		"chevron":
			return p.y > 60 - (28 - absf(p.x - 32)) and p.y < 76 - (28 - absf(p.x - 32))
		"raios":
			return posmod(floori((p - Vector2(32, 32)).angle() / (TAU / 16.0)), 2) == 0
		"ondas":
			return posmod(floori((p.y + 2.0 * sin(p.x / 4.0)) / 6.0), 2) == 0
		"colmeia":
			return posmod(floori(p.x / 6.0) + floori(p.y / 6.0), 2) == 0
	return false


func _shape(image: Image, part: Array, side: int, field := {}) -> void:
	var how: String = part[3]
	if ("d" in how and side < 32) or ("g" in how and side < 64):
		return
	for flipped: bool in ([false, true] if "m" in how else [false]):
		var spots := _mask(part[0], part[1], side, flipped)
		if "c" in how:
			for at: Vector2i in spots.keys():
				if not field.has(at):
					spots.erase(at)
		if "o" in how:
			_fill(image, _grow(spots, side), INK)
		_fill(image, spots, Color(part[2]))
		if not "f" in how and side > 16:
			_bevel(image, spots, Color(part[2]), side)


## Luz vinda de cima à esquerda e sombra embaixo à direita, um ponto cada.
func _bevel(image: Image, spots: Dictionary, tint: Color, side: int) -> void:
	for at: Vector2i in spots:
		if at.x >= side or at.y >= side:
			continue
		if not spots.has(at + Vector2i(1, 1)) or (side == 64 and not spots.has(at + Vector2i(2, 2))):
			image.set_pixelv(at, tint.lerp(Color("2a1444"), 0.32))
		elif not spots.has(at + Vector2i(-1, -1)):
			image.set_pixelv(at, tint.lerp(Color("fffbe8"), 0.45))


func _fill(image: Image, spots: Dictionary, tint: Color) -> void:
	for at: Vector2i in spots:
		image.set_pixelv(at, tint)


func _grow(spots: Dictionary, side: int) -> Dictionary:
	var out := spots.duplicate()
	for at: Vector2i in spots:
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if Rect2i(0, 0, side, side).has_point(at + step):
				out[at + step] = true
	return out


func _shrink(spots: Dictionary, times: int, _side: int) -> Dictionary:
	var out := spots
	for i in times:
		var next := {}
		for at: Vector2i in out:
			if out.has(at + Vector2i.LEFT) and out.has(at + Vector2i.RIGHT) and out.has(at + Vector2i.UP) and out.has(at + Vector2i.DOWN):
				next[at] = true
		out = next
	return out


## Pontos da imagem cobertos pela forma.
func _mask(kind: String, m: Array, side: int, flipped := false) -> Dictionary:
	var out := {}
	var points := PackedVector2Array()
	if kind != "e":
		for i in range(1 if kind == "l" else 0, m.size(), 2):
			points.append(Vector2(m[i], m[i + 1]))
	for y in side:
		for x in side:
			var p := Vector2(x + 0.5, y + 0.5) * 64.0 / side
			if flipped:
				p.x = 64.0 - p.x
			var hit := false
			match kind:
				"e":
					hit = pow((p.x - m[0]) / maxf(m[2], 32.0 / side), 2) + pow((p.y - m[1]) / maxf(m[3], 32.0 / side), 2) <= 1.0
				"p":
					hit = Geometry2D.is_point_in_polygon(p, points)
				"l":
					for i in points.size() - 1:
						hit = hit or p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1])) <= maxf(m[0] / 2.0, 34.0 / side)
			if hit:
				out[Vector2i(x, y)] = true
	return out
