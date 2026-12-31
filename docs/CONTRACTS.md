# Contratos de dados

Dono: Módulo 01. Código-fonte da verdade: `scripts/core/contracts/`.
Mudança incompatível = incrementar versão + migração + teste.

## Versões (`Schema`)

| Constante | Valor | Muda quando |
|---|---|---|
| `GAME_VERSION` | "0.306.0" | Cada entrega |
| `SAVE_SCHEMA_VERSION` | 4 | Formato de save muda (exige migração em `save_migrations.gd`) |
| `GENERATOR_VERSION` | 4 | Gerador de vila, arredores ou trilha muda resultado para a mesma seed. As masmorras têm a sua, `DungeonMap.ROOMS_VERSION` |
| `PROTOCOL_VERSION` | 144 | Formato de mensagem de rede muda (host recusa versão diferente) |
| `DATA_SCHEMA_VERSION` | 1 | Formato de `data/*.json` muda |

## IDs (`Ids`)

- **Definição:** `^[a-z][a-z0-9_]{1,63}$`, ASCII sem acento. Ex.: `julius`,
  `ohbela_city`, `elixir_do_sapao`. Nunca renomeie um ID publicado; o nome
  exibido (`name`) pode mudar livremente.
- **Instância:** `<prefixo>_<16 hex>`, gerado com `Ids.new_id(prefixo)`.

| Prefixo | Uso |
|---|---|
| `plr` | Jogador (estável por dispositivo, salvo em `user://profile.json`) |
| `cmp` | Campanha |
| `itm` | Instância de item |
| `cmn` | Instância de Primordial |
| `ent` | Entidade de mundo (inimigo, baú, NPC instanciado) |
| `evt` | Evento do Livro de Memórias |

## Arquivos de dados (`data/<categoria>.json`)

```json
{
  "schema_version": 1,
  "category": "families",
  "owner_agent": 3,
  "note": "texto livre",
  "entries": [ { "id": "julius", "name": "Julius", "rarity": "lendaria", "chance_bp": 350 } ]
}
```

`category` = nome do arquivo. Campos obrigatórios por categoria em
`DataRegistry.REQUIRED_FIELDS`. Só o módulo dono (`owner_agent`) altera o arquivo.

