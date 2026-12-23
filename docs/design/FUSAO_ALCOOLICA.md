# Fusão Alcoólica V1.0

Especificação aprovada pelo dono do projeto, com o que já está no jogo e o que ainda espera aprovação.
Estados: ✅ pronto, 🔨 em construção, ⏳ preparado, esperando outra parte do jogo, ❓ valor provisório.

## 1. Ideia

Arma base + materiais + essência + moedas viram uma arma única, com nome, raridade, atributos,
habilidades, aparência, durabilidade, maestria e o nome de quem fez. A arma original é consumida.
Cada arma só pode ser fundida uma vez.

## 2. Raridades

A raridade vem do ofício: o ferreiro sempre faz a maior que já liberou.

| Raridade | Espaços | Moedas | Como libera |
|---|---|---|---|
| Comum | 0 | 200 | desde o começo |
| Rara | 1 | 500 | missão Metal e Essência, ferreiro nível 5 ❓ |
| Épica | 2 | 1000 | missão Duas Almas, ferreiro nível 12 ❓ |
| Lendária | 3 | 3000 | missão Obra-Prima, ferreiro nível 20 e um Rank S |

- Uma habilidade ativa por arma, no máximo. As outras são passivas.
- Uma combinação de dois elementos ocupa dois espaços. A lendária pode ter combinação e mais uma passiva.
- Comum não tem elemento nem habilidade.

Dados em `data/forge_rarities.json`. O campo `pending` lista o que ainda espera aprovação.

## 3. Ofício de ferreiro ✅

- Vai até o nível 20 e não depende do nível de aventura. Fica em `progression.smith`.
- Experiência: fabricar, fundir, desmontar e missões do Ferreiro. O nível `n` pede `20 + 10n` ❓.
- Receitas: pelo nível do ofício, por pergaminho (cada expedição vencida ensina uma) ou por missão.

## 4. Catálogo ✅

- 61 armas: as 27 da vila, sem mudar nenhuma, e 34 novas (6 medievais, 6 mágicas, 6 tecnológicas, 12 cômicas e 4 de chefe).
- 25 materiais: 8 de região, 8 refinados e 9 de chefe. Os das regiões que ainda não abriram têm os dados prontos com `available: false` ⏳.
- Essências são os ingredientes da alquimia, que já têm um elemento cada. Não existe um item novo para isso.
- 23 habilidades em `data/weapon_skills.json`: 11 combinações e 12 individuais.
- O jogo não tem escudo nem armadura para equipar, então os preços de escudo do pedido ficaram de fora.

## 5. Donos das armas ✅

- Cada arma é uma instância em `inventory.weapons`: `{instance_id, def_id, origin}`. Os dois espaços de `equipment.weapons` guardam `instance_id`.
- `origin`: `inicial`, `herdada`, `compra`, `fabrica` ou `fusao`. As duas primeiras vieram de graça e não rendem nada na venda nem na desmontagem.
- Personagem novo começa só com os punhos (desde a v0.90.0, veja `ARSENAL.md`). Quem já jogava recebe uma de cada modelo antigo, porque antes todas eram livres.

## 6. Moedas ✅

- Um ponto só para ganhar (`character.add_coins`) e um só para gastar (`character.spend_coins`, que não gasta nada se faltar saldo).
- Criaturas deixam moedas para quem bateu nelas: 8% da experiência ❓, em dobro nos elites e chefes ❓.
- Preços das armas em `data/weapons.json`; do minério, em `data/materials.json`.
- Reforçar ❓: até +5, cada nível com 5% a mais de dano. Custa 80, 160, 320, 600 e 1000 moedas, mais ferro bruto nos três primeiros e Aço da Vila nos dois últimos. A fusão mantém o reforço; vender e desmontar não devolvem nada dele.
- Para acertar preços, `tests/medir_moedas.tscn` mede quanto cada masmorra rende por dificuldade e nível.

## 7. Chefes e nota da expedição ⏳

Renato, Rita e Malucaca deixam um material por faixa de nota: D/C, B/A e S. A entrada está pronta:
quem calcular a nota emite, no host, uma vez por jogador:

```gdscript
EventBus.expedition_ranked.emit(player_id, expedition_id, "S")
```

A ferraria entrega o material e a missão Obra-Prima avança. Até a nota existir, armas lendárias e de
chefe não podem ser feitas. O Obelisco não tem material próprio na especificação.

## 8. Fusão e forja ✅

