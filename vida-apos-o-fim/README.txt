VIDA APÓS O FIM — Protótipo 0.17

Como jogar no Windows:
1. Instale LÖVE 11.5: https://love2d.org/
2. Arraste a pasta vida-apos-o-fim (que contém main.lua) para love.exe.
3. Escolha uma profissão. Explore, coma, beba, durma e melhore seu abrigo.

A partida é salva automaticamente após cada ação. Iniciar nova partida substitui o salvamento anterior.
Não há instalador, executável independente, APK, ou mapa 3D nesta versão.
O envelhecimento ocorre a cada 365 dias. A infecção zumbi não tem cura neste protótipo.

Arquivos:
main.lua: interface e integração com LÖVE.
character.lua: criação, atributos, XP, níveis e especializações por profissão.
family.lua: planejamento familiar, chegada de filhos, cuidados, educação e atributos herdáveis.
people.lua: sobreviventes procedurais, necessidades, confiança, amizade e atividades diárias.
climate.lua: clima sazonal fictício, temperatura corporal, higiene e mal-estar.
gear.lua: equipamento, munição, desgaste, reparos, saque e combate abstrato.
story.lua: acontecimentos, escolhas, efeitos futuros e histórico.
animals.lua: pecuária, alimentação, reprodução e produção.
politics.lua: aprovação, eleições, regras políticas e sucessão de liderança.
territory.lua: regiões, disputas, mediação e administração territorial.
settlement.lua: administração do assentamento do jogador, moradias, funções e defesa.
factions.lua: assentamentos, produção, população, liderança e diplomacia.
trade.lua: caravanas, escambo, estoque e preços por escassez.
legacy.lua: sucessão, parentescos e histórico das gerações.
farm.lua: produção diária, horta, captação de água e sazonalidade.
routine.lua: avanço automático do tempo, reservas e interrupções.
sim.lua: regras de sobrevivência e persistência sem dependência de LÖVE.
conf.lua: configuração de janela.
test.lua: testes da simulação; execute lua test.lua no diretório do projeto.

Todo o código é editável. Nenhum asset externo é necessário.
Regra de manutenção: alterar exclusivamente arquivos dentro de vida-apos-o-fim/. Não modificar a raiz, outros projetos ou configurações do repositório.

Novidades 0.2: até 40 sobreviventes conhecidos, moradores limitados pelo nível do abrigo + 1, encontros recorrentes, ajuda, amizade, simulação diária de moradores e conhecidos fora do abrigo. A interface Sobreviventes permite consultar cada personagem. O formato V2 lê automaticamente salvamentos V1; a próxima ação grava V2. Não há romance, filhos ou comunidades completas ainda.

Novidades 0.3: criação de personagem com nome, idade inicial (18–65), identidade, distribuição de cinco pontos e bônus por profissão. Atributos alteram resultados de exploração, tratamento, energia e conversas. XP por exploração, treino, construção e interações; cada nível concede um ponto de atributo. A ficha permite distribuir pontos. V3 aceita salvamentos V1 e V2, usando nome e atributos padrão quando ausentes. Romance ainda não implementado.

Novidades 0.4: amizades podem evoluir para namoro e casamento (uma união simbólica no abrigo). O NPC possui afinidade e disposição própria para romance; pode recusar pedidos. Namoro exige amizade, confiança 75 e afinidade 50. Casamento exige sete dias de namoro, confiança 85 e afinidade 80. Nesta versão, o jogador pode ter um relacionamento ativo por vez. NPCs podem terminar por baixa confiança ou abandonar o abrigo. Separação voluntária requer confirmação. O salvamento V4 lê versões V1–V3; conhecidos antigos ganham afinidade zero e disposição inicial determinada pelo ID. Ainda não há filhos, gravidez, genética, nem romance entre NPCs.

Novidades 0.5: menu Família, planejamento de nascimento (280 dias) ou acolhimento (7 dias), com concordância do parceiro, condições mínimas de saúde e suprimentos, e vaga reservada no abrigo. A gestação é uma abstração de jogo, sem definição de sexo biológico ou de quem gesta. Filhos têm idade, saúde, vínculo, educação e atributos; cada filho vivo ocupa uma vaga e consome diariamente um alimento e uma água. A gestação também requer suprimentos extras. Os atributos no nascimento combinam os atributos do jogador com um perfil simplificado do parceiro; no acolhimento são aleatórios. V5 lê V1–V4 com família vazia. Ainda não é possível jogar como descendente; não há avanço rápido de anos, nem famílias entre NPCs.

