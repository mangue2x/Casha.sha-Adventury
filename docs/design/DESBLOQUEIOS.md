# Desbloqueios de personagens e poderes

Pedido do Romulo em 24/12/2026. A cutscene de abertura e as missões narrativas vêm depois. Esta parte deixa pronto o que elas vão usar.

## Regras

- Numa aventura nova, só o Personalizável é jogável. Ele começa com o combate básico, sem passiva, sem especial e sem Expansão de Domínio.
- Encontrar ou resgatar alguém só abre as missões dele. Não conta como missão e não dá recompensa.
- Cada personagem tem quatro recompensas, sempre nesta ordem: passiva, especial, Expansão de Domínio, personagem jogável.
- O Personalizável usa os poderes liberados antes de o personagem ficar jogável.
- Os personagens fixos usam só os próprios poderes. As recompensas ficam guardadas na ficha deles, sem efeito.
- Compra de personagem com moedas não foi decidida e não existe.

## Empréstimo temporário (v0.271.0)

Pedido do usuário em 24/12/2026: devolver os poderes até ajustar todas as missões e depois retirar todos.

A chave é `Unlocks.LENDING`, em `scripts/character/unlocks.gd`. Com ela ligada:

- O Personalizável usa qualquer passiva e qualquer especial. O espaço vazio recebe o da linhagem dele, no ritual e ao abrir a ficha.
- Desde a v0.273.0, as quatro Expansões que existem também são emprestadas, e o domínio funciona em qualquer nível (`Unlocks.domain_level`).
- A prova do Mestre das Expansões abre no nível 30 com o especial em uso, mesmo sem as duas primeiras recompensas. O domínio emprestado não conta como aprendido.
- Os personagens fixos continuam com cadeado.
- `unlocks.rewards` não muda. As missões com `unlock` já funcionam e gravam a recompensa normalmente.

Para retirar, troque a chave por `false` e suba `PROTOCOL_VERSION`. Ao abrir cada ficha:

| O que estava em uso | O que acontece |
|---|---|
| Poder emprestado | Sai do espaço. Entra o primeiro que a pessoa ganhou de verdade, ou fica vazio. |
| Poder ganho em missão, ou de ficha anterior à v0.269.0 | Fica. |
| Domínio emprestado | Sai, e o domínio volta a pedir nível 10. |
| Domínio aprendido na prova com especial emprestado | Fica guardado e volta quando a pessoa ganhar esse especial. A prova não se repete. |

O resto deste documento descreve as regras com a chave desligada.

## Onde fica guardado

| O quê | Onde | Alcance |
|---|---|---|
| Recompensas recebidas | ficha, `unlocks.rewards` = `{linhagem: 0 a 4}` | a aventura |
| Quem já foi encontrado | ficha, `unlocks.met` | a aventura |
| Tutorial da bolsa | ficha, `unlocks.tutorial` = `""`, `"bolsa"` ou `"feito"` | a aventura |
| Personagens jogáveis | `profile.json`, `characters` | o aparelho, porque a escolha é feita ao criar outra aventura |

O número em `rewards` é a quantidade de recompensas já recebidas. Por isso nenhuma se repete e nenhuma é pulada.

## Como uma missão futura dá a recompensa

Em `data/quests.json`, basta o campo `unlock`:

```json
"unlock": {"character": "mendigo", "step": "passiva"}
```

- `step`: `passiva`, `especial`, `dominio` ou `personagem`.
- A missão só abre depois do encontro e da recompensa anterior. Ao terminar, entrega a recompensa uma vez.
- O encontro ou resgate chama `character.meet(jogador, linhagem)`, só no anfitrião.
- Fora das missões, `character.grant_unlock(jogador, linhagem, etapa)` devolve `""` ou `not_authority`, `no_character`, `unknown_reward`, `already_granted` e `out_of_order`.
- Cada recompensa e cada encontro gravam a ficha na hora.

As provas do Mestre das Expansões (nível 30) contam como a terceira missão do Mendigo, da Criança, do CLT e do Taroba. Para o Personalizável, elas só abrem depois da passiva e do especial do mesmo personagem. Para os personagens fixos, nada mudou.

## Aba Poderes

- Três espaços: Passiva, Especial e Expansão de Domínio. O primeiro desbloqueio equipa sozinho se o espaço está vazio. Se está ocupado, vira só mais uma opção.
- A troca vale no salão e na vila, como antes.
- **O domínio acompanha o especial.** Essa regra já existia e continua: o domínio ativo é o do especial equipado. Escolher um domínio na aba equipa também o especial do mesmo personagem. Um domínio liberado com outro especial em uso fica como opção.
- Cachorro Ouvido, Mariapolus e Ratão ainda não têm Expansão. A etapa existe, a aba diz “Ainda não existe”, e a quarta recompensa não fica presa por isso.
- A **Mistura de Deuses** saiu do jogo em 24/12/2026, por decisão do usuário: usar o especial de outra linhagem não custa mais vida. Fichas antigas que viviam com 1 coração voltam à vida máxima normal ao abrir, porque ela é calculada na hora e nunca ficou gravada.

## Quem confere

O anfitrião valida tudo: criação do personagem (`locked_character`), troca (`locked`, `unknown_build`, `not_custom`, `not_in_city`), uso do especial (`power_locked`) e do domínio (`domain_locked`). O pedido do ritual não pode dizer quais personagens estão liberados.

No cooperativo, a lista de personagens do amigo vem do aparelho dele ao entrar na sala. O anfitrião confere os nomes, mas não tem como provar que a lista é verdadeira: quem altera o próprio aparelho consegue mentir. Resolver isso exigiria um servidor.

## Saves antigos

A versão do save passa de 3 para 4. Antes de regravar uma ficha antiga, o jogo guarda uma cópia ao lado dela, com o final `.antes_dos_desbloqueios`.

| Ficha antiga | O que acontece |
|---|---|
| Personalizável | Mantém o que está equipado e continua podendo escolher qualquer passiva e qualquer especial, como antes. O domínio continua liberado só para quem já fez a prova do Mestre. |
| Personagem fixo | Nada muda na aventura. O personagem fica liberado no aparelho para aventuras novas. |
| Sem ritual feito | Segue as regras novas. |

- Na primeira vez, o jogo olha todas as aventuras do aparelho e libera cada personagem fixo já em uso.
- Ficha antiga não ganha o encontro nem as recompensas de personagem que não tinha.
- Uma ficha gravada na versão 4 não abre em versões anteriores à 0.269.0.

## Prêmio de chefe

Uma linhagem com `prize_of` em `data/lineages.json` só se ganha derrotando aquele chefe, e os quatro passos vêm juntos. Ela nunca é emprestada nem entra nas fichas antigas. Hoje é o Jô Quempô, pelo Rei do Jokenpô.

## Falta para as missões e a cutscene

- Cutscene de abertura.
- O encontro ou resgate de cada personagem (o do Mendigo é na masmorra do Renato), chamando `meet`.
- As missões 1, 2 e 4 de cada personagem, e a 3 de quem ainda não tem domínio.
- As Expansões de Cachorro Ouvido, Mariapolus e Ratão.