| Arquivo | Dono | Conteúdo (GDD) |
|---|---|---|
| attributes.json | 03 | 7 atributos (§4) |
| lineages.json | 03 | 7 personagens (docs/design/HABILIDADES.md) |
| prologue.json | 07 | Abertura de Nova aventura: lugares, conversas e a roda (docs/design/ABERTURA.md) |
| passives.json | 03 | Passivas dos personagens |
| upgrades.json | 03 | Aprimoramentos permanentes (Evoluir Habilidades) |
| weathers.json, climates.json | 04 | Climas, chance de cada um por região, e as regras do relógio (docs/design/RELOGIO_E_CLIMA.md) |
| ambients.json, ambient_places.json | 09 | Sons de ambiente e a mistura de cada lugar (docs/AUDIO.md) |
| music_tracks.json, music_states.json, music_rules.json | 09 | Músicas, situações e intensidade (docs/AUDIO.md) |
| powers.json | 06 | Poderes de Raça |
| specs.json | 06 | Especializações |
| blessings.json | 06 | Bênçãos da masmorra |
| perks.json | 06 | Perks temporárias das expedições (docs/design/PERKS.md) |
| family_rarities.json | 03 | 4 raridades, chances, bônus e cores (§15) |
| families.json | 03 | 20 famílias, com chance e texto (§15). A soma das chances é 10000. `names` lista os nomes que dão a família sem sorteio; com `*`, vale o começo do nome |
| ritual_tables.json | 03 | Tabelas antigas de chances. Refazem personagens de versões anteriores; não mude as que já existem |
| talents.json, quirks.json | 03 | Talentos e peculiaridades do ritual |
| balance.json | 03 | Fórmulas de atributos, experiência e origem |
| classes.json | 03 | 9 classes por par de atributos (§4) |
| regions.json | 04 | 10 regiões, elemento, desafio, origem, chefe (§7, §16) |
| expeditions.json | 04 | Expedições: andares, criaturas, subchefe, chefe, criaturas que o anunciam, pasta da arte e região da entrada |
| npcs.json | 08 | Moradores, aparência e diálogos |
| weapons.json | 06 | Armas, números e requisitos |
| dungeon_scaling.json | 04 | Tabelas por tamanho do grupo (1 a 5): área, quantidade, vida, dano, prêmio, limites e número de ondas. Lidas por `DungeonScaling` |
| floor_paths.json | 04 | Caminhos da escada: salas que saem (`drop`) e entram (`add`) no andar seguinte e níveis a mais. `PathChoice` conta os votos no host; o cliente recebe `ballot` e o `path` do mapa |
| enemy_groups.json | 06 | Formações, ambiente e truques das criaturas de cada masmorra. `DungeonQuirks` roda no host; a tela lê o `mood` da criatura |
| wave_templates.json | 06 | Jeito de cada onda e tempos entre elas. `WaveManager` roda no host e manda à tela o `wave` do estado de rede |
| room_goals.json | 06 | Objetivos das salas de luta: andar, peso no sorteio, criaturas, moedas e parâmetros. `RoomGoals` roda no host e manda à tela o `goal` do estado de rede |
| ailments.json | 06 | Queimadura, veneno e asfixia que as criaturas deixam: tempo, dano, chance por dificuldade e como sair |
| enemies.json | 06 | Criaturas, chefes e humanoides (docs/design/INIMIGOS.md) |
| ingredients.json, combos.json, catalysts.json | 05 | Essências, combinações e catalisadores dos selos |
| sellers.json | 05 | Vendedores do Bora Bora: fala, quantos rótulos de cada raridade por remessa e o estoque de cada um |
| bars.json | 04 | Marcador do Bora Bora nos mapas de desenho fixo; sem marcador, `BarSite` procura o lugar |
| seals.json | 05 | Os 95 selos: rótulo, raridade, preço, vendedores e a receita que cada um leva. Gerado por `tools/gera_selos.py` |
| quests.json | 08 | Missões, etapas e recompensas |
| elements.json | 05 | Elementos base |
| companions.json | 07 | 9 Primordiais (§6) |
| pets.json | 07 | 20 espécies de pet |
| synergies.json | 06 | Sinergias: duas perks que juntas dão um efeito a mais |
| arcade_games.json, arcade_prizes.json | 08 | Minijogos e conquistas do arcade |
| trophies.json | 04 | Troféus das expedições: título, moldura e visual da arma do chefe |
| spots.json | 04 | Pontos de interação das vilas e da trilha (`area`) |
| weapon_stock.json | 11 | Armas liberadas em cada parada e de onde cada uma vem; as outras estão reservadas |
| trails.json | 04 | Trilhas de desenho pronto: criaturas, níveis e coleta |
| rooms.json | 09 | Lugares por dentro |
| pet_league.json | 07 | Guerra de Pets, desligada |

## Intenção (`Intent`)

```json
{ "v": 1, "type": "alchemy.craft", "player_id": "plr_…", "seq": 42, "payload": { } }
```

- `type` = `<modulo>.<acao>`; o módulo registra o handler em `setup()`.
- `seq` cresce por jogador; o host descarta repetidos ou antigos (`duplicate_or_old_seq`).
- `payload` com no máximo 32 chaves; valores simples (números, strings, arrays curtos).
- Resposta: `{ "ok": true, "changes": {…} }` ou `{ "ok": false, "error": "codigo" }`.

Erros estruturais padrão: `not_a_dictionary`, `missing_<campo>`, `protocol_mismatch`,
`bad_type`, `bad_player_id`, `bad_seq`, `bad_payload`, `unknown_type`,
`duplicate_or_old_seq`, `not_authority`, `no_transport`.

## Saves (`SaveManager` + `Schema`)

Envelope de todo arquivo:

```json
{
  "schema_version": 1, "kind": "player", "game_version": "0.0.1",
  "saved_at_unix": 1766086000, "checksum": "<sha256>", "data": { }
}
```

| Arquivo | `kind` | Conteúdo |
|---|---|---|
| `user://profile.json` | profile | `player_id`, nome, ajustes |
| `user://campaigns/<cmp>/campaign.json` | campaign | `Schema.new_campaign_save()`: seed, generator_version, capítulo, participantes, regiões, mudanças do mundo, quests, chefes, eventos, checkpoint |
| `user://campaigns/<cmp>/players/<plr>.json` | player | `Schema.new_player_save()`: identity, progression, inventory, equipment, grimoire, active_effects, companions, journal, location |

