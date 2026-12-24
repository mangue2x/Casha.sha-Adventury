# O Legado do Aventureiro

Registro da atualização pedida em 2026-12-23: identidade, equipamentos, progressão, rejogabilidade e
cooperativo, sem mapas novos. Serve para parar e retomar em qualquer ponto.

## Situação

| Entrega | Conteúdo | Estado |
|---|---|---|
| 1 | Auditoria e perfil do aventureiro | v0.261.0 |
| 2 | Insígnias | v0.261.0 |
| 4, parte | Treinamento avançado: alvos, números ao vivo e a ficha devolvida na saída | v0.264.0 |
| outra frente | Reanimação de 8 s e 4 s, com o Médico de Campo revisto | v0.263.0 |
| outra frente | Ritual e os vinte brasões | v0.259.0 |
| outra frente | Busca de salas, demora da rede e interação através da parede | v0.260.0 |

A lista completa está em [Entregas](#entregas).

## Auditoria (main em c8958d0, v0.256.0)

Feita pela leitura do código, dos dados e dos documentos. Nada aqui foi conferido em celular.
A tabela é o retrato daquele momento; o que entrou depois está em [Situação](#situação).

| Seção do pedido | Estado | O que existe | O que falta |
|---|---|---|---|
| 3. Interações | parcial | O botão diz a ação, não alterna por diferença pequena, e Atacar fica no lugar durante a luta (v0.253.0) | Olhar se há parede entre o personagem e o alvo |
| 3. Segundo plano | pronto | `AppLife` solta os comandos, salva e devolve o controle | Conferir em celular de verdade |
| 3. Cooperativo | parcial | Entrada pelo endereço; quem volta recebe a mesma ficha e o mesmo estado; "Reconectar" entrou na v0.257.0 | Busca de salas, latência e qualidade da conexão |
| 4. Reanimação | faltando | 3 s para todos; já devolve 40% da vida e 1,5 s de proteção | 8 s e 4 s; Médico de Campo |
| 5. Ritual | faltando | 20 famílias, sorteio salvo antes da tela, 20 brasões de um tamanho só | Chances novas, cerimônia, brasões em três tamanhos |
| 6 a 8. Armaduras | faltando | Nada na main. Uma primeira etapa está num commit local (f1b0059) em outro computador | Juntar essa etapa e fazer o resto |
| 9. Ferraria | parcial | Comprar, vender, fabricar, fundir, reforçar, reparar, desmontar e receitas; notas D a S na fusão | Armaduras, prévia no personagem, favoritos, busca, ordem, comparação, reparar tudo e histórico |
| 10 e 11. Acessórios e relíquias | faltando | Os acessórios de hoje são só aparência | Tudo |
| 12. Talentos | parcial | Nove classes de combate, dez especializações, doze aprimoramentos, redistribuição grátis na cidade, Mestre de Habilidades na vila e três caminhos para Lutador, Espadachim, Atirador, Mago, Berserker e Guardião ([CAMINHOS.md](CAMINHOS.md)) | Os caminhos de Arqueiro, Invocador e Engenheiro |
| 13. Despertar racial | faltando | Aprimoramentos do poder e expansões de domínio, que são outra coisa | Tudo |
| 14. Configurações de equipamento | faltando | Só os perfis de roupa do Ateliê | Tudo |
| 15. Modificadores | faltando | Três dificuldades e elites com oito modificadores | Tudo |
| 16. Chefes secretos | faltando | Salas secretas já são sorteadas | Tudo |
| 17. Contratos | faltando | Missões e rumores | Tudo |
| 18. Vínculo | faltando | Só o vínculo com Primordiais e pets | Tudo |
| 19. Comunicação | faltando | Nada na main; a branch antiga `reanimacao` tem quatro sinais | Tudo |
| 20. Perfil | faltando | Ficha, troféus com título e moldura, recordes por dificuldade | Carteira, estatísticas, histórico, imagem e ficha do amigo |
| 21. Diário | parcial | Memórias, rótulos dos selos, sinergias descobertas, galeria de pets | Um lugar só, com todas as abas |
| 22. Quarto pessoal | faltando | Alas do salão e móveis já desenhados | Tudo |
| 23. Treinamento | parcial | Boneco da vila, com a lição da Vó Mulesta; os do salão são só cenário | Painel de números e tipos de alvo |
| 24. Interface | parcial | Menu que aceita teclado e controle | Categorias, filtros e ordem onde houver lista grande |
| 25. Salvamento | pronto na base | Versão, migrações, gravação atômica, `.bak`, recusa de save mais novo | Um passo de migração por sistema que mude a ficha |
| 26. Otimização | parcial | Limite de quadros, partículas opcionais, `estabilidade.tscn` contra acúmulo de nós | Reuso de efeitos, listas longas sob demanda, medida em aparelho |

### Conflitos e como ficam

| Pedido | O que existe | Decisão |
|---|---|---|
| Família lendária em 7% | 1% hoje, com os maiores bônus de resistência e aprendizado | Vale o pedido. O bônus fica, e o relatório de balanceamento mede o efeito |
| Reanimar em 8 s | Médico de Campo levanta em 1,5 s | A perk passa a cortar um quarto do tempo: 6 s, ou 3 s para o curandeiro, que é o piso |
| "Curandeiro" leva 4 s | Não existe classe com esse nome | É a linhagem Mariapolus, como na branch `reanimacao` |
| Caminhos de Suporte; Berserker, Guardião e Invocador como caminhos | Suporte não é classe; os outros três já são classes | Ficam as nove classes. Cada uma ganha três caminhos próprios, e nenhum repete nome de classe |
| Despertar no nível 25 | Expansão de domínio no nível 30 | São duas coisas, e as duas ficam |
| Reforço de armaduras até +3 | Armas vão até +5 | Cada uma com o seu limite |
| Arma principal e secundária | Limite de duas armas | Já combina |
| Documentos com as três torres | Só o README ainda as citava como pendência | Corrigido |
| Migração para cada sistema | Seções novas e opcionais da ficha não mudam o formato | A versão do save só sobe quando algo antigo muda de forma, e aí a ficha é copiada antes |

### Testes de referência

- Em c8958d0 (v0.256.0), sem o perfil: 869 testes e uma falha, `test_lobby_wings.gd::test_dummy_uses_the_weapon_in_hand`.
  Ela não se repetiu depois, nem com a suíte sozinha nem com todas. A causa não foi achada.
- Com o perfil sobre a v0.258.0: 886 testes. A única falha foi `test_menu.gd`, que exigia a ficha igual depois de
  desistir de uma expedição; agora a desistência entra no histórico, e o teste confere isso.
- Fumaça, abertura, trocas de tela, segundo plano, música, céu, banda e estabilidade passaram.

## Entregas

Cada item é uma ou mais versões, testadas antes da próxima. "Outra frente" é trabalho que já tem dono.

1. **Estabilidade:** segundo plano, reconexão, busca de salas, latência, paredes e reanimação (outra frente).
2. **Identidade:** ritual e brasões (outra frente); perfil; insígnias.
3. **Equipamentos:** armaduras na ficha e no personagem (parte do commit f1b0059); bônus de conjunto; ferraria com
   armaduras; favoritos, busca e comparação; anéis e colares; relíquias, seis de cada vez; configurações de equipamento.
4. **Progressão:** painel de treinamento (pronto na v0.264.0); mestre de habilidades e caminhos de Lutador, Espadachim e Mago (prontos na v0.265.0); de Atirador, Berserker e Guardião (prontos na v0.267.0); de Arqueiro, Invocador e Engenheiro; despertares, dois
   ou três de cada vez.
5. **Rejogabilidade:** contratos; modificadores, cinco de cada vez; chefes secretos, um por entrega; diário.
6. **Cooperativo:** mensagens rápidas e marcações; emotes; vínculo; sincronia.
7. **Personalização:** quarto e modo de decoração; loja; troféus e expositores; visita.
8. **Entrega:** balanceamento, desempenho, testes longos e documentação.

## Perfil do aventureiro

- `scripts/combat/adventurer_log.gd` conta os feitos no anfitrião; `data/feats.json` tem os nomes e a ordem deles.
- A ficha guarda `chronicle` (opcional): `{feats: {id: valor}, arms: {arma: vitórias}, trips: [últimas 20]}`.
- Os números ficam na memória e passam para a ficha a cada 10 s e em toda gravação. Se mudassem a ficha a cada
  golpe, ela seria reenviada ao amigo quatro vezes por segundo.
- Personagens antigos começam com as expedições concluídas que os recordes já guardavam e com as armas já feitas
  na ferraria. O resto conta a partir desta versão.
- **Combo:** acertos seguidos com menos de 2 s entre eles, sem levar dano.
- **Cura realizada:** só a vida que voltou de verdade, para si ou para o amigo, em corações.
- **Dano bloqueado:** o que o escudo segurou e os golpes que a defesa anulou.
- **Moedas adquiridas:** não contam as recebidas de outro jogador.
- Chefes secretos encontrados entram quando eles existirem.

## Insígnias

- Catorze, em bronze, prata e ouro, cada uma ligada a um número do perfil. Metas em `data/insignias.json`; nenhuma muda atributos.
- Ter a insígnia sai dos feitos. A ficha guarda só a escolha, em `journal.honor.insignia`; quem nunca escolheu mostra a melhor.
- As metas são uma primeira proposta, sem medida em partidas reais. Mudar uma meta não exige migração.
- Desenhos em `assets/ui/insignias.png`, feitos por `tools/sprites/insignias.gd`.
- As dos chefes secretos entram com eles.
