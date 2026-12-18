"""Templates de pixel (16x16) por camada e direção.
Cada caractere é um PAPEL de cor (não uma cor fixa); a paleta define a cor final.
  .  transparente      O  contorno
  S s  pele (base/sombra)          E  olho     P  bochecha
  H h L  cabelo (base/sombra/luz)
  C c K  roupa (base/sombra/luz)   A  detalhe/cinto/acabamento
  G g Y  equipamento (base/sombra/luz): chapéus, elmos, cachecóis, capas
  D  calça    B  bota
Direções: down, up, right (left = espelho de right).
"""

# ---------------- CORPO BASE (cabeça + tronco) ----------------
BODY = {
"down": [
"................",
"................",
"....OOOOOOOO....",
"...OSSSSSSSSO...",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"...OsSSSSSSsO...",
"...OOOOOOOOOO...",
"..OSSSSSSSSSSO..",
"..OSsSSSSSSsSO..",
"..OSOSSSSSSOSO..",
"................",
"................",
],
"up": [
"................",
"................",
"....OOOOOOOO....",
"...OSSSSSSSSO...",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"...OsSSSSSSsO...",
"...OOOOOOOOOO...",
"..OSSSSSSSSSSO..",
"..OSsSSSSSSsSO..",
"..OSOSSSSSSOSO..",
"................",
"................",
],
"right": [
"................",
"................",
"....OOOOOOOO....",
"...OSSSSSSSSO...",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"..OSSSSSSSSSSO..",
"...OsSSSSSSsO...",
"....OOOOOOOO....",
"....OSSSSSSO....",
"....OSSsSSSO....",
"....OSOSSOSO....",
"................",
"................",
],
}

# ---------------- PERNAS / PÉS (animadas) ----------------
# quadros: stand, step_a (pé esquerdo levantado), step_b (pé direito levantado)
LEGS = {
"down": {
 "stand": ["....ODDOODDO....", "....OBBOOBBO....", "....OOOOOOOO...."],
 "step_a":["....OBBOODDO....", "....OOOOOBBO....", ".........OOO...."],
 "step_b":["....ODDOOBBO....", "....OBBOOOOO....", "....OOO........."],
},
"up": {
 "stand": ["....ODDOODDO....", "....OBBOOBBO....", "....OOOOOOOO...."],
 "step_a":["....OBBOODDO....", "....OOOOOBBO....", ".........OOO...."],
 "step_b":["....ODDOOBBO....", "....OBBOOOOO....", "....OOO........."],
},
"right": {
 "stand": [".....ODDDDO.....", ".....OBBBBBO....", ".....OOOOOOO...."],
 "step_a":["....ODDOODDO....", "...OBBBO.OBBBO..", "...OOOO..OOOO..."],
 "step_b":[".....ODDDDO.....", ".....OBBBBBO....", ".....OOOOOOO...."],
},
}

# ---------------- ROSTO ----------------
FACE = {
"down": {(6,5):"E",(7,5):"E",(6,10):"E",(7,10):"E",(8,4):"P",(8,11):"P"},
"up": {},
"right": {(6,10):"E",(7,10):"E",(8,11):"P"},
}