Novidades 0.6: rotina automática de 1, 7, 30 ou 365 dias, simulada hora a hora pelo mesmo relógio do jogo. Come e bebe conforme as necessidades, dorme à noite ou quando está cansado, e preserva a reserva diária do abrigo. Interrompe por falta de recursos, saúde em queda, infecção, encontros ou alterações relevantes de NPCs e família. Não coleta recursos automaticamente nem concede XP. O relatório distingue o tempo efetivamente passado e o consumo pessoal; os moradores mantêm seu consumo e atividades normais. Não muda o formato V5 de salvamento. Ainda não há agricultura ou sucessão; avançar períodos longos depende do estoque.

Novidades 0.7: menu Produção, horta e captação de água com níveis 1–5 limitados pelo abrigo. A horta consome 1 água/dia por nível e entrega 8 alimentos por nível a cada quatro dias irrigados; o ciclo pausa sem água e o replantio está incluído no rendimento. A captação oferece 3–5 águas/dia por nível conforme estação (modelo abstrato, sem meteorologia real). O estoque é produzido antes do consumo de moradores e família, inclusive na rotina automática. V6 lê V1–V5, iniciando produção em nível zero. Ainda não há criação de animais, deterioração dos estoques, comércio ou sucessão.

Novidades 0.8: ao morrer, é possível continuar como filho adulto (18+) vivo da geração atual. O calendário, recursos, construções e NPCs são mantidos; atributos e educação do sucessor determinam a nova ficha. Os vínculos românticos anteriores não são herdados; os pais registrados e parceiros ativos anteriores são identificados como familiares, sem romance. Irmãos permanecem no abrigo. Antecessores deixam de consumir recursos como dependentes e ficam no registro familiar. O histórico registra nome, idade e dia de falecimento. A morte por velhice aos 95 anos é uma regra simplificada e provisória. V7 lê V1–V6. Ainda não há sucessão por menores, filhos de NPCs independentes ou árvore genealógica gráfica; registros limitados a 1000.

Novidades 0.9: caravanas itinerantes com estoque próprio chegam pela primeira vez dois dias após o início (ou migração de uma partida antiga), permanecem dois dias e retornam após 5–7 dias. Escambo sem moeda entre alimento, água, medicamentos e materiais, com quantidades de 1–10, preços marginais por escassez, margem comercial e influência do carisma. Cada troca leva uma hora e transfere recursos reais entre os estoques. O avanço de tempo tem opção de parar na chegada da caravana. V8 lê V1–V7, inicializando o comércio ausente. Ainda não há facções, rotas físicas ou moeda; as caravanas são entidades comerciais abstratas.

Novidades 0.10: três assentamentos regionais independentes, com especialidades, estoques, consumo, crescimento populacional, ataques abstratos de infectados, defesa e renovação anual de liderança. A interface Comunidades permite estabelecer contato, doar recursos, reforçar defesas e negociar alianças; há limite de uma interação diária por assentamento. Alianças oferecem dois alimentos e duas águas por semana se houver excedente. Reputação e alianças pertencem ao abrigo e persistem na sucessão. V9 aceita V1–V8, inicializando assentamentos ausentes. Populações são agregadas, não NPCs individuais; não existem ainda guerras entre comunidades, mapa territorial ou fundação de novos assentamentos.

Novidades 0.11: fundação do assentamento com abrigo nível 3, dois moradores e oito materiais. Moradias adicionais aumentam a capacidade em duas vagas por nível. Recrutamento abre o encontro normal e respeita a disponibilidade de espaço e a decisão do NPC. Funções de agricultura, captação, oficina, enfermaria e vigia substituem a produção profissional espontânea dos moradores alimentados e saudáveis. Regra de reserva de emergência suspende tarefas não essenciais quando os estoques estão baixos; a regra cooperativa mantém tarefas regulares. Ataques abstratos de infectados a cada 14 dias, mitigados por defesas e vigias, interrompem a rotina automática. V10 lê V1–V9 e mantém o assentamento entre gerações. Ainda não existem mapa territorial, eleição, leis detalhadas nem conflitos entre facções.

