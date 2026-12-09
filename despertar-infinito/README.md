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

## Protótipo 0.4
- Combate por turnos compartilhado por jogador e NPCs: ataque, habilidade, defesa com recuperação de mana e fuga.
- Cada portal contém uma sequência de monstros e um chefe final; vida e mana da expedição dependem dos atributos.
- Habilidades ofensivas, defensivas, cura e detecção possuem efeitos provisórios. Uso gera experiência da habilidade, inclusive em expedições sem vitória.
- O calendário fica pausado enquanto o jogador luta; uma expedição concluída ou abandonada consome um mês.
- Vitória fecha o portal e concede recompensas uma vez; derrota causa recuperação, fuga mantém o portal aberto.
- Testes: `lua tests/progression.lua`, `lua tests/awakening.lua`, `lua tests/portals.lua`, `lua tests/combat.lua`.
- Combate solo textual; balanceamento, equipes, morte permanente e consequências urbanas ainda pendentes.

## Protótipo 0.5
- Loja e oficina (ação 8): compra de armas e armaduras comuns, fabricação de itens raros e épicos com materiais e créditos, venda unitária de recursos.
- Equipamentos possuem slots de arma e armadura; bônus de ataque, defesa, HP e mana afetam combate, mas não alteram o rank oficial.
- NPCs despertados podem comprar, fabricar e equipar melhorias com seus próprios recursos.
- Transações não avançam o calendário; compras duplicadas e receitas sem recursos são recusadas.
- Testes adicionais: `lua tests/equipment.lua` e `lua tests/equipment_combat.lua`.
- Preços, receitas, raridades e disponibilidade são provisórios; mercado de preços fixos e sem venda de equipamentos ou durabilidade.

## Protótipo 0.6
- Guildas e equipes (ação 9): duas guildas iniciais, ingresso, fundação por 250 créditos, saída, sucessão do líder e convites a NPCs.
- Modo solo ou equipe da guilda, até dois aliados elegíveis; todos precisam do rank oficial do portal e estar recuperados.
- Aliados possuem HP, mana, equipamento, ações automáticas e podem curar o líder ou atacar. A queda do líder encerra a expedição; aliados derrotados precisam de recuperação.
- Créditos, materiais e XP base são divididos entre participantes; talentos continuam modificando XP individual. A soma dos créditos e materiais é preservada.
- NPCs podem ingressar em guildas iniciais e participar de equipes próprias. Cada personagem realiza no máximo uma atividade mensal.
- Teste: `lua tests/guilds.lua`. Nomes, limite e valores provisórios; ainda sem administração financeira de guilda, contratos ou salvamento.

## Protótipo 0.7
- Vida profissional (tecla 0): seis profissões, requisitos de experiência e especialização, salários, mudança de emprego; trabalho e despesas mensais compartilhados pelos NPCs.
- Despesas de 45 créditos por mês; falta de dinheiro gera dívida sem juros, amortizada automaticamente quando há saldo.
- Mercado com estoque, compra e venda de materiais, preços ajustados pela oferta e demanda simulada, margem de compra e transações dos NPCs.
- O calendário e as despesas avançam uma vez por ação mensal; compras e mudança de emprego não consomem tempo.
- Teste adicional: `lua tests/economy.lua`. Valores provisórios. Empresas próprias, propriedades, contratos e salvamento ainda não implementados.

## Protótipo 0.8
- Cidades e patrimônio (F2 ou botão no painel): três cidades com infraestrutura, atividade econômica e histórico de rupturas.
- Portais vinculados a cidades; acesso local, viagem paga que consome um mês.
- Compra e venda de apartamentos e casas, manutenção de imóveis em outras cidades; negócios próprios com receitas, custos e liquidação.
- Rupturas danificam infraestrutura e reduzem salários e receitas; reconstrução gradual, despesas locais aumentam com danos.
- NPCs podem investir em moradias e negócios, respeitando saldo, dívida e experiência.
- Teste adicional: `lua tests/cities.lua`. Valores provisórios; mercado de materiais ainda global, sem empregados contratáveis ou mapa navegável.