Cada seção do save do jogador tem um módulo dono (comentado em `schema.gd`).
`inventory.items` são pilhas `{instance_id, def_id, qty}`; `inventory.shortcuts` são os cinco atalhos
`{name, seal, primary, secondary, catalyst, doses}`. `seal` é o rótulo em seals.json; fichas antigas ainda podem trazer `flask` e `color`, que ninguém lê.
`inventory.album` (opcional) lista os rótulos já conseguidos, e `inventory.seals_version` marca a ficha que já passou pelo mapa de
`data/bora_bora/migracao_v1.json`. Antes da primeira passagem, o save fica copiado em `<plr>.json.antes_dos_selos`. Na bolsa, cada unidade de `selo_XX` é uma carga. `grimoire` guarda `recipes`, `history` e `favorites`.
`active_effects` são os selos em uso `{id, slot, name, element, mods, visual, shield, left}`.
`journal.quests` (opcional) guarda `{id: {step, done}}`. `companions.active`, `reserve` e `sanctuary` guardam espécies;
`companions.bonded` guarda `{especie: {instance_id, level, xp}}`.
`pets` (opcional nas fichas antigas) guarda `{active, team, owned: {especie: {instance_id, name, level, xp, affinity, personality, form, wear, spec, cuddle_at, history}}}`. `form` -1 mostra a aparência mais nova.

`arcade` (opcional) guarda `{records, medals, title, hidden}`, e `secrets` (opcional) é a lista dos segredos já achados.
`equipment` guarda `weapons` (duas armas) e `active`. A bolsa leva no máximo `max_weapons` armas (2), fora os punhos; o resto fica em `inventory.stored`. Uma arma largada na troca é um item do mapa com `instance` (a própria arma) e `owner`, que só o dono vê e pega. `progression.mastery` conta vitórias por categoria de arma; os 5 níveis saem de `balance.json` (`maestria`). `equipment.specs` guarda a especialização principal e a secundária; `progression.specs`, as vitórias (`wins`) e os desafios (`trials`). `progression.fists` (opcional) guarda o domínio dos punhos (`points` e aulas) e `progression.combat_class` (opcional), a classe de combate: ausente é quem ainda não escolheu, vazio é quem deixou para depois.
`collection.synergies` (opcional) é a lista das sinergias de perks já descobertas, com ids de `data/synergies.json`.
`journal.expeditions` (opcional) guarda quantas vezes cada expedição foi concluída, `{id: vezes}`.
`journal.records` (opcional) guarda os recordes por dificuldade, `{expedição: {dificuldade: {times, rank, time}}}`.
`journal.stops` (opcional) guarda as paradas do ônibus já visitadas pelo personagem, `[id]` de `data/routes.json`. Elas não fecham mais. A primeira chegada também entra em `journal.memories`, com o id `descoberta_<parada>`.
`journal.reputation` (opcional) guarda a reputação por região.
`progression.path` = `{id, got, tech}` é o caminho da classe (`data/class_paths.json`), opcional: `got` são os nós aprendidos e `tech` diz se a técnica dele está no botão. Gasta do mesmo saldo de `progression.skills.points`; `ClassPaths.clean` confere na carga, e trocar de classe devolve os pontos.

Durante o treino (`combat.training`), a ficha de cada um fica copiada na memória: o save grava a cópia, e a saída do campo a devolve com `load_sheet`.

`chronicle` (opcional) guarda os feitos do perfil, `{feats: {id de data/feats.json: valor}, arms: {arma: vitórias}, trips: [últimas 20 expedições]}`. Quem escreve é `AdventurerLog`, no anfitrião.
`journal.honor.insignia` (opcional) guarda a insígnia escolhida, id de `data/insignias.json` ou "" para nenhuma. Muda pelo pedido `world.insignia {id}`.
Na campanha, `regions` (opcional) guarda `{regiao: {explored: {area: bits}}}`, um bit por setor de 8 x 8 células já visto (`MapDiscovery`). A masmorra não é guardada.
A seção `progression` guarda também `coins` e `points`, os pontos livres de personagens criados antes da v0.7.
`identity.lineage` é o personagem escolhido e `identity.race`, o corpo usado no sprite.
A seção `identity` é gravada **uma única vez** pelo Módulo 03 e nunca reescrita.