Novidades 0.12: três regiões disputadas por pares de comunidades, tensão semanal, trégua e resolução abstrata de disputas conforme população, defesa e produção. Disputas reduzem estoques dos envolvidos; não há combate tático. Mediação exige reputação 20 com ambas e transfere quatro alimentos e quatro águas, reduzindo tensão e estabelecendo 14 dias de trégua. Assentamento próprio com duas alianças pode negociar administração de uma região de baixa tensão por dez materiais; gera três unidades do recurso regional por semana. O jogador pode devolver a administração. Interface Territórios e opção de pausa na rotina ao ocorrer mudança territorial conhecida. V11 lê V1–V10. Regiões são abstratas, sem mapa navegável, deslocamento físico ou guerras do jogador.
A administração regional é revogada na atualização diária se uma das duas alianças for rompida ou uma comunidade deixar de existir.

Novidades 0.13: governo eletivo do assentamento próprio. Mandatos de 30 dias; moradores adultos votam conforme aprovação, confiança, personalidade e carisma. Aprovação varia diariamente com suprimentos e confiança. Reuniões permitem recuperar apoio. Baixa aprovação pode antecipar eleições. O jogador derrotado continua vivendo, mas não pode controlar moradias, atribuições, políticas do assentamento, recrutamento, alianças ou administração territorial. As tarefas existentes continuam. Renúncia convoca eleição no dia seguinte. O cargo não é hereditário; após morte do líder o conselho assume e a sucessão familiar exige nova eleição. Assembleia aberta e conselho de emergência são regras políticas iniciais; o conselho reduz aprovação quando há abundância. V12 lê V1–V11. A oposição é um candidato NPC selecionado automaticamente; não há partidos, votação de cada lei, IA governamental autônoma ou campanhas complexas.

Novidades 0.14: instalações de criação com até cinco níveis, galinhas e cabras, aquisição de um casal de cada espécie por visita de caravana, reprodução e maturação simplificadas. Cada nível comporta seis galinhas e três cabras. Animais consomem alimento e água; a horta fornece forragem abstrata e reservas humanas têm prioridade. Fêmeas adultas produzem ovos/leite diariamente quando saudáveis; abate de adulto fornece carne. Os produtos viram unidades do estoque comum, com contadores de produção por espécie. Escassez reduz saúde e interrompe o avanço automático; cinco dias consecutivos sem suprimentos podem eliminar uma criação saudável. V13 lê V1–V12. Não há genética animal, gestação individual, estoque separado de produtos ou preço de animais negociável.

Novidades 0.15: cinco acontecimentos contextuais com duas decisões cada, incluindo pedidos de ajuda, vazamento, discussão, exploração narrativa e doença de um morador. Os eventos começam após cinco dias e reaparecem em intervalos de 5–7 dias; aguardam a conclusão de encontros existentes. Decisões alteram recursos, moral, saúde ou confiança. A ajuda à viajante gera um retorno cinco dias depois. O avanço automático para diante de escolhas pendentes e as demais ações ficam bloqueadas até resolução. Histórico dos últimos 24 acontecimentos e persistência V14 com leitura V1–V13. Os eventos usam modelos de texto e seleção determinística, não IA generativa. As consequências e o histórico permanecem na sucessão.

Novidades 0.16: inventário fixo inicial de cinco tipos de equipamento (faca, machado, pistola, casaco reforçado e colete), uma arma e uma proteção equipadas, condição de 0–100, reparos com materiais e munição genérica. A exploração pode encontrar equipamentos; os confrontos com infectados são resolvidos por atributos, habilidade, postura, condição e proteção. Três posturas selecionáveis antes da exploração. Equipamento quebrado fica indisponível até ser encontrado novamente; reparo exige condição acima de zero. V15 lê V1–V14, inicializando faca e casaco. O inventário permanece no abrigo na sucessão. Combate é abstrato, sem turnos individuais ou mapa tático.

Novidades 0.17: clima determinístico por dia, estação e hora, chuva e tempestades, temperatura externa e corporal em décimos de grau, isolamento térmico conforme roupa equipada e sua condição, umidade e sede extra em calor durante exploração. O abrigo permite secar roupas e recuperar temperatura. Higiene decai no tempo; banho usa uma água e a rotina automática cuida da higiene se houver reservas. Mal-estar genérico por higiene baixa tem recuperação gradual com higiene e repouso, e tratamento simplificado com medicamento; não cura a infecção dos infectados. A tela Saúde mostra os indicadores. V16 lê V1–V15; condições pessoais reiniciam na sucessão. O clima não representa uma região real e não altera ainda os rendimentos agrícolas existentes. Doenças e temperatura são abstrações de jogo, não simulação médica.