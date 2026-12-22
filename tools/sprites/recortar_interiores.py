"""Recorta e reduz os móveis das artes de referência dos interiores.

Uso: python tools/sprites/recortar_interiores.py PASTA_DAS_ARTES PASTA_DE_SAIDA
Precisa de opencv. As artes grandes não ficam no repositório; as coordenadas são
da folha de contato, com células de 600x400.
"""
import sys, os
import cv2, numpy as np
from PIL import Image
SRC, OUT = sys.argv[1], sys.argv[2]
K = 140 / 512
# nome: (arquivo, coluna, linha, x1,y1,x2,y2 na folha de contato, modo) modo: g=grabcut, r=retangulo, e=elipse
V, I = 'Vila', 'Igarasselva'
P = {
 # Igarasselva
 'maquinas_mata': (I+'/arcade_igarasselva',0,0,28,116,142,296,'g'),
 'macaco_01': (I+'/arcade_igarasselva',0,0,190,32,410,222,'g'),
 'planta_mata': (I+'/arcade_igarasselva',0,0,124,158,192,222,'g'),
 'lanterna': (I+'/arcade_igarasselva',0,0,126,72,162,122,'g'),
 'tapete_mata': (I+'/arcade_igarasselva',0,0,236,316,364,386,'g'),
 'torre_macaco': (I+'/companheiros_igarasselva',1,0,632,62,772,222,'g'),
 'tanque_sapo': (I+'/companheiros_igarasselva',1,0,1008,182,1172,316,'g'),
 'cesto_bananas': (I+'/companheiros_igarasselva',1,0,626,242,684,308,'g'),
 'bromelia': (I+'/companheiros_igarasselva',1,0,988,136,1070,214,'g'),
 'janela_mata': (I+'/companheiros_igarasselva',1,0,846,48,940,168,'r'),
 'tapete_pata_mata': (I+'/companheiros_igarasselva',1,0,828,316,972,386,'g'),
 'banca_frutas_mata': (I+'/feira_igarasselva',2,0,1250,36,1406,218,'g'),
 'banca_cristais': (I+'/feira_igarasselva',2,0,1408,36,1598,208,'g'),
 'mesa_trilheiro': (I+'/feira_igarasselva',2,0,1590,92,1776,250,'g'),
 'cestos_cacau': (I+'/feira_igarasselva',2,0,1226,182,1378,376,'g'),
 'planta_vermelha': (I+'/feira_igarasselva',2,0,1682,234,1778,380,'g'),
 'pergaminho_mata': (I+'/feira_igarasselva',2,0,1650,48,1748,126,'g'),
 'tapete_feira': (I+'/feira_igarasselva',2,0,1434,314,1566,386,'g'),
 'mural_mata': (I+'/terminal_igarasselva',0,1,264,478,432,602,'r'),
 'janela_onibus_mata': (I+'/terminal_igarasselva',0,1,60,508,218,650,'r'),
 'guiche_mata': (I+'/terminal_igarasselva',0,1,462,496,576,644,'g'),
 'banco_mata': (I+'/terminal_igarasselva',0,1,60,616,178,758,'g'),
 'malas_mata': (I+'/terminal_igarasselva',0,1,438,650,576,758,'g'),
 'bandeirinhas': (I+'/terminal_igarasselva',0,1,72,462,198,496,'r'),
 'vaso_mata': (I+'/terminal_igarasselva',0,1,220,554,272,640,'g'),
 'tapete_terminal_mata': (I+'/terminal_igarasselva',0,1,236,732,362,802,'g'),
 'prateleira_trofeus': (V+'/arcade',0,0,138,36,219,224,'r'),
 'mosaico_estrela': (V+'/arcade',0,0,222,36,386,196,'g'),
 'tapete_estrela': (V+'/arcade',0,0,234,299,371,394,'g'),
 'banqueta': (V+'/arcade',0,0,134,226,177,284,'g'),
 'planta_vaso': (V+'/arcade',0,0,20,293,104,394,'g'),
 'sacos': (V+'/armazem',1,0,626,178,759,318,'g'),
 'caixotes': (V+'/armazem',1,0,712,84,806,246,'g'),
 'mesa_registro': (V+'/armazem',1,0,1006,158,1174,318,'g'),
 'bau_ferro': (V+'/armazem',1,0,1096,280,1177,364,'g'),
 'barril': (V+'/armazem',1,0,936,144,994,224,'g'),
 'tapete_porto': (V+'/armazem',1,0,836,300,964,378,'g'),
 'aquario': (V+'/cabana_pesca',2,0,1620,132,1766,242,'r'),
 'varas': (V+'/cabana_pesca',2,0,1276,90,1318,314,'g'),
 'bancada_peixe': (V+'/cabana_pesca',2,0,1308,150,1454,252,'g'),
 'peixes_corda': (V+'/cabana_pesca',2,0,1658,38,1740,124,'g'),
 'covos': (V+'/cabana_pesca',2,0,1692,203,1782,380,'g'),
 'janela_lago': (V+'/cabana_pesca',2,0,1416,50,1600,192,'r'),
 'tapete_vermelho': (V+'/cabana_pesca',2,0,1432,286,1568,390,'g'),
 'tear': (V+'/casa_leste',0,1,62,458,218,700,'g'),
 'prateleira_tecidos': (V+'/casa_leste',0,1,200,460,362,596,'r'),
 'manequim': (V+'/casa_leste',0,1,358,508,410,676,'g'),
 'mesa_costura': (V+'/casa_leste',0,1,404,540,548,702,'g'),
 'cesto_la': (V+'/casa_leste',0,1,26,653,152,757,'g'),
 'tapete_lilas': (V+'/casa_leste',0,1,264,730,338,816,'g'),
 'mesa_mapa': (V+'/casa_oeste',1,1,622,566,836,750,'g'),
 'telescopio': (V+'/casa_oeste',1,1,942,530,1018,654,'g'),
 'janela_azul': (V+'/casa_oeste',1,1,842,460,1042,578,'g'),
 'comoda_barco': (V+'/casa_oeste',1,1,1026,496,1177,674,'g'),
 'prateleira_livros': (V+'/casa_oeste',1,1,665,460,847,564,'g'),
 'tapete_azul': (V+'/casa_oeste',1,1,864,730,938,816,'g'),
 'cama_verde': (V+'/casa_sul',2,1,1228,533,1404,730,'g'),
 'bau_madeira': (V+'/casa_sul',2,1,1232,688,1320,766,'g'),
 'tapete_sol': (V+'/casa_sul',2,1,1418,598,1628,726,'g'),
 'estante_vasos': (V+'/casa_sul',2,1,1684,496,1772,608,'g'),
 'mochila': (V+'/casa_sul',2,1,1650,590,1720,664,'g'),
 'estandarte': (V+'/casa_sul',2,1,1374,460,1450,564,'g'),
 'fogao_barro': (V+'/casa_zefinha',0,2,28,858,203,1058,'g'),
 'mesa_xadrez': (V+'/casa_zefinha',0,2,102,1028,294,1164,'g'),
 'porta_horta': (V+'/casa_zefinha',0,2,300,882,428,1020,'r'),
 'prateleira_barro': (V+'/casa_zefinha',0,2,156,876,302,976,'g'),
 'armario_pote': (V+'/casa_zefinha',0,2,424,938,577,1082,'g'),
 'cama_dourada': (V+'/companheiros',1,2,724,968,836,1068,'g'),
 'cama_gato': (V+'/companheiros',1,2,854,962,964,1068,'g'),
 'casinha_palha': (V+'/companheiros',1,2,964,942,1088,1068,'g'),
 'prateleira_racao': (V+'/companheiros',1,2,628,950,722,1150,'g'),
 'cesta_brinquedos': (V+'/companheiros',1,2,1090,1062,1180,1184,'g'),
 'tapete_pata': (V+'/companheiros',1,2,788,1096,1010,1204,'g'),
 'estandarte_pata': (V+'/companheiros',1,2,870,870,936,970,'g'),
 'fornalha': (V+'/ferraria',2,2,1276,854,1414,1042,'g'),
 'bigorna': (V+'/ferraria',2,2,1510,982,1652,1078,'g'),
 'bancada_ferro': (V+'/ferraria',2,2,1666,1056,1772,1174,'g'),
 'armas_parede': (V+'/ferraria',2,2,1466,886,1567,980,'g'),
 'lancas': (V+'/ferraria',2,2,1692,932,1773,1058,'g'),
 'carvao': (V+'/ferraria',2,2,1228,1008,1332,1108,'g'),
 'tina': (V+'/ferraria',2,2,1243,1103,1330,1178,'g'),
 'tapete_ferraria': (V+'/ferraria',2,2,1442,1132,1562,1210,'g'),
 'janela_estufa': (V+'/laboratorio',0,3,178,1283,412,1416,'g'),
 'bancada_livro': (V+'/laboratorio',0,3,174,1408,392,1502,'g'),
 'alambique': (V+'/laboratorio',0,3,386,1340,542,1504,'g'),
 'cristal_verde': (V+'/laboratorio',0,3,30,1400,106,1496,'g'),
 'canteiro_pimenta': (V+'/laboratorio',0,3,28,1486,140,1620,'g'),
 'canteiro_lavanda': (V+'/laboratorio',0,3,456,1476,572,1618,'g'),
 'tapete_folha': (V+'/laboratorio',0,3,242,1550,360,1626,'g'),
 'caixa_mercado': (V+'/mercado',1,3,760,1284,1044,1452,'g'),
 'frutas_esq': (V+'/mercado',1,3,626,1365,792,1575,'g'),
 'frutas_dir': (V+'/mercado',1,3,1040,1390,1177,1628,'g'),
 'tapete_mercado': (V+'/mercado',1,3,840,1548,964,1626,'g'),
 'guiche': (V+'/terminal',2,3,1252,1322,1394,1528,'g'),
 'vista_onibus': (V+'/terminal',2,3,1402,1335,1612,1490,'r'),
 'banco_verde': (V+'/terminal',2,3,1658,1428,1780,1568,'g'),
 'relogio': (V+'/terminal',2,3,1670,1306,1740,1404,'g'),
 'malas': (V+'/terminal',2,3,1712,1546,1782,1644,'g'),
 'tapete_onibus': (V+'/terminal',2,3,1430,1548,1572,1642,'g'),
}
POLY = {
 'torre_macaco': [(636, 172), (650, 164), (672, 162), (690, 168), (694, 176), (690, 184), (676, 190), (676, 198), (692, 200), (690, 100), (656, 96), (650, 86), (662, 82), (700, 80), (724, 86), (726, 92), (716, 98), (704, 102), (704, 196), (718, 202), (718, 212), (702, 220), (672, 222), (654, 216), (654, 192), (640, 186), (636, 180)],
 'banca_frutas_mata': [(1268, 42), (1330, 52), (1366, 58), (1392, 76), (1398, 82), (1398, 96), (1380, 100), (1384, 112), (1386, 174), (1386, 214), (1330, 212), (1310, 200), (1310, 160), (1270, 156), (1268, 122), (1296, 108), (1300, 98), (1270, 76), (1250, 54)],
 'mesa_trilheiro': [(1588, 156), (1594, 148), (1594, 110), (1606, 98), (1612, 94), (1626, 98), (1636, 108), (1638, 140), (1648, 142), (1656, 134), (1668, 134), (1676, 146), (1690, 146), (1700, 138), (1710, 140), (1714, 126), (1722, 118), (1734, 126), (1738, 156), (1744, 164), (1740, 182), (1732, 190), (1736, 226), (1720, 234), (1698, 232), (1694, 212), (1642, 214), (1636, 208), (1592, 206), (1592, 166)],
 'malas_mata': [(442, 706), (456, 702), (456, 688), (470, 684), (470, 660), (486, 656), (492, 650), (502, 652), (506, 658), (520, 662), (522, 682), (540, 684), (556, 688), (564, 700), (562, 712), (570, 724), (568, 764), (500, 764), (498, 750), (442, 746)],
 'banco_mata': [(70, 656), (136, 632), (142, 638), (142, 656), (174, 654), (174, 662), (170, 700), (162, 700), (160, 688), (118, 716), (116, 754), (106, 754), (104, 714), (88, 708), (86, 696), (72, 690)],
 'bromelia': [(984, 186), (998, 176), (992, 164), (1014, 164), (1002, 140), (1012, 148), (1022, 158), (1028, 140), (1036, 154), (1050, 142), (1048, 160), (1066, 162), (1050, 172), (1070, 188), (1050, 184), (1056, 198), (1042, 194), (1036, 210), (1028, 198), (1012, 214), (1010, 196), (998, 204), (1002, 186)],
 'fornalha': [(1322, 854), (1360, 854), (1360, 896), (1364, 906), (1386, 912), (1402, 925), (1410, 950), (1410, 1008), (1412, 1010), (1410, 1030), (1398, 1034), (1398, 1040), (1292, 1040), (1290, 1032), (1276, 1028), (1274, 1002), (1274, 950), (1282, 925), (1298, 912), (1316, 906), (1318, 896)],
 'tear': [(86, 460), (98, 460), (98, 466), (178, 466), (178, 460), (196, 460), (198, 538), (198, 552), (210, 552), (212, 562), (198, 564), (200, 604), (212, 604), (214, 612), (204, 618), (216, 622), (214, 688), (202, 688), (200, 700), (186, 700), (186, 684), (110, 684), (110, 650), (76, 650), (66, 640), (66, 622), (76, 618), (66, 614), (66, 604), (78, 602), (78, 562), (66, 562), (66, 554), (78, 550), (80, 538), (86, 536)],
 'mesa_mapa': [(645, 566), (668, 566), (674, 588), (678, 570), (688, 570), (700, 578), (790, 574), (806, 578), (812, 600), (828, 632), (834, 662), (834, 676), (822, 680), (820, 734), (804, 734), (800, 690), (722, 690), (724, 750), (706, 750), (704, 734), (684, 734), (680, 750), (672, 738), (664, 700), (656, 690), (654, 732), (642, 734), (640, 690), (632, 680), (630, 660), (644, 606), (636, 600), (640, 588), (646, 588)],
 'mesa_xadrez': [(110, 1052), (118, 1046), (196, 1034), (250, 1030), (258, 1034), (290, 1080), (294, 1096), (286, 1102), (286, 1132), (276, 1132), (278, 1148), (262, 1144), (258, 1136), (232, 1136), (228, 1150), (216, 1140), (210, 1154), (202, 1156), (194, 1138), (180, 1158), (170, 1162), (166, 1148), (154, 1150), (152, 1136), (136, 1148), (124, 1148), (122, 1138), (110, 1136), (116, 1108), (114, 1094), (124, 1090), (118, 1068), (112, 1064)],
 'mesa_registro': [(1074, 160), (1082, 160), (1110, 158), (1114, 160), (1130, 198), (1148, 180), (1152, 190), (1142, 214), (1168, 216), (1170, 254), (1162, 258), (1162, 282), (1104, 282), (1100, 284), (1100, 304), (1052, 304), (1050, 290), (1028, 262), (1028, 314), (1014, 314), (1012, 258), (1008, 250), (1010, 216), (1022, 214), (1026, 206), (1034, 206), (1038, 214), (1062, 214), (1062, 194), (1074, 170)],
 'cama_verde': [(1242, 552), (1248, 556), (1256, 572), (1270, 552), (1288, 544), (1288, 530), (1298, 530), (1300, 572), (1320, 570), (1330, 600), (1334, 608), (1390, 616), (1400, 650), (1404, 665), (1390, 700), (1388, 732), (1376, 732), (1370, 724), (1330, 716), (1330, 690), (1282, 690), (1274, 680), (1276, 650), (1240, 652), (1240, 560)],
 'tina': [(1246, 1108), (1328, 1108), (1328, 1156), (1326, 1178), (1312, 1178), (1310, 1160), (1262, 1160), (1262, 1178), (1250, 1178), (1246, 1156), (1242, 1150)],
 'bigorna': [(1510, 992), (1540, 986), (1582, 986), (1604, 994), (1604, 1000), (1614, 1000), (1620, 994), (1622, 1002), (1616, 1022), (1626, 1020), (1646, 1026), (1652, 1066), (1622, 1068), (1608, 1058), (1608, 1076), (1592, 1072), (1592, 1064), (1530, 1072), (1524, 1060), (1524, 1024), (1540, 1020), (1536, 1012), (1512, 1000)],
 'sacos': [(630, 186), (640, 180), (670, 180), (680, 190), (690, 182), (715, 180), (730, 190), (734, 214), (750, 222), (748, 246), (756, 284), (756, 304), (752, 316), (740, 316), (738, 306), (712, 306), (710, 316), (700, 316), (700, 306), (692, 300), (694, 318), (690, 324), (626, 324), (624, 290), (630, 284), (632, 240), (626, 215)],
 'caixotes': [(712, 84), (776, 82), (776, 138), (806, 142), (806, 220), (764, 220), (764, 190), (732, 190), (728, 176), (712, 172)],
 'varas': [(1270, 130), (1284, 104), (1292, 96), (1310, 100), (1312, 150), (1316, 230), (1330, 222), (1330, 232), (1312, 250), (1314, 262), (1334, 256), (1336, 266), (1300, 316), (1288, 318), (1270, 304)],
 'manequim': [(376, 510), (388, 510), (390, 522), (406, 536), (404, 554), (402, 568), (410, 590), (406, 604), (394, 608), (392, 640), (402, 644), (408, 662), (402, 664), (394, 654), (392, 674), (382, 674), (380, 654), (370, 658), (366, 664), (362, 660), (372, 644), (382, 638), (382, 608), (366, 604), (362, 590), (370, 566), (362, 534), (374, 524)],
 'alambique': [(388, 1456), (390, 1436), (392, 1430), (398, 1408), (412, 1406), (420, 1440), (424, 1420), (422, 1366), (440, 1362), (470, 1362), (478, 1350), (488, 1340), (524, 1340), (536, 1360), (536, 1418), (528, 1424), (532, 1446), (540, 1458), (540, 1476), (520, 1480), (470, 1480), (464, 1500), (390, 1502), (388, 1470)],
 'banco_verde': [(1700, 1462), (1712, 1460), (1770, 1484), (1778, 1492), (1768, 1500), (1760, 1544), (1762, 1550), (1748, 1552), (1724, 1556), (1716, 1576), (1704, 1576), (1702, 1556), (1676, 1530), (1676, 1540), (1666, 1542), (1668, 1520), (1662, 1508), (1664, 1500), (1696, 1500)],
 'carvao': [(1234, 1014), (1250, 1006), (1280, 1008), (1290, 1020), (1290, 1036), (1300, 1042), (1322, 1050), (1318, 1068), (1330, 1090), (1326, 1098), (1290, 1100), (1270, 1102), (1262, 1106), (1250, 1104), (1234, 1094), (1228, 1086), (1236, 1078), (1232, 1050)],
 'bancada_ferro': [(1668, 1060), (1764, 1060), (1772, 1114), (1768, 1124), (1734, 1124), (1700, 1150), (1688, 1172), (1674, 1172), (1674, 1124), (1668, 1118)],
 'bancada_peixe': [(1312, 168), (1330, 160), (1350, 162), (1362, 156), (1374, 162), (1374, 180), (1386, 172), (1394, 170), (1394, 152), (1402, 144), (1408, 146), (1414, 160), (1412, 170), (1420, 176), (1444, 186), (1448, 198), (1454, 206), (1446, 212), (1446, 248), (1434, 248), (1430, 240), (1374, 238), (1362, 254), (1330, 250), (1328, 234), (1320, 232), (1310, 206), (1316, 196)],
 'banqueta': [(136, 236), (148, 228), (164, 228), (174, 236), (172, 246), (172, 278), (164, 280), (152, 280), (146, 280), (136, 274), (140, 246)],
 'lancas': [(1698, 974), (1702, 956), (1708, 974), (1714, 976), (1718, 962), (1724, 966), (1718, 950), (1722, 942), (1734, 940), (1736, 934), (1740, 942), (1748, 942), (1752, 934), (1766, 944), (1768, 960), (1760, 966), (1766, 980), (1766, 1036), (1772, 1044), (1770, 1056), (1698, 1056), (1694, 1036), (1698, 1030)],
 'mochila': [(1654, 600), (1662, 592), (1690, 592), (1704, 598), (1708, 612), (1718, 650), (1716, 662), (1694, 664), (1660, 660), (1652, 644), (1656, 612)],
 'bancada_livro': [(180, 1424), (190, 1418), (206, 1420), (216, 1424), (222, 1414), (250, 1404), (262, 1420), (270, 1412), (330, 1412), (340, 1424), (352, 1412), (372, 1424), (372, 1450), (384, 1452), (382, 1464), (372, 1492), (176, 1492), (176, 1460)],
 'barril': [(942, 152), (960, 146), (966, 146), (966, 222), (960, 222), (944, 216), (938, 200), (938, 172)],
}
ESPELHO = {'barril', 'janela_mata'}
CHAVE = {'prateleira_livros', 'prateleira_barro', 'comoda_barco'}
os.makedirs(OUT, exist_ok=True)
SEM_BICHO = {'tanque_sapo': (1080, 244, 1134, 280)}  # vira água; o pet é desenhado no jogo
def cut(name, spec):
    f, c, r, x1, y1, x2, y2, mode = spec
    if name in POLY:
        xs, ys = zip(*POLY[name]); x1, y1, x2, y2 = min(xs)-2, min(ys)-2, max(xs)+2, max(ys)+2; mode = 'p'
    im = cv2.imread(f'{SRC}/{f}.png')[:, :, :3]
    s = 1.28
    if name in SEM_BICHO:
        a1, b1, a2, b2 = SEM_BICHO[name]
        hole = np.zeros(im.shape[:2], np.uint8)
        hole[int((b1-r*416-16)*s):int((b2-r*416-16)*s), int((a1-c*600)*s):int((a2-c*600)*s)] = 255
        im = cv2.inpaint(im, hole, 9, cv2.INPAINT_TELEA)
    X1, X2 = [int(round((x - c * 600) * s)) for x in (x1, x2)]
    Y1, Y2 = [int(round((y - r * 416 - 16) * s)) for y in (y1, y2)]
    pad = 14
    ax, ay, bx, by = max(0, X1-pad), max(0, Y1-pad), min(768, X2+pad), min(512, Y2+pad)
    roi = im[ay:by, ax:bx].copy()
    m = np.zeros(roi.shape[:2], np.uint8)
    rect = (X1-ax, Y1-ay, X2-X1, Y2-Y1)
    if mode == 'p':
        pts = np.array([[(x - c*600)*s - ax, (y - r*416 - 16)*s - ay] for x, y in POLY[name]], np.float32)
        cv2.fillPoly(m, [np.round(pts).astype(np.int32)], 1)
    elif name in CHAVE:
        m[rect[1]:rect[1]+rect[3], rect[0]:rect[0]+rect[2]] = 1
        b_, g_, r_ = [roi[..., i].astype(int) for i in range(3)]
        rosa = (r_ > 150) & (r_ - g_ > 18) & (r_ - g_ < 85) & (abs(g_ - b_) < 34) & (b_ > 95)
        m[cv2.morphologyEx(rosa.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)) > 0] = 0
        m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
    elif mode == 'r':
        m[rect[1]:rect[1]+rect[3], rect[0]:rect[0]+rect[2]] = 1
    else:
        a, b = np.zeros((1, 65)), np.zeros((1, 65))
        cv2.setRNGSeed(7)
        cv2.grabCut(roi, m, rect, a, b, 6, cv2.GC_INIT_WITH_RECT)
        m = ((m == 1) | (m == 3)).astype(np.uint8)
        m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
        n, lab, st, _ = cv2.connectedComponentsWithStats(m)
        if n < 2 or st[1:, 4].max() < 0.2 * rect[2] * rect[3]:
            print('fraco:', name)
            m[:] = 0; m[rect[1]:rect[1]+rect[3], rect[0]:rect[0]+rect[2]] = 1
            n, lab, st, _ = cv2.connectedComponentsWithStats(m)
        big = st[1:, 4].max()
        for i in range(1, n):
            if st[i, 4] < big * .06: m[lab == i] = 0
        # furos por dentro voltam a ser peça
        inv = 1 - m; n, lab, st, _ = cv2.connectedComponentsWithStats(inv)
        for i in range(1, n):
            x, y, w, h, area = st[i]
            if x > 0 and y > 0 and x+w < m.shape[1] and y+h < m.shape[0] and area < (6000 if name.startswith('tapete') else 900): m[lab == i] = 1
    w, h = round(roi.shape[1] * K), round(roi.shape[0] * K)
    alpha = cv2.resize(m.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)
    pre = cv2.resize(roi.astype(np.float32) * m[..., None], (w, h), interpolation=cv2.INTER_AREA) / np.maximum(alpha, .01)[..., None]
    rgb = np.clip(pre, 0, 255).astype(np.uint8)[:, :, ::-1]
    out = np.dstack([rgb, np.where(alpha >= .5, 255, 0).astype(np.uint8)])
    img = Image.fromarray(out, 'RGBA')
    q = img.convert('RGB').quantize(28, dither=0).convert('RGB'); q.putalpha(img.getchannel('A')); img = q
    img = img.crop(img.getchannel('A').getbbox())
    if name in ESPELHO:
        two = Image.new('RGBA', (img.width*2-1, img.height)); two.paste(img.transpose(0), (img.width-1, 0)); two.paste(img, (0, 0)); img = two
    # contorno escuro de 1 px
    if mode != 'r':
        big = Image.new('RGBA', (img.width+2, img.height+2)); big.paste(img, (1, 1), img)
        A = np.array(big); al = A[..., 3] > 0; e = al.copy()
        e[1:] |= al[:-1]; e[:-1] |= al[1:]; e[:, 1:] |= al[:, :-1]; e[:, :-1] |= al[:, 1:]
        A[e & ~al] = (35, 26, 48, 255); A[~e] = 0; img = Image.fromarray(A)
    img.save(f'{OUT}/{name}.png'); return img
only = sys.argv[4:] if len(sys.argv) > 4 else list(P)
ims = [(n, cut(n, P[n])) for n in only]
W = 620; x = y = 4; rowh = 0
sheet = Image.new('RGB', (W, 1000), '#8a9a8a')
for n, i in ims:
    if x + i.width > W: x = 4; y += rowh + 4; rowh = 0
    sheet.paste(i, (x, y), i); x += i.width + 5; rowh = max(rowh, i.height)
sheet = sheet.crop((0, 0, W, y + rowh + 4)); sheet.resize((W*3, sheet.height*3), 0).save(sys.argv[3])
print(sheet.size)
