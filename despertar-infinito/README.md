# Despertar Infinito

Simulador de vida RPG em um universo contemporâneo de portais, masmorras e despertados. O jogador vive sua própria história, não uma adaptação de personagens ou acontecimentos de obras existentes.

## Decisões estabelecidas
- A referência central é a estrutura de mundo de Solo Leveling, não sua trama. Outras obras de fantasia e exploração podem inspirar sistemas.
- Poderes não definem heróis ou vilões; são parte da sociedade, do trabalho e da economia.
- Todos os despertados, inclusive NPCs, podem aumentar de nível.
- Nível, rank oficial, habilidades e atributos são sistemas separados.
- Ranks E, D, C, B, A, S; reavaliação oficial para mudar de rank.
- Experiência também pode vir de atividades profissionais e treinamento, não somente combate.
- A vida pessoal e a simulação do mundo são centrais.

## Propostas ainda abertas
Idade e condições do despertar, afinidades, genética, limite máximo de nível, fórmulas de XP, economia, combate, geração de portais, guildas e ciclo de vida. Os valores do protótipo são provisórios, não regras finais.

## Protótipo 0.1
Lua + LÖVE2D. Interface textual; jogador e NPCs usam o mesmo núcleo de progressão. Treinar, trabalhar, enfrentar uma expedição simulada, solicitar avaliação e avançar o tempo.

Execute nesta pasta: `love .`. Teste do núcleo: `lua tests/progression.lua`.
Ainda não inclui salvamento, combate completo, família, guildas ou geração de mundo persistente.

## Escopo
Toda alteração deste projeto deve permanecer dentro de `despertar-infinito/`. Não alterar os demais projetos do repositório.

## Protótipo 0.2
- Vida adulta inicial como civil, com trabalho e passagem do tempo antes do despertar.
- Despertar probabilístico; NPCs também podem despertar.
- Seis classes iniciais, sete afinidades e três talentos. Classes não bloqueiam o aprendizado de outras habilidades.
- Habilidades têm nível e XP independentes; treino e expedições aumentam a prática.
- Rank inicialmente não avaliado; avaliação oficial separada.
- Testes: `lua tests/progression.lua` e `lua tests/awakening.lua`.
- Probabilidades, idade inicial, custos e nomes são parâmetros de protótipo. Expedições continuam abstratas e não há salvamento.

## Protótipo 0.3
- Portais compartilhados por jogador e NPCs, com ID, rank E–S, bioma, monstros, chefe, dificuldade e prazo.
- Portais vencidos causam rupturas contabilizadas no mundo; ainda sem simulação de danos urbanos.
- Entrada exige avaliação oficial suficiente. Expedições são resolvidas por probabilidade com base em atributos e habilidade ativa; combate por turnos ainda pendente.
- Sucesso concede XP, prática, créditos e materiais; fracasso exige recuperação e não fecha o portal.
- NPCs selecionam portais elegíveis, competem pelos recursos e também podem falhar.
- Setas esquerda/direita ou clique no cabeçalho dos portais para escolher; ação 4 para entrar.
- Teste adicional: `lua tests/portals.lua`. Sem salvamento ainda.