# ---------------- RAÇAS (orelhas/traços sobre a cabeça) ----------------
RACE_FEATURE = {
"humano": {"down": [], "up": [], "right": []},
"sylvan": {  # orelhas pontudas
 "down": [(5,0,"O"),(5,1,"S"),(6,1,"O"),(6,0,"."),(4,1,"O"),(5,15,"O"),(5,14,"S"),(6,14,"O"),(4,14,"O"),(6,2,"S"),(6,13,"S")],
 "up":   [(5,0,"O"),(5,1,"S"),(6,1,"O"),(4,1,"O"),(5,15,"O"),(5,14,"S"),(6,14,"O"),(4,14,"O"),(6,2,"S"),(6,13,"S")],
 "right":[(4,3,"O"),(5,2,"O"),(5,3,"S"),(6,3,"S"),(6,2,"O"),(5,1,"O"),(4,2,"O")],
},
"feral": {  # orelhas de animal no topo
 "down": [(0,3,"O"),(1,3,"O"),(1,4,"H"),(0,4,"O"),(1,5,"O"),(0,12,"O"),(1,12,"O"),(1,11,"H"),(0,11,"O"),(1,10,"O"),(2,4,"H"),(2,11,"H")],
 "up":   [(0,3,"O"),(1,3,"O"),(1,4,"H"),(0,4,"O"),(1,5,"O"),(0,12,"O"),(1,12,"O"),(1,11,"H"),(0,11,"O"),(1,10,"O"),(2,4,"H"),(2,11,"H")],
 "right":[(0,6,"O"),(1,6,"O"),(0,7,"O"),(1,7,"H"),(1,8,"O"),(2,7,"H")],
},
"aquaris": {  # barbatanas laterais
 "down": [(4,1,"O"),(5,0,"O"),(5,1,"A"),(6,1,"A"),(7,1,"O"),(6,0,"O"),(4,14,"O"),(5,15,"O"),(5,14,"A"),(6,14,"A"),(7,14,"O"),(6,15,"O")],
 "up":   [(4,1,"O"),(5,0,"O"),(5,1,"A"),(6,1,"A"),(7,1,"O"),(6,0,"O"),(4,14,"O"),(5,15,"O"),(5,14,"A"),(6,14,"A"),(7,14,"O"),(6,15,"O")],
 "right":[(4,4,"O"),(5,3,"O"),(5,4,"A"),(6,4,"A"),(7,4,"O"),(6,3,"O")],
},
"terrano": {  # marcas de pedra na bochecha
 "down": [(8,5,"s"),(8,10,"s"),(9,6,"s"),(9,9,"s")],
 "up": [],
 "right": [(8,10,"s"),(9,9,"s")],
},
"umbrano": {  # chifrinhos
 "down": [(0,4,"O"),(1,4,"Y"),(1,5,"O"),(0,11,"O"),(1,11,"Y"),(1,10,"O"),(1,3,"O"),(1,12,"O")],
 "up":   [(0,4,"O"),(1,4,"Y"),(1,5,"O"),(0,11,"O"),(1,11,"Y"),(1,10,"O"),(1,3,"O"),(1,12,"O")],
 "right":[(0,8,"O"),(1,8,"Y"),(1,9,"O"),(1,7,"O")],
},
}

# ---------------- CABELO ----------------
HAIR = {
"curto": {
"down": [
"................",
"....OOOOOOOO....",
"...OHHHHHHHHO...",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHH.HHHH.HHO..",
"..OH........HO..",
"..Oh........hO..",
],
"up": [
"................",
"....OOOOOOOO....",
"...OHHHHHHHHO...",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OhHHHHHHHHhO..",
"..OhhHHHHHHhhO..",
"...OhhhhhhhhO...",
],
"right": [
"................",
"....OOOOOOOO....",
"...OHHHHHHHHO...",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHHHHHHH.H.O..",
"..OHHHHh........",
"..OhHHh.........",
"..OhhhO.........",
],
},
"longo": {
"down": [
"................",
"....OOOOOOOO....",
"...OHHHHHHHHO...",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHH.HHHH.HHO..",
"..OH........HO..",
"..OH........HO..",
"..OH........HO..",
"..OhO......OhO..",
"..OhO......OhO..",
"..OOO......OOO..",
],
"up": [
"................",
"....OOOOOOOO....",
"...OHHHHHHHHO...",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OhHHHHHHHHhO..",
"..OhHHHHHHHHhO..",
"..OhhHHHHHHhhO..",
"..OOhhhhhhhhOO..",
"....OOOOOOOO....",
],
"right": [
"................",
"....OOOOOOOO....",
"...OHHHHHHHHO...",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHHHHHHH.H.O..",
"..OHHHHh........",
"..OHHHh.........",
"..OhHHhO........",
"..OhhhhO........",
"..OhhhO.........",
"..OOOO..........",
],
},
"espetado": {
"down": [
"...O..O..O..O...",
"..OHO.OHOOHO....",
"...OHHHHHHHHOO..",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHH.HH.HH.HO..",
"..OH........HO..",
"................",
],
"up": [
"...O..O..O..O...",
"..OHO.OHOOHO....",
"...OHHHHHHHHOO..",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OHHHHHHHHHHO..",
"..OhHHHHHHHHhO..",
"..OhhHHHHHHhhO..",
"...OhhhhhhhhO...",
],
"right": [
"....O..O..O.....",
"...OHOOHOOHO....",
"..OHHHHHHHHHOO..",
"..OHHLLHHHHHHO..",
"..OHLHHHHHHHHO..",
"..OHHHHHHHH.HO..",
"..OHHHHh........",
".OHhHHh.........",
"..OhhhO.........",
],
},
"careca": {"down": [], "up": [], "right": []},
}

