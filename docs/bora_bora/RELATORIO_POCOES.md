# Relatório das poções e correspondência com os selos

Gerado por `tools/gera_selos.py`. Não edite à mão.

## Como as poções funcionam hoje

As poções não têm ID próprio: cada uma dos cinco atalhos é uma receita `essência + segunda essência + catalisador`.
São 10 essências puras e 90 pares ordenados, com 3 catalisadores: 300 receitas e 23 famílias de efeito.

| Campo | Valor atual, igual para todas |
|---|---|
| Cargas | 3 por preparo |
| Duração | 20 s × catalisador × Inteligência |
| Recarga | 30 s × catalisador, por atalho |
| Acúmulo | 2 efeitos ao mesmo tempo; repetir o mesmo atalho renova o efeito |
| Intensidade | catalisador × afinidade × Inteligência; receita pura × 1.25 |
| Condição | estar no mundo, de pé, com carga e sem recarga |
| Alvo | o próprio jogador; as explosões atingem criaturas no raio e com visão livre |
| Persistência | cargas e efeitos ativos ficam na ficha; a recarga é só da sessão; cair apaga os efeitos |
| Partículas | anel `drink` na cor do elemento, com o raio da explosão |
| Origem | achados pelo mapa, baús, missões, lojas e preparo com ingredientes |
| Alcoolismo | +30 de energia de arma por uso, igual para todas |

Não existe poção de mana nem poção que cause efeito negativo no próprio jogador, fora o Gigantismo (velocidade menor).
Comidas, ingredientes, peixes e materiais não são poções e não mudam. Nenhum baú, loja, missão ou criatura entrega poção pronta.

## Os 95 selos

