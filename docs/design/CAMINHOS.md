# Casha.sha Adventury: caminhos das classes

Cada classe de combate terá três caminhos, com nomes que não repetem os das classes. Prontos: Lutador,
Espadachim e Mago. Os dados ficam em `data/class_paths.json` e as regras em `scripts/combat/class_paths.gd`.
⚖️ **Todos os valores são provisórios e esperam balanceamento.**

## Regras

- Os pontos são os de [Evoluir Habilidades](EVOLUCAO.md): 1 a cada 5 níveis. Um caminho completo custa 7.
- Ordem: dois talentos, a técnica, mais dois talentos e o talento definitivo, que custa 2 pontos. Os outros custam 1.
- Um caminho por vez. O Mestre de Habilidades devolve os pontos sem custo; trocar de classe também devolve.
- Bônus de arma pedem uma arma do domínio na mão. Escudo, dano recebido, foco da esquiva e recarga valem sempre.
- A técnica multiplica o dano da arma na mão e divide o botão e a recarga com a da especialização principal.
- Experimentar leva ao Campo de treino com o caminho inteiro. Em dupla, quem começa é o anfitrião.

## Lutador

### Boxeador

- Jab ligeiro: Ataca 8% mais rápido.
- Guarda alta: Recebe 10% menos dano.
- Queixo de vidro: +8% de chance de atordoar.
- Direto final: O último golpe da sequência causa 25% mais dano.
- Técnica, Sequência de Nocaute: quatro socos no alvo; o último atordoa. Gasta 35, recarrega em 9 s.
- Definitivo, Cinturão de campeão: A cada 10 acertos, o próximo golpe é crítico.

### Monge

- Corpo sereno: +1 de escudo.
- Palma longa: Alcança 15% mais longe.
- Resposta calma: A esquiva perfeita dá mais 25% de dano ao próximo golpe.
- Fôlego guardado: Técnicas recarregam 15% mais rápido.
- Técnica, Palma de Energia: onda em linha que empurra. Gasta 35, recarrega em 9 s.
- Definitivo, Espírito inabalável: A esquiva perfeita recupera 1 de escudo e empurra quem está perto.

### Brigão

- Mão pesada: 8% mais dano.
- Sai da frente: Empurra 30% mais longe.
- Sangue quente: Até 20% mais dano com a vida baixa.
- Gosto da vitória: Vencer com a arma recupera meio coração.
- Técnica, Quebra-Tudo: pancada no chão que atordoa em volta. Gasta 40, recarrega em 11 s.
- Definitivo, Última rodada: Cada vitória dá 20% mais dano por 5 s.

## Espadachim

### Samurai

- Olho no fio: +6% de crítico.
- Corte longo: Alcança 10% mais longe.
- Lâmina limpa: Os golpes fazem sangrar.
- Corte derradeiro: O último golpe da sequência causa 20% mais dano.
- Técnica, Corte Relâmpago: avança e corta quem estiver no caminho. Gasta 35, recarrega em 10 s.
- Definitivo, Fio perfeito: A cada 3 críticos, um corte acerta todos em volta.

### Duelista

- Punho leve: Ataca 8% mais rápido.
- Passo atrás: Recebe 8% menos dano.
- Contratempo: A esquiva perfeita dá mais 25% de dano ao próximo golpe.
- Ponto fraco: +5% de crítico.
- Técnica, Estocada Tripla: três estocadas no alvo; a última é crítica. Gasta 30, recarrega em 8 s.
- Definitivo, Touché: A esquiva perfeita garante um crítico e adianta 2 s da técnica.

### Cavaleiro

- Cota reforçada: +6 de defesa.
- Escudo de família: +1 de escudo.
- Golpe aberto: O golpe cobre 25 graus a mais.
- Investida firme: Empurra 25% mais longe.
- Técnica, Muralha: afasta todos em volta e recupera 2 de escudo. Gasta 40, recarrega em 12 s.
- Definitivo, Juramento: Quando o escudo acaba, recupera 1 e afasta quem está perto. Descansa 15 s.

## Mago

### Elementalista

- Faísca solta: O tiro salta para mais uma criatura.
- Frio na espinha: Os acertos deixam lento por 1 s.
- Chama viva: 8% mais dano.
- Troca rápida: Técnicas recarregam 15% mais rápido.
- Técnica, Três Elementos: fogo, gelo e raio caem no alvo, um depois do outro. Gasta 40, recarrega em 11 s.
- Definitivo, Tempestade particular: A cada 10 acertos, um raio cai no alvo e em volta.

### Conjurador

- Tiro teimoso: Os tiros perseguem o alvo.
- Conta dividida: As armas gastam 20% menos Alcoolismo.
- Presença amiga: +1 de escudo.
- Agradecimento: Vencer com a arma recupera meio coração.
- Técnica, Espírito Guardião: um espírito luta ao seu lado por 10 s. Gasta 45, recarrega em 15 s.
- Definitivo, Coro dos espíritos: Cada vitória adianta 2 s da técnica e recupera meio de escudo.

### Arcanista

- Foco: +5% de crítico.
- Alcance arcano: Alcança 12% mais longe.
- Verso apressado: Ataca 8% mais rápido.
- Economia de runas: As armas gastam 15% menos Alcoolismo.
- Técnica, Nova Arcana: puxa quem está perto e explode. Gasta 45, recarrega em 12 s.
- Definitivo, Sobrecarga: Depois da técnica, 25% mais dano por 6 s.