## Protótipo 0.9
- Vida social (F3 ou botão): personalidade (sociabilidade, empatia, ambição), dois interesses individuais e identificador social estável.
- Relações direcionais com afinidade, confiança e rivalidade; memória das últimas 24 interações por pessoa.
- Conversas remotas, interesses compartilhados, ajuda presencial, presentes, desafios amistosos e críticas; restrições de localização, saldo e recuperação.
- NPCs socializam entre si a cada mês conforme personalidade e interesses, sem depender do jogador. O painel permite inspecionar essas relações.
- Cada interação do jogador consome um mês; os valores, limiares e interesses são provisórios.
- Teste: `lua tests/social.lua`. Ainda sem namoro, casamento, família, morte e salvamento.

## Protótipo 0.10
- Relacionamentos (F4): identidade e preferência romântica configuráveis, atração independente por direção, flerte, encontros, namoro, casamento e separação.
- Personagens adultos; compatibilidade e interesse recíprocos, afinidade e confiança. Recusas não criam compromisso e consomem uma ação mensal. Encontros exigem mesma cidade.
- NPCs podem desenvolver relacionamentos entre si, inclusive casamentos e separações; nenhum compromisso automático com o jogador.
- Modelo inicial monogâmico, casamento após seis meses de namoro, sem patrimônio conjunto ou filhos. Casamentos à distância são permitidos no protótipo.
- Teste adicional: `lua tests/romance.lua`. Valores e preferências dos NPCs iniciais são provisórios.

## Protótipo 0.11
- Família e gerações (F5): planejamento de filhos e adoção por casais adultos casados, compatibilidade, confiança, custo e espera; limite provisório de três filhos por responsável.
- Nascimento em nove meses e adoção em três, com chegada de criança de três anos. O nascimento é uma abstração ficcional de contribuição genética de ambos os responsáveis, sem simular anatomia ou reprodução.
- Filhos biológicos têm chance de herdar afinidade e potencial de talento, nunca nível, rank ou habilidades; adotados recebem potencial independente. IDs e vínculos parentais persistem na sessão.
- Menores ficam fora da simulação adulta, crescem mensalmente, estudam dos seis aos dezessete anos e entram na população adulta aos 18. Despertar e expedições são restritos a adultos neste protótipo.
- NPCs casados podem mudar de cidade e formar famílias autonomamente. Não criam filhos com o jogador sem sua ação. Custos mensais por dependente; painel de filhos e eventos.
- Teste adicional: `lua tests/family.lua`. Sem guarda judicial, nomes personalizados, simulação detalhada de educação, morte, sucessão ou salvamento. Regras e valores provisórios.

## Protótipo 0.12
- Mortalidade mensal a partir de 65 anos, crescente por faixa etária; morte natural garantida aos 105. Risco fatal em derrota de combate (incluindo aliados incapacitados), variável por rank do portal.
- Registro de falecidos, viuvez, saída da guilda, cancelamento de planos familiares pendentes. Vínculos genealógicos permanecem consultáveis.
- Patrimônio líquido, materiais, equipamentos, imóveis e empresas passam ao filho vivo mais velho (incluindo menores), ou ao parceiro sobrevivente na ausência de filhos. Dívidas são abatidas do dinheiro disponível; duplicatas de imóveis/empresas liquidadas por metade do preço base. Não há transferência de poderes.
- Após morrer, o jogador pode continuar como o descendente adulto vivo mais velho (Enter ou clique). Sem sucessor adulto, a partida termina. A nova geração mantém seu próprio histórico e o mundo anterior.
- Teste adicional: `lua tests/lifecycle.lua`. Regras provisórias: herdeiro único, sem testamento, sem seleção de sucessor menor, sem aposentadoria ou salvamento. Não há simulação de morte de menores.

## Protótipo 0.13
- Menu inicial com três partidas independentes. F6 retorna ao menu, F9 grava manualmente; autosave após ações por teclado/mouse e ao fechar.
- Preserva calendário, jogador, NPCs, famílias, falecidos, sucessão, economia, cidades, guildas, inventário, combate em andamento e estado do gerador aleatório.
- Formato próprio de dados, versionado, sem executar código do arquivo; referências compartilhadas e IDs numéricos preservados.
- Duas cópias alternadas por partida, verificação de checksum e leitura após escrita. Se uma cópia estiver corrompida, usa a outra válida. Se ambas estiverem inválidas, não sobrescreve.
- Sem exclusão de slots pela interface neste momento; os arquivos ficam no diretório de save do LÖVE com identidade `despertar-infinito`.
- Teste: `lua tests/save.lua`. Limite provisório de 8 MiB por payload; sem migração de versões futuras, sincronização em nuvem ou criptografia.