- Aba Fundir: arma base, nome, essência principal, habilidades, custo, saldo e a previsão de dano e durabilidade com a variação da forja.
- Tudo é cobrado ao confirmar. A forja paga fica em `inventory.forging`: fechar o jogo no meio não perde nada.
- Minigame de 13 segundos: segurar o fole para manter a temperatura na faixa e martelar uma vez por rodada, em cinco rodadas. Metade da nota vem do calor e metade do martelo.
- O aparelho manda só os toques. O host repete a forja com a mesma semente e calcula a nota, então ela não pode ser inventada.
- No cooperativo, o ferreiro mais experiente da sala define a raridade e assina a arma. Ele ganha a experiência inteira e quem pediu ganha metade.
- Notas ❓: D abaixo de 45, C a partir de 45, B 65, A 80 e S 92.
- A nota muda só o dano e a durabilidade, nunca a raridade: D −5%, C +5%, B +10% ❓, A +15% ❓, S de +20% a +25%, com um visual exclusivo.

## 9. Ataque manual e habilidades ✅

- O personagem só ataca quando o jogador pede: tecla J, botão Atacar ou clique numa criatura. Segurar repete no ritmo da arma. Sem alvo, o golpe sai para onde ele olha.
- A mira continua automática: alvo escolhido, ameaça imediata, mais próximo.
- Companheiros, bigornas e drones continuam lutando sozinhos.
- Tecla K ou o botão Magia usa a habilidade ativa da arma. A recarga fica guardada na arma e só anda com ela na mão.
- Chefes resistem a prender, cegar e enfraquecer na mesma medida em que resistem ao atordoamento.
- Maestria da arma fundida: começa em 0, usa os mesmos degraus da maestria do jogo (10, 30, 70, 150 e 300 vitórias) e dá 8% ❓ de potência às habilidades por degrau. Nunca muda a recarga.
- Os números de quase todas as habilidades são provisórios ❓ e estão em `data/weapon_skills.json`.

## 10. Personalização ✅

- Nome, forma (outro modelo da mesma categoria), cor, cabo, enfeite e efeito. Peças em `data/weapon_looks.json`.
- A cor inicial vem do elemento. Efeitos só combinam com certos elementos, e o Selo de Mestre é exclusivo do rank S.
- A primeira vez é de graça; depois custa 100 moedas ❓. Nada disso muda atributos.

## 11. Armas permanentes

- `"permanent": true` em `data/weapons.json` marca uma arma que não se funde, vende nem desmonta.

## 12. Durabilidade e reparos ✅

- Só as armas fundidas se gastam: até 1 ponto ❓ por ataque, acertando ou não. Armas mais rápidas que um golpe a cada 0,8 s ❓ gastam menos por golpe.
- Estados: Inteira, Usada, Gasta (20% ou menos ❓) e Quebrada. Quebrada ainda ataca, com 25% do dano.
- O botão da arma mostra uma barra e fica vermelho quando ela está gasta. O jogo avisa ao gastar e ao quebrar.
- Conserto por ponto perdido ❓: comum 0,1 moeda, rara 0,2, épica 0,3 e lendária 0,5. Não muda a maestria.

## 13. Venda, desmontagem e baú ✅

- Venda das fundidas com preço fixo por raridade ❓: 60, 150, 300 e 900 moedas. As outras valem 30% ❓ do preço de compra ou do custo de fabricar.
- A desmontagem devolve 40% ❓ dos materiais e dá 20% ❓ da experiência de fazer a arma. Essências e material de chefe da fusão não voltam.
- Armas que vieram de graça (as iniciais e as de campanhas antigas) não rendem nada, a não ser depois de fundidas.
- Arma na mão, na forja ou permanente não pode ser vendida, desmontada nem guardada.
- A verificação do jogo falha se algum ciclo de comprar, fabricar, fundir, vender e desmontar der lucro.
- O baú fica no salão e no armazém da vila: até 200 armas ❓, em `inventory.stored`.

## 14. Trocas entre jogadores ✅

- Na vila, lado a lado: um aperta Usar para convidar e o outro aperta Usar para aceitar. O convite vale 30 segundos.
- Cada um anda com duas armas, então a da mão também entra na oferta.
- Vale trocar armas, materiais e moedas, até 7 tipos de peça por lado.
- Cada mudança na oferta desfaz as duas confirmações, e ninguém confirma uma versão que não viu.
- O host confere tudo de novo na hora e só então move as peças, nos dois lados de uma vez, e salva as duas fichas juntas. Se algo falhar, nada sai do lugar.
- A arma chega igual: mesmo id, ferreiro, data, maestria, durabilidade e recarga.
- Sair da vila ou da sala cancela a troca sem perda.

## 15. O que ainda espera por outras partes

- A nota das expedições, que libera material de chefe e a raridade lendária (seção 7).
- Os materiais de regiões que ainda não abriram: os dados estão prontos.
- Material de chefe do Obelisco, que a especificação não define.
- A aprovação dos valores marcados com ❓, a começar pelas notas B (+10%) e A (+15%).