# ---------------- CHAPÉUS / CAPUZES (substituem o cabelo visível) ----------------
HEADWEAR = {
"capuz": {   # capuz pontudo (usa cor da roupa)
"down": [
".......OO.......",
"......OCCO......",
"....OOCCCCOO....",
"...OCCCKCCCCO...",
"..OCCCKAAACCCO..",
"..OCCAA..AACCO..",
"..OCA......ACO..",
"..OCA......ACO..",
"..OCcO....OcCO..",
"..OccO....OccO..",
"...OOO....OOO...",
],
"up": [
".......OO.......",
"......OCCO......",
"....OOCCCCOO....",
"...OCCCKCCCCO...",
"..OCCCKCCCCCCO..",
"..OCCKCCCCCCCO..",
"..OCCCCCCCCCCO..",
"..OCCCCCCCCCCO..",
"..OcCCCCCCCCcO..",
"..OccCCCCCCccO..",
"...OOccccccOO...",
],
"right": [
".....OO.........",
"....OCCO........",
"...OCCCCOOO.....",
"..OCCCKCCCCO....",
"..OCCKCCCAAAO...",
"..OCCCCCA...O...",
"..OCCCCA........",
"..OCCCCA........",
"..OcCCcO........",
"..OcccO.........",
"..OOOO..........",
],
},
"elmo": {
"down": [
"................",
"....OOOOOOOO....",
"...OGGGYGGGGO...",
"..OGGGGYGGGGGO..",
"..OGGGGYGGGGGO..",
"..OAAAAAAAAAAO..",
"..OGO......OGO..",
"..OGO......OGO..",
"..OgO......OgO..",
"...O........O...",
],
"up": [
"................",
"....OOOOOOOO....",
"...OGGGYGGGGO...",
"..OGGGGYGGGGGO..",
"..OGGGGYGGGGGO..",
"..OAAAAAAAAAAO..",
"..OGGGGGGGGGGO..",
"..OGGGGGGGGGGO..",
"..OgGGGGGGGGgO..",
"...OggggggggO...",
],
"right": [
"................",
"....OOOOOOOO....",
"...OGGYGGGGGO...",
"..OGGGYGGGGGGO..",
"..OGGGYGGGGGGO..",
"..OAAAAAAAAAAO..",
"..OGGGGO........",
"..OGGGGO........",
"..OgggO.........",
"...OOO..........",
],
},
"chapeu": {  # chapéu de abas largas (aventureiro)
"down": [
"................",
"................",
".....OOOOOO.....",
"....OGGYGGGO....",
"....OGGYGGGO....",
"..OOAAAAAAAAOO..",
".OGGGGGGGGGGGGO.",
"..OOgggggggg.OO.",
],
"up": [
"................",
"................",
".....OOOOOO.....",
"....OGGYGGGO....",
"....OGGYGGGO....",
"..OOAAAAAAAAOO..",
".OGGGGGGGGGGGGO.",
"..OOggggggggOO..",
"...OHHHHHHHHO...",
"...OhhhhhhhhO...",
],
"right": [
"................",
"................",
"....OOOOOO......",
"...OGYGGGGO.....",
"...OGYGGGGO.....",
"..OAAAAAAAAOO...",
".OGGGGGGGGGGGGO.",
"..OgggggggggOO..",
"..OhhO..........",
],
},
"chapeu_mago": {
"down": [
"..........OO....",
"........OOGO....",
"......OOGGO.....",
".....OGGYGO.....",
"....OGGYGGGO....",
"..OOAAAAAAAAOO..",
".OGGGGGGGGGGGGO.",
"..OOgggggggg.OO.",
],
"up": [
"..........OO....",
"........OOGO....",
"......OOGGO.....",
".....OGGYGO.....",
"....OGGYGGGO....",
"..OOAAAAAAAAOO..",
".OGGGGGGGGGGGGO.",
"..OOggggggggOO..",
"...OHHHHHHHHO...",
"...OhhhhhhhhO...",
],
"right": [
"..OO............",
"..OGOO..........",
"...OGGOO........",
"...OGYGGO.......",
"...OGYGGGO......",
"..OAAAAAAAAOO...",
".OGGGGGGGGGGGGO.",
"..OgggggggggOO..",
"..OhhO..........",
],
},
"nenhum": {"down": [], "up": [], "right": []},
}