## Protótipo 0.14
- Novos slots abrem criação de personagem: nome, identidade, preferência romântica, cidade inicial e dois interesses distintos. Nenhum poder inicial, idade de 18 anos preservada. Cancelar não cria save.
- Painel principal reorganizado em atividades, história pessoal e estado dos portais/mundo; teclas antigas mantidas, F7 abre diário. Botões compartilham geometria de desenho e clique.
- Diário persistente de até 150 registros recentes, com ações, rupturas, eventos familiares e falecimentos; leitura de saves 0.13 sem diário permanece compatível.
- Teste adicional: `lua tests/character.lua`. Layout desktop provisório; ainda sem retratos, interface mobile definitiva ou eventos narrativos com escolhas.

## Protótipo 0.15
- Eventos narrativos contextuais com nove categorias iniciais: trabalho, vida civil, treinamento de despertados, reconstrução, dívidas, família, amizade, alertas de portais e negócios.
- A cada mês, chance provisória de 45% de evento elegível; intervalo de seis meses por categoria. A escolha não consome outro mês.
- Consequências em créditos, XP, carreira, confiança, afinidade, dívidas e infraestrutura; opções sem recursos são recusadas sem consumir o evento. Negócios podem dar lucro ou prejuízo.
- Evento pendente e histórico de categorias são persistidos, inclusive ao retornar ao menu; saves antigos recebem estado vazio. Diário registra escolhas.
- Teste adicional: `lua tests/events.lua`. Eventos ainda baseados em catálogo, não narrativa generativa; sem cadeias longas de missões.

## Protótipo 0.16
- População procedural: novos residentes adultos com nome, ID único, idade de 18 a 60 anos, patrimônio inicial, carreira, interesses, personalidade, preferência romântica e possível despertar prévio.
- Novas partidas começam com seis adultos simulados por cidade (incluindo jogador); a renovação mensal busca oito por cidade, até duas chegadas por mês e limite suave de 36 adultos para imigração.
- Cidades gravemente danificadas atraem menos habitantes; NPCs solteiros sem filhos ou guilda podem migrar para cidades mais prósperas, pagando viagem.
- Descendentes existentes nunca são removidos para respeitar limites. Planejamento familiar autônomo desacelera ao atingir 48 habitantes/planos no conjunto; decisões familiares do jogador preservadas.
- Contagem local na tela principal e cidades; navegação de páginas de NPCs por clique ou teclado. Liderança de guilda por ID, com compatibilidade para saves antigos.
- Teste adicional: `lua tests/population.lua`. Limites provisórios, não representam a população total das cidades. Sem simulação demográfica de larga escala; arquivos de save continuam compatíveis.

## Protótipo 0.17
- Quadro de contratos (F8) por cidade: serviços comunitários/reconstrução, entrega de materiais e fechamento de portais específicos.
- Contratos têm emissor, recompensa, prazo e requisitos; cada adulto pode aceitar um por vez. NPCs disputam os mesmos contratos.
- Serviços e entregas consomem um mês, pagam créditos e experiência profissional; entregas removem materiais. Portais concedem bônus somente ao contratante que participou de uma vitória válida.
- Expiração, abandono, fechamento por terceiros e morte encerram contratos; progresso e histórico limitado são persistidos. Saves antigos recebem quadro novo.
- Teste adicional: `lua tests/contracts.lua`. Emissores e recompensas são abstrações do sistema, sem orçamento individual ou criação manual de contratos. Valores provisórios.

## Protótipo 0.18
- Registro mundial (F10): rankings separados por fama dos caçadores, poder base (força + mana + resistência, sem equipamentos) e prestígio acumulado das guildas.
- Fama, confiança pública (-100 a 100), reputação local por cidade, contadores de vitórias, contratos e falhas. Rank oficial e nível permanecem independentes.
- Vitórias em portais aumentam fama e confiança proporcionalmente ao rank do portal; guildas recebem pontos uma vez por vitória, mesmo com vários membros participantes. Contratos concluídos e reconstrução voluntária aumentam reputação; abandono ou expiração de contrato aceito reduz confiança.
- Rankings consideram caçadores vivos avaliados e guildas existentes. Dados persistem automaticamente, sem reconstruir realizações anteriores ao 0.18; antigos saves começam a contabilizar a partir desta versão.
- Teste adicional: `lua tests/reputation.lua`. Pesos provisórios; fama não altera ainda a seleção de contratos, preços ou comportamento social dos NPCs.