| Selo | Rótulo | Raridade | Moedas | Família de efeito | Receita antiga | Efeito base | Duração | Recarga | Mesmo efeito que |
|---|---|---|---|---|---|---|---|---|---|
| selo_01 | Pitú | Comum | 10 | Raiz Carmim | Raiz Carmim + Brasa Viva | ataque +33.8%; dá o elemento à arma | 16 s | 30 s |  |
| selo_07 | Famosinha de Itambé | Comum | 11 | Concha Azul | Concha Azul + Âmbar Denso | vida +2.8%/s | 30 s | 30 s |  |
| selo_09 | Engenho Praia | Comum | 12 | Sal de Vento | Sal de Vento + Gota de Sereno | velocidade +31.2% | 20 s | 19.5 s |  |
| selo_11 | Matuta | Comum | 13 | Cogumelo Âmbar | Cogumelo Âmbar + Âmbar Denso | escudo 28.1% da vida | 30 s | 30 s |  |
| selo_17 | Jureminha | Comum | 14 | Semente-Faísca | Semente-Faísca + Brasa Viva | cadência +42.2%; dá o elemento à arma | 16 s | 30 s |  |
| selo_19 | Gregório | Comum | 15 | Raiz Carmim | Raiz Carmim + Âmbar Denso | ataque +22.5%; dá o elemento à arma | 30 s | 30 s |  |
| selo_21 | São Paulo | Comum | 16 | Raiz Carmim | Raiz Carmim + Gota de Sereno | ataque +25%; dá o elemento à arma | 20 s | 19.5 s |  |
| selo_25 | D'dil | Comum | 17 | Concha Azul | Concha Azul + Brasa Viva | vida +4.2%/s | 16 s | 30 s |  |
| selo_27 | Colonial | Comum | 18 | Concha Azul | Concha Azul + Gota de Sereno | vida +3.1%/s | 20 s | 19.5 s |  |
| selo_33 | Engenho Bahia | Comum | 19 | Folha Lunar | Folha Lunar + Âmbar Denso | vida +1.1%/s; bloqueio +13.5% | 30 s | 30 s |  |
| selo_39 | Mangueira | Comum | 20 | Folha Lunar | Folha Lunar + Brasa Viva | vida +1.7%/s; bloqueio +20.2% | 16 s | 30 s |  |
| selo_41 | 51 | Comum | 21 | Folha Lunar | Folha Lunar + Gota de Sereno | vida +1.2%/s; bloqueio +15% | 20 s | 19.5 s |  |
| selo_43 | Corote | Comum | 22 | Baga Noturna | Baga Noturna + Âmbar Denso | visão das criaturas -50.6%; crítico +9% | 30 s | 30 s |  |
| selo_51 | Catuaba Selvagem | Comum | 23 | Baga Noturna | Baga Noturna + Brasa Viva | visão das criaturas -75.9%; crítico +13.5% | 16 s | 30 s |  |
| selo_53 | Cynar | Comum | 24 | Flor Dourada | Flor Dourada + Âmbar Denso | crítico +13.5%; dá o elemento à arma | 30 s | 30 s |  |
| selo_57 | Presidente | Comum | 25 | Flor Dourada | Flor Dourada + Brasa Viva | crítico +20.2%; dá o elemento à arma | 16 s | 30 s |  |
| selo_59 | São João da Barra | Comum | 26 | Sal de Vento | Sal de Vento + Âmbar Denso | velocidade +28.1% | 30 s | 30 s |  |
| selo_67 | Skol | Comum | 27 | Sal de Vento | Sal de Vento + Brasa Viva | velocidade +42.2% | 16 s | 30 s |  |
| selo_71 | Devassa | Comum | 28 | Semente-Faísca | Semente-Faísca + Âmbar Denso | cadência +28.1%; dá o elemento à arma | 30 s | 30 s |  |
| selo_73 | Cantina da Serra | Comum | 29 | Semente-Faísca | Semente-Faísca + Gota de Sereno | cadência +31.2%; dá o elemento à arma | 20 s | 19.5 s |  |
| selo_77 | Daboa | Comum | 30 | Mineral Cinza | Mineral Cinza + Âmbar Denso | bloqueio +33.8% | 30 s | 30 s |  |
| selo_79 | Slova Tradicional | Comum | 31 | Mineral Cinza | Mineral Cinza + Brasa Viva | bloqueio +50.6% | 16 s | 30 s |  |
| selo_81 | Slova Maracujá | Comum | 32 | Mineral Cinza | Mineral Cinza + Gota de Sereno | bloqueio +37.5% | 20 s | 19.5 s |  |
| selo_83 | Slova Kiwi | Comum | 33 | Cogumelo Âmbar | Cogumelo Âmbar + Brasa Viva | escudo 42.2% da vida | 16 s | 30 s |  |
| selo_91 | Valoff | Comum | 34 | Cogumelo Âmbar | Cogumelo Âmbar + Gota de Sereno | escudo 31.2% da vida | 20 s | 19.5 s |  |
| selo_93 | Bolvana | Comum | 35 | Cristal Violeta | Cristal Violeta + Âmbar Denso | lentidão da arma 1.5 s; dá o elemento à arma | 30 s | 30 s |  |
| selo_95 | Natasha | Comum | 36 | Cristal Violeta | Cristal Violeta + Brasa Viva | lentidão da arma 1.5 s; dá o elemento à arma | 16 s | 30 s |  |
| selo_08 | Tapera | Incomum | 40 | Baga Noturna | Baga Noturna + Gota de Sereno | visão das criaturas -56.2%; crítico +10% | 20 s | 19.5 s |  |
| selo_18 | Maribondo | Incomum | 41 | Flor Dourada | Flor Dourada + Gota de Sereno | crítico +15%; dá o elemento à arma | 20 s | 19.5 s |  |
| selo_22 | Cigana | Incomum | 42 | Cristal Violeta | Cristal Violeta + Gota de Sereno | lentidão da arma 1.5 s; dá o elemento à arma | 20 s | 19.5 s |  |
| selo_26 | Ypióca | Incomum | 43 | Regeneração | Concha Azul + Folha Lunar + Âmbar Denso | vida +4%/s; cura 27% na hora | 30 s | 30 s |  |
| selo_42 | Velho Barreiro | Incomum | 44 | Regeneração | Concha Azul + Folha Lunar + Brasa Viva | vida +6.1%/s; cura 40.5% na hora | 16 s | 30 s |  |
| selo_52 | Jurupinga | Incomum | 45 | Regeneração | Concha Azul + Folha Lunar + Gota de Sereno | vida +4.5%/s; cura 30% na hora | 20 s | 19.5 s |  |
| selo_56 | Dreher | Incomum | 46 | Plasma | Raiz Carmim + Semente-Faísca + Âmbar Denso | ataque +36%; dá o elemento à arma; cadência +9% | 30 s | 30 s |  |
| selo_58 | Domus | Incomum | 47 | Plasma | Raiz Carmim + Semente-Faísca + Brasa Viva | ataque +54%; dá o elemento à arma; cadência +13.5% | 16 s | 30 s |  |
| selo_60 | Old Eight | Incomum | 48 | Plasma | Raiz Carmim + Semente-Faísca + Gota de Sereno | ataque +40%; dá o elemento à arma; cadência +10% | 20 s | 19.5 s |  |
| selo_66 | Brahma | Incomum | 49 | Magma | Raiz Carmim + Cogumelo Âmbar + Âmbar Denso | ataque +18%; dá o elemento à arma; explosão 5.4 em raio 60, empurrão 8 | 30 s | 30 s |  |
| selo_68 | Antarctica | Incomum | 50 | Magma | Raiz Carmim + Cogumelo Âmbar + Brasa Viva | ataque +27%; dá o elemento à arma; explosão 8.1 em raio 60, empurrão 8 | 16 s | 30 s |  |
| selo_70 | Itaipava | Incomum | 51 | Magma | Raiz Carmim + Cogumelo Âmbar + Gota de Sereno | ataque +20%; dá o elemento à arma; explosão 6 em raio 60, empurrão 8 | 20 s | 19.5 s |  |
| selo_72 | Original | Incomum | 52 | Gigantismo | Raiz Carmim + Folha Lunar + Âmbar Denso | ataque +36%; dá o elemento à arma; velocidade -9%; aparência: gigante | 30 s | 30 s |  |
| selo_74 | Sangue de Boi | Incomum | 53 | Gigantismo | Raiz Carmim + Folha Lunar + Brasa Viva | ataque +54%; dá o elemento à arma; velocidade -13.5%; aparência: gigante | 16 s | 30 s |  |
| selo_76 | Caranguejo | Incomum | 54 | Gigantismo | Raiz Carmim + Folha Lunar + Gota de Sereno | ataque +40%; dá o elemento à arma; velocidade -10%; aparência: gigante | 20 s | 19.5 s |  |
| selo_78 | Gostosa | Incomum | 55 | Meio Sumido | Raiz Carmim + Concha Azul + Âmbar Denso | ataque +18%; dá o elemento à arma; visão das criaturas -31.5%; aparência: fantasma | 30 s | 30 s |  |
| selo_80 | Slova Limão | Incomum | 56 | Meio Sumido | Raiz Carmim + Concha Azul + Brasa Viva | ataque +27%; dá o elemento à arma; visão das criaturas -47.2%; aparência: fantasma | 16 s | 30 s |  |
| selo_82 | Slova Blueberry | Incomum | 57 | Meio Sumido | Raiz Carmim + Concha Azul + Gota de Sereno | ataque +20%; dá o elemento à arma; visão das criaturas -35%; aparência: fantasma | 20 s | 19.5 s |  |
| selo_84 | Slova Frutas Vermelhas | Incomum | 58 | Cadê Eu? | Concha Azul + Baga Noturna + Âmbar Denso | vida +2.2%/s; bloqueio +18%; aparência: copias | 30 s | 30 s |  |
| selo_92 | Russov | Incomum | 59 | Cadê Eu? | Concha Azul + Baga Noturna + Brasa Viva | vida +3.4%/s; bloqueio +27%; aparência: copias | 16 s | 30 s |  |
| selo_94 | Orloff | Incomum | 60 | Cadê Eu? | Concha Azul + Baga Noturna + Gota de Sereno | vida +2.5%/s; bloqueio +20%; aparência: copias | 20 s | 19.5 s |  |
| selo_06 | Triumpho | Raro | 65 | Choque Térmico | Raiz Carmim + Cristal Violeta + Âmbar Denso | ataque +18%; dá o elemento à arma; explosão 3.6 em raio 70, empurrão 8, atordoa 1.5 s | 30 s | 30 s |  |
| selo_13 | Serra Limpa | Raro | 67 | Choque Térmico | Raiz Carmim + Cristal Violeta + Brasa Viva | ataque +27%; dá o elemento à arma; explosão 5.4 em raio 70, empurrão 8, atordoa 1.5 s | 16 s | 30 s |  |
| selo_14 | Serra Preta | Raro | 69 | Choque Térmico | Raiz Carmim + Cristal Violeta + Gota de Sereno | ataque +20%; dá o elemento à arma; explosão 4 em raio 70, empurrão 8, atordoa 1.5 s | 20 s | 19.5 s |  |
| selo_16 | Turmalina da Serra | Raro | 71 | Tempestade | Concha Azul + Semente-Faísca + Âmbar Denso | vida +2.2%/s; explosão 4.5 em raio 95, empurrão 8 | 30 s | 30 s |  |
| selo_20 | Boa do Brejo | Raro | 73 | Tempestade | Concha Azul + Semente-Faísca + Brasa Viva | vida +3.4%/s; explosão 6.75 em raio 95, empurrão 8 | 16 s | 30 s |  |
| selo_24 | Vitória | Raro | 75 | Tempestade | Concha Azul + Semente-Faísca + Gota de Sereno | vida +2.5%/s; explosão 5 em raio 95, empurrão 8 | 20 s | 19.5 s |  |
| selo_29 | Abaíra | Raro | 77 | Eclipse | Flor Dourada + Baga Noturna + Âmbar Denso | crítico +28.8%; dá o elemento à arma | 30 s | 30 s |  |
| selo_30 | Serra das Almas | Raro | 79 | Eclipse | Flor Dourada + Baga Noturna + Brasa Viva | crítico +43.2%; dá o elemento à arma | 16 s | 30 s |  |
| selo_31 | Rio do Engenho | Raro | 81 | Eclipse | Flor Dourada + Baga Noturna + Gota de Sereno | crítico +32%; dá o elemento à arma | 20 s | 19.5 s |  |
| selo_34 | Samanaú | Raro | 83 | Armadura Viva | Cogumelo Âmbar + Folha Lunar + Âmbar Denso | escudo 40.5% da vida; bloqueio +27% | 30 s | 30 s |  |
| selo_35 | Extrema | Raro | 85 | Armadura Viva | Cogumelo Âmbar + Folha Lunar + Brasa Viva | escudo 60.8% da vida; bloqueio +40.5% | 16 s | 30 s |  |
| selo_36 | Gogó da Ema | Raro | 87 | Armadura Viva | Cogumelo Âmbar + Folha Lunar + Gota de Sereno | escudo 45% da vida; bloqueio +30% | 20 s | 19.5 s |  |
| selo_40 | Vale do Riachão | Raro | 89 | Tornado Flamejante | Sal de Vento + Raiz Carmim + Âmbar Denso | velocidade +22.5%; explosão 3.6 em raio 80, empurrão 45 | 30 s | 30 s |  |
| selo_44 | Sagatiba | Raro | 91 | Tornado Flamejante | Sal de Vento + Raiz Carmim + Brasa Viva | velocidade +33.8%; explosão 5.4 em raio 80, empurrão 45 | 16 s | 30 s |  |
| selo_45 | Salinas | Raro | 93 | Tornado Flamejante | Sal de Vento + Raiz Carmim + Gota de Sereno | velocidade +25%; explosão 4 em raio 80, empurrão 45 | 20 s | 19.5 s |  |
| selo_46 | Seleta | Raro | 95 | Nevasca | Cristal Violeta + Sal de Vento + Âmbar Denso | lentidão da arma 1.5 s; dá o elemento à arma; explosão 1.8 em raio 105, empurrão 8, lentidão 4 s | 30 s | 30 s |  |
| selo_47 | Germana | Raro | 97 | Nevasca | Cristal Violeta + Sal de Vento + Brasa Viva | lentidão da arma 1.5 s; dá o elemento à arma; explosão 2.7 em raio 105, empurrão 8, lentidão 4 s | 16 s | 30 s |  |
| selo_54 | Campari | Raro | 99 | Nevasca | Cristal Violeta + Sal de Vento + Gota de Sereno | lentidão da arma 1.5 s; dá o elemento à arma; explosão 2 em raio 105, empurrão 8, lentidão 4 s | 20 s | 19.5 s |  |
| selo_55 | Underberg | Raro | 101 | Magnetismo | Mineral Cinza + Semente-Faísca + Âmbar Denso | bloqueio +45%; explosão 1.8 em raio 110, empurrão -40 | 30 s | 30 s |  |
| selo_61 | Red Label | Raro | 103 | Magnetismo | Mineral Cinza + Semente-Faísca + Brasa Viva | bloqueio +67.5%; explosão 2.7 em raio 110, empurrão -40 | 16 s | 30 s |  |
| selo_65 | Smirnoff | Raro | 105 | Magnetismo | Mineral Cinza + Semente-Faísca + Gota de Sereno | bloqueio +50%; explosão 2 em raio 110, empurrão -40 | 20 s | 19.5 s |  |
| selo_69 | Heineken | Raro | 107 | Regeneração | Concha Azul + Folha Lunar + Âmbar Denso | vida +4%/s; cura 27% na hora | 30 s | 30 s | Ypióca |
| selo_75 | Quinta do Morgado | Raro | 109 | Armadura Viva | Cogumelo Âmbar + Folha Lunar + Âmbar Denso | escudo 40.5% da vida; bloqueio +27% | 30 s | 30 s | Samanaú |
| selo_85 | Absolut | Raro | 111 | Eclipse | Flor Dourada + Baga Noturna + Brasa Viva | crítico +43.2%; dá o elemento à arma | 16 s | 30 s | Serra das Almas |
| selo_88 | Bacardí | Raro | 113 | Plasma | Raiz Carmim + Semente-Faísca + Brasa Viva | ataque +54%; dá o elemento à arma; cadência +13.5% | 16 s | 30 s | Domus |
| selo_02 | Pitú Gold | Épico | 140 | Plasma | Raiz Carmim + Semente-Faísca + Brasa Viva | ataque +54%; dá o elemento à arma; cadência +13.5% | 16 s | 30 s | Domus |
| selo_04 | Carvalheira | Épico | 145 | Magma | Raiz Carmim + Cogumelo Âmbar + Brasa Viva | ataque +27%; dá o elemento à arma; explosão 8.1 em raio 60, empurrão 8 | 16 s | 30 s | Antarctica |
| selo_05 | Sanhaçu | Épico | 150 | Choque Térmico | Raiz Carmim + Cristal Violeta + Brasa Viva | ataque +27%; dá o elemento à arma; explosão 5.4 em raio 70, empurrão 8, atordoa 1.5 s | 16 s | 30 s | Serra Limpa |
| selo_12 | Triunfo | Épico | 155 | Tempestade | Concha Azul + Semente-Faísca + Brasa Viva | vida +3.4%/s; explosão 6.75 em raio 95, empurrão 8 | 16 s | 30 s | Boa do Brejo |
| selo_15 | Volúpia | Épico | 160 | Regeneração | Concha Azul + Folha Lunar + Brasa Viva | vida +6.1%/s; cura 40.5% na hora | 16 s | 30 s | Velho Barreiro |
| selo_23 | Baraúna | Épico | 165 | Eclipse | Flor Dourada + Baga Noturna + Brasa Viva | crítico +43.2%; dá o elemento à arma | 16 s | 30 s | Serra das Almas |
| selo_28 | Ypióca 150 | Épico | 170 | Armadura Viva | Cogumelo Âmbar + Folha Lunar + Brasa Viva | escudo 60.8% da vida; bloqueio +40.5% | 16 s | 30 s | Extrema |
| selo_32 | Matriarca | Épico | 175 | Tornado Flamejante | Sal de Vento + Raiz Carmim + Brasa Viva | velocidade +33.8%; explosão 5.4 em raio 80, empurrão 45 | 16 s | 30 s | Sagatiba |
| selo_37 | Caraçuípe | Épico | 180 | Nevasca | Cristal Violeta + Sal de Vento + Brasa Viva | lentidão da arma 1.5 s; dá o elemento à arma; explosão 2.7 em raio 105, empurrão 8, lentidão 4 s | 16 s | 30 s | Germana |
| selo_38 | Reserva do Barão | Épico | 185 | Magnetismo | Mineral Cinza + Semente-Faísca + Brasa Viva | bloqueio +67.5%; explosão 2.7 em raio 110, empurrão -40 | 16 s | 30 s | Red Label |
| selo_50 | Nêga Fulô | Épico | 190 | Plasma | Raiz Carmim + Semente-Faísca + Gota de Sereno | ataque +40%; dá o elemento à arma; cadência +10% | 20 s | 19.5 s | Old Eight |
| selo_63 | White Horse | Épico | 195 | Magma | Raiz Carmim + Cogumelo Âmbar + Gota de Sereno | ataque +20%; dá o elemento à arma; explosão 6 em raio 60, empurrão 8 | 20 s | 19.5 s | Itaipava |
| selo_64 | Jack Daniel's | Épico | 200 | Choque Térmico | Raiz Carmim + Cristal Violeta + Gota de Sereno | ataque +20%; dá o elemento à arma; explosão 4 em raio 70, empurrão 8, atordoa 1.5 s | 20 s | 19.5 s | Serra Preta |
| selo_86 | Tanqueray | Épico | 205 | Tempestade | Concha Azul + Semente-Faísca + Gota de Sereno | vida +2.5%/s; explosão 5 em raio 95, empurrão 8 | 20 s | 19.5 s | Vitória |
| selo_87 | Beefeater | Épico | 210 | Regeneração | Concha Azul + Folha Lunar + Gota de Sereno | vida +4.5%/s; cura 30% na hora | 20 s | 19.5 s | Jurupinga |
| selo_89 | José Cuervo | Épico | 215 | Eclipse | Flor Dourada + Baga Noturna + Gota de Sereno | crítico +32%; dá o elemento à arma | 20 s | 19.5 s | Rio do Engenho |
| selo_90 | Ballantine's | Épico | 220 | Armadura Viva | Cogumelo Âmbar + Folha Lunar + Gota de Sereno | escudo 45% da vida; bloqueio +30% | 20 s | 19.5 s | Gogó da Ema |
| selo_03 | Pitú Vitoriosa | Lendário | 300 | Tornado Flamejante | Sal de Vento + Raiz Carmim + Gota de Sereno | velocidade +25%; explosão 4 em raio 80, empurrão 45 | 20 s | 19.5 s | Salinas |
| selo_10 | Carvalheira Extra Premium | Lendário | 325 | Nevasca | Cristal Violeta + Sal de Vento + Gota de Sereno | lentidão da arma 1.5 s; dá o elemento à arma; explosão 2 em raio 105, empurrão 8, lentidão 4 s | 20 s | 19.5 s | Campari |
| selo_48 | Havana | Lendário | 350 | Magnetismo | Mineral Cinza + Semente-Faísca + Gota de Sereno | bloqueio +50%; explosão 2 em raio 110, empurrão -40 | 20 s | 19.5 s | Smirnoff |
| selo_49 | Anísio Santiago | Lendário | 375 | Plasma | Raiz Carmim + Semente-Faísca + Âmbar Denso | ataque +36%; dá o elemento à arma; cadência +9% | 30 s | 30 s | Dreher |
| selo_62 | Black Label | Lendário | 400 | Magma | Raiz Carmim + Cogumelo Âmbar + Âmbar Denso | ataque +18%; dá o elemento à arma; explosão 5.4 em raio 60, empurrão 8 | 30 s | 30 s | Brahma |

## As 300 receitas

Cada receita antiga recebe o selo da mesma família e do mesmo catalisador e guarda a essência principal e a segunda.
Por isso os números não mudam. O mapa completo está em `data/bora_bora/migracao_v1.json`.