Gravação: `.tmp` → relê e confere checksum → atual vira `.bak` → `.tmp` vira principal.
Leitura: principal; se inválido (`corrupt_json`, `checksum_mismatch`, `wrong_kind`…), usa `.bak`.
Save de versão **mais nova** que o jogo é recusado (`newer_version`), nunca sobrescrito.

## Sinais (`EventBus`)

Lista completa e emissor de cada sinal em `scripts/core/event_bus.gd`.
Sinais novos: PR para `develop` com revisão do Módulo 01.

## Rede local (Módulo 02)

ENet na porta UDP 24690, host autoritativo, até 5 jogadores (`MAX_PLAYERS`, contando o anfitrião). As mensagens são dicionários em `var_to_bytes`,
sem objetos, descritas no topo de `scripts/network/network_module.gd`.

- O cliente se apresenta com `hello` e só depois envia intenções. Versão diferente é recusada.
- O `player_id` de uma intenção é sempre o da conexão.
- `room {players}` diz a todos quem está na sala, a cada entrada e saída. Telas usam `network.friends()`, que vale nos dois lados; `friend()` é só o primeiro amigo do anfitrião.
- Um estado que não cabe em um pacote segue em partes: `herd` (criaturas) e `more` (outros módulos e, por último, perigos, tiros e peças do combate).
- Telas que usam o resultado de uma ação chamam `GameSession.request(tipo, dados, retorno)`, que funciona nos dois lados.
- Poderes: `quests.set_upgrade {power, enabled}` altera uma melhoria já conquistada para o próximo uso. `unlocks.disabled_upgrades` é uma lista opcional por ficha. Quando ausente, as melhorias conquistadas ficam ligadas.
- Missões: o host manda `reward {reward}` apenas à pessoa que recebeu a entrega ou concluiu a missão. O aviso é transitório, e os itens e desbloqueios ficam na ficha.
- Relógio e clima: o host manda `sky {minutes, weather}` a quem entra, a cada 15 minutos do mundo e quando o clima muda. A campanha guarda `world_changes.sky.minutes`, opcional (docs/design/RELOGIO_E_CLIMA.md).
- Viagem de ônibus: `transport.board {to}` (na dupla, só o anfitrião) e `transport.answer {id, yes}`. O host manda `trip` com o convite ou a viagem sempre antes da área nova.
- Passagens e portal 01: `world.access {id}` leva o grupo à entrada das ruínas; recusa com `too_far`, `not_conquered` ou `down`. Na tela, todas passam por `VillageScene._open_access(expedição)`.
- Igreja: `bell.watch {}` junto da pedra da lagoa anota os pulsos em `sheet.bell.found` (opcional); `bell.touch {plate}` acende uma placa da cripta. A última placa vai no estado de `scenery`. Uma sala com `needs` recusa `scenery.room` com `locked_door`.
- O Sino sem Corda: `bell.toll {}` anota a chegada; `bell.touch {plate}` responde certo, erro, recomeco ou abriu, e falha com `busy` enquanto outra pessoa está no meio da ordem (a vez vence em `sino.turn_s` ou quando ela sai); `bell.restore {}` devolve a corda ao altar e falha com `not_yet` antes da hora; `bell.stole {on}` veste ou guarda a estola. `sheet.bell.tries` e `identity.stole` são opcionais. O passo de missão `sino` se cumpre com o que está em `sheet.bell.found`.
- `when` e `until`, em peça de sala, ponto da rua, resposta ou `openings` de um morador, mostram a coisa só naquela hora da missão, para cada jogador. `openings` troca a abertura da conversa.
- `location.map` (opcional) guarda a edição do mapa de Igarasselva; sem ele, a posição antiga é deslocada para o mapa ampliado. `explored.mapa` faz o mesmo com o que já foi descoberto.
- Dentro de um cômodo: `scenery.room {room, x, y, facing, lying, game}`, só quando algo muda; `room` vazio sai. O estado `scenery.inside` mostra quem está em qual cômodo.
- Sala interna (`place` diferente do próprio id): o host só aceita quem já está na sala do outro lado da porta, ou quem salvou ali dentro (`closed_door`). A cama é de quem deitou primeiro.
- Casas: `homes.note {id}`, `homes.study {id}`, `homes.store {item, amount, keep}`, `homes.buy {item, amount}`, `homes.order {n}`, `homes.trophy {id}` e `character.set_look {look}`. O host confere a porta, o espaço e o preço; ou tudo muda, ou nada muda. Selo comprado em loja vem com `bora.CHARGES` cargas e entra no álbum. `alchemy.expand {level}` amplia a bolsa (`inventory.bag`, opcional) e `sheet.wardrobe`, também opcional, guarda as peças pagas no provador.
- Roupa casual: `character.set_casual {look}` veste as nove camadas do Ateliê, conferidas pelo host contra `vestuario/catalogo.json`; `{}` volta à fantasia. `identity.casual`, opcional, guarda só os ids (docs/design/ATELIE.md). `character.dress_friend {friend, look}` veste um amigo do salão, só pelo anfitrião (`not_host`), em `sheet.friend_looks`, opcional.
- Bebidas: `alchemy.search {id}` abre uma peça `bebida` de `rooms.json`; no mapa, a célula `{kind: "bebida", look, taken}` abre com `combat.use`, e cada jogador entra em `taken`. A ficha guarda em `inventory.searched` a hora da última vez em cada peça (docs/design/BEBIDAS.md).
- Moedas: `forge.boost {weapon, plus}` reforça uma arma, `homes.deal {item, n}` compra uma oferta do mercado e `combat.swap_offer {price}` troca os elixires da votação. `plus`, `n` e `price` são o que o jogador viu na tela: se já mudou, o host recusa, e dois toques não pagam duas vezes. A arma ganha `plus` (opcional, 1 a 5) e a oferta de elixires, `swap`, o preço da próxima troca. O fato do resultado leva `earned`, tudo o que o jogador ganhou na expedição, além de `coins`, o prêmio da nota.
- Ficha: `home` opcional `{notes, plants, chest, trophy, orders, room, deals}`. Ficha sem ele vale.
- Treino: `combat.train {target}` abre a expedição `campo_treino`, perto de um `boneco_treino` da vila, ou troca o alvo lá dentro. `combat.train_reset` zera os números e `combat.train_leave` volta para a vila. Erros: `too_far`, `host_only`, `unknown_target`, `not_conquered`, `busy`, `not_training`. O estado do combate leva `training {target, rows: {player_id: números na ordem de Training.KEYS}}`, vazio fora do campo.
- Caminhos: `combat.learn_path {path, node}`, `combat.reset_path`, `combat.path_tech {on}` (qual técnica fica no botão) e `combat.try_path {path}` (campo de treino com o caminho inteiro emprestado). Todos na vila; menos `path_tech`, perto de `mestre_habilidades`. Erros: `too_far`, `unknown_path`, `other_class`, `other_path`, `already_known`, `requires_node`, `not_enough_points`, `no_path`, `no_technique`, `host_only`, `busy`.
- Tapa da Mulesta (`flash` nos nomes internos): só sai para quem terminou a missão `tapa_mulesta`, cuja etapa `treinar` se cumpre com `combat.charge` perto de um `boneco_treino` da vila. O acerto vira o fato `practice {pos, dir, player, good}`.
- Golpes: `combat.attack {hold, tap}` (`tap` é um golpe só, que espera até 0,15 s a arma ficar pronta) e `combat.charge {hold, cancel, held}` (`held` é o tempo de carga que o cliente viu; o host só o aceita se diferir do seu em até `flash_lag_s`). O fato "hit" traz `flash` quando o golpe é um Flash Negro, e cada criatura leva `flash`, os segundos que faltam de defesa menor. O fato "finish" é o golpe final: {id, pos, player, dir, boss, time}, e a derrota já aconteceu quando ele chega. O host conta o tempo da carga e a janela da esquiva; o cliente só desenha.
- Módulos com estado de mundo têm `net_state()` no host e `net_apply()` e `net_advance()` no cliente.