# ---------------- ROUPAS (tronco, linhas 11..15) ----------------
OUTFIT_ROW0 = 11
OUTFIT = {
"tunica": {
"down": ["..OCCCCCCCCCCO..", "..OCcCCKKCCcCO..", "....OAAAAAAO...."],
"up":   ["..OCCCCCCCCCCO..", "..OCcCCCCCCcCO..", "....OAAAAAAO...."],
"right":["....OCCCCCCO....", "....OCCcCCCO....", "....OAOSSOAO...."],
},
"manto": {
"down": ["..OCCCCKKCCCCO..", "..OCcCCAACCcCO..", "..OSOCCAACCOSO..", "...OcCCAACCcO...", "...OOOOOOOOOO..."],
"up":   ["..OCCCCCCCCCCO..", "..OCcCCCCCCcCO..", "..OSOCCCCCCOSO..", "...OcCCCCCCcO...", "...OOOOOOOOOO..."],
"right":["....OCCCCCCO....", "....OCCcCCCO....", "....OCOSSOCO....", "....OcCCCCcO....", "....OOOOOOOO...."],
},
"armadura": {
"down": ["..OAACCCCCCAAO..", "..OCcCKKKKCcCO..", "..OSOcAAAAcOSO.."],
"up":   ["..OAACCCCCCAAO..", "..OCcCCCCCCcCO..", "..OSOcAAAAcOSO.."],
"right":["....OAACCCCO....", "....OCCcKCCO....", "....OAOSSOAO...."],
},
"colete": {
"down": ["..OCKCSSSSCKCO..", "..OCcCSSSSCcCO..", "....OAAAAAAO...."],
"up":   ["..OCCCCCCCCCCO..", "..OCcCCCCCCcCO..", "....OAAAAAAO...."],
"right":["....OCCCSSSO....", "....OCCcSSSO....", "....OAOSSOAO...."],
},
}

# ---------------- ACESSÓRIOS ----------------
# ("front"=desenhado por cima de tudo, "back"=por trás do corpo)
ACCESSORY = {
"cachecol": {
"front": {
 "down": {10:"...OGGGGGGGGO...", 11:"...OgGGGGGGgO...", 12:"..........OGO...", 13:"..........OgO..."},
 "up":   {10:"...OGGGGGGGGO...", 11:"...OgGGGGGGgO..."},
 "right":{10:"....OGGGGGGO....", 11:"....OgGGGGgO....", },
},
"back": {
 "right":{11:".OGGO...........", 12:"OGgO............", 13:"OO.............."},
 "up":   {12:"....OGGO........", 13:"....OggO........", 14:"....OOOO........"},
},
},
"capa": {
"front": {"up": {11:"..OGGGGGGGGGGO..", 12:"..OGgGGGGGGgGO..", 13:"..OGgGGGGGGgGO..", 14:"..OgggggggggggO.", 15:"..OOOOOOOOOOOO.."}},
"back": {
 "down": {11:".OG..........GO.", 12:".OG..........GO.", 13:".Og..........gO.", 14:".OOO........OOO."},
 "right":{10:"...OO...........", 11:"..OGGO..........", 12:".OGGgO..........", 13:".OGggO..........", 14:".OOOOO.........."},
},
},
"nenhum": {"front": {}, "back": {}},
}

# ---- v0.1: ajustes (abas acima dos olhos, abertura do capuz maior) ----
HEADWEAR["capuz"]["down"] = [
".......OO.......",
"......OCCO......",
"....OOCCCCOO....",
"...OCCCKCCCCO...",
"..OCCKAAAAACCO..",
"..OCAA....AACO..",
"..OC........CO..",
"..OC........CO..",
"..OcC......CcO..",
"..OccO....OccO..",
"...OOO....OOO...",
]
HEADWEAR["capuz"]["right"] = [
".....OO.........",
"....OCCO........",
"...OCCCCOOO.....",
"..OCCCKCCCCO....",
"..OCCKCCCAAAO...",
"..OCCCCCA.......",
"..OCCCCA........",
"..OCCCC.........",
"..OcCCcO........",
"..OcccO.........",
"..OOOO..........",
]
HEADWEAR["chapeu"] = {
"down": [
"................",
".....OOOOOO.....",
"....OGGYGGGO....",
"...OAAAAAAAAO...",
".OOGGGGGGGGGGOO.",
"..OOggggggggOO..",
],
"up": [
"................",
".....OOOOOO.....",
"....OGGYGGGO....",
"...OAAAAAAAAO...",
".OOGGGGGGGGGGOO.",
"..OOggggggggOO..",
],
"right": [
"................",
"....OOOOOO......",
"...OGYGGGGO.....",
"..OAAAAAAAAO....",
".OGGGGGGGGGGGGO.",
"..OgggggggggOO..",
],
}
HEADWEAR["chapeu_mago"] = {
"down": [
".........OO.....",
".......OOGO.....",
"......OGYGO.....",
".....OAAAAAO....",
".OOGGGGGGGGGGOO.",
"..OOggggggggOO..",
],
"up": [
".........OO.....",
".......OOGO.....",
"......OGYGO.....",
".....OAAAAAO....",
".OOGGGGGGGGGGOO.",
"..OOggggggggOO..",
],
"right": [
"...OO...........",
"...OGOO.........",
"....OGYGO.......",
"...OAAAAAO......",
".OGGGGGGGGGGGGO.",
"..OgggggggggOO..",
],
}
