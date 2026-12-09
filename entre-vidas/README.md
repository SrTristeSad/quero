# Entre Vidas

RPG de simulação da vida adulta, inspirado no gênero de simuladores de vida por escolhas. Projeto independente de `vida-apos-o-fim` e dos demais projetos deste repositório.

## Escopo definido
- Personagens adultos (18+) nas interações românticas.
- Orientação sexual autodeclarada independente das escolhas do jogador; heterossexual, homossexual, bissexual, pansexual ou indefinida.
- Amizades, vizinhança, namoro, casamento, separação, infidelidade e relacionamentos consensuais.
- NPCs com autonomia, atração, confiança, ciúme, fidelidade, limites e interesses próprios; rejeições são respeitadas.
- Trabalho, dinheiro, envelhecimento, família e reputação.
- Intimidade representada de forma não gráfica, sem tornar orientação uma barreira artificial.

## Decisões provisórias de implementação
Lua + LÖVE 11.x, interface 2D textual, progressão semanal. A primeira versão começa aos 18 anos e inclui interações sociais básicas; a simulação avançada de famílias, heranças, profissões, memória, reputação e salvamento será desenvolvida em etapas.

## Executar
Instale LÖVE em https://love2d.org/ e execute `love entre-vidas` a partir da raiz do repositório (ou arraste a pasta para love.exe).

## Isolamento
Toda alteração deste projeto deve ficar exclusivamente em `entre-vidas/`. Não modificar arquivos de outros projetos, nem a configuração compartilhada da raiz.

## Estado
0.1: protótipo inicial independente.

0.2: vínculos simultâneos por pares, casamento inicial dos vizinhos, namoros entre NPCs, qualidade dos relacionamentos, acordos de exclusividade ou abertura com consentimento mútuo, vínculos secretos e descoberta com perda de confiança e reputação. O jogador pode encerrar um vínculo sem eliminar os demais. A autonomia dos NPCs ainda é probabilística e limitada a quatro contatos iniciais. Não há salvamento, filhos ou casamento do jogador nesta versão.

0.3: até 24 contatos adultos gerados proceduralmente, nomes únicos, vizinhos e colegas, personalidades que influenciam conversa e atração. Pedidos de casamento exigem oito semanas de namoro, qualidade 75, confiança 70 e R$ 500; o NPC pode recusar. Planejamento familiar consensual, com R$ 1.000 de reserva e chegada abstrata em quatro semanas (não representa duração de gestação real nem processo legal de adoção). Filhos em coleção própria, sem interações românticas, com idade e cuidados; despesas de R$ 60 por semana até os 18 anos. Separação preserva filhos existentes e cancela planejamento pendente com devolução da reserva. NPCs também podem casar entre si. Não há ainda herança, guarda compartilhada, salvamento nem simulação jurídica.

0.4: economia com cinco profissões, experiência, treinamento, trabalho avulso, salários semanais, despesas básicas, despesas familiares, dívidas e pagamentos. Um emprego consome uma ação por semana; salários variam de R$ 420 a R$ 1.800. Os valores são parâmetros fictícios de balanceamento. O painel de economia exibe o extrato das 30 últimas movimentações. O salvamento automático utiliza dois slots alternados, validação de estrutura e recuperação da cópia válida mais recente; não executa código de arquivos de save. A opção Nova vida pede confirmação e substitui a partida ativa quando uma nova personagem é criada.

0.5: quatro tipos de moradia em bairros fictícios, aluguel, mudança, compra à vista e venda de imóveis, patrimônio imobiliário e custo semanal variável. A quitinete inicial preserva o custo básico de R$ 200 por semana. O jogador pode visitar praça, café, academia, bar e clube social para gerar contatos adultos com origem no local; cada visita consome uma ação e o preço indicado. O painel Cidade reúne imóveis e locais. Saves 0.4 são migrados sem apagar o estado financeiro ou social.

Regras provisórias: imóveis são comprados à vista e vendidos por 90% do preço; não se vende a residência ocupada. Há uma unidade de cada tipo de imóvel disponível ao jogador. A manutenção incide apenas sobre a residência ocupada; não há aluguel a terceiros, financiamento, mercado imobiliário dinâmico ou deslocamento físico. Locais sociais geram novos contatos até o limite de 24, não simulam encontros com contatos existentes.

0.6: economia independente dos NPCs, com emprego, experiência, salários, despesas, dívidas, promoções, desemprego e aquisição da residência. Os NPCs não compartilham dinheiro com o jogador. Cada personagem tem um local habitual semanal; a cidade informa quantos contatos conhecidos frequentam cada local. Visitas reencontram contatos existentes antes de criar novos, com prioridade a quem foi menos encontrado; reencontros permanecem disponíveis após atingir o limite de 24 contatos. O perfil mostra profissão, saldo, dívida, moradia, local habitual e encontros. Saves 0.4/0.5 recebem os novos dados dos NPCs por migração.

Limitações: rotinas são abstrações semanais, não movimentação física; patrimônio de NPCs limita-se à residência própria. O local habitual não implica cobrança de ingresso do NPC. Não há ainda empresas, renda conjunta de casais, herança ou sucessão.

0.7: atributos físicos e mentais, atividades, doenças abstratas, atendimento médico, envelhecimento, mortalidade, luto e encerramento da vida. NPCs falecidos permanecem no histórico, mas não trabalham, não aparecem nos locais e não mantêm relacionamentos ativos.

0.8: testamento, herança líquida, sucessão por descendente adulto, histórico de gerações e perfis de desenvolvimento dos filhos. A divisão padrão é igualitária; se houver um filho designado, metade do patrimônio líquido é destinada a ele e metade é dividida entre todos. Imóveis são convertidos ao valor de catálogo; dívidas são descontadas antes da distribuição. O sucessor recebe apenas sua parte em dinheiro e começa sem emprego, em moradia alugada. O calendário e os NPCs permanecem; vínculos do falecido são encerrados, e os antigos coparentes são marcados como familiares sem ações românticas. Os irmãos ficam no arquivo genealógico, não nos contatos românticos. Até 24 NPCs vivos e 120 registros históricos, até 50 gerações arquivadas. Os saves anteriores recebem atributos e dados de legado por migração.

Regras fictícias, não simulação de direito sucessório. Os perfis dos filhos combinam atributos dos cuidadores e cuidados recebidos, sem pressupor parentesco biológico. Filhos menores recebem sua parte registrada no histórico, mas não podem assumir o papel jogável. Não há ainda testamento para terceiros, herança de NPCs, guarda compartilhada, árvore visual ou simulação independente de irmãos arquivados.

Testes: execute `lua tests.lua` (ou `texlua tests.lua`) dentro de `entre-vidas/`. A suíte contém casos anteriores e novos cenários de saúde, sucessão, parentesco, divisão patrimonial e migração. O módulo legacy.lua foi testado isoladamente em texlua, com dependências simuladas e hash de blob idêntico ao publicado: 13.244 combinações de distribuição e um cenário de sucessão passaram. A execução integral do código remoto não foi realizada nesta sessão; o ambiente local não resolve github.com. A interface gráfica ainda não foi validada em LÖVE.

0.9: memória individual de até 16 registros por NPC, impressão acumulada de -100 a 100 e influência de ressentimento na aceitação de propostas românticas. Conversas, encontros, recusas, separações, ajuda, desculpas e descoberta de quebra de exclusividade deixam registros. Rumores só são publicados após descoberta de conflito envolvendo o jogador; circulam entre contatos vivos com bairro ou local habitual em comum, por até 12 semanas, e cada rumor afeta cada ouvinte uma vez. Convites sociais têm prazo de duas semanas, custo de R$ 30 e podem ser recusados sem penalidade. Ajuda financeira cobre até R$ 100 da dívida do contato; desculpas têm intervalo de quatro semanas. Memórias e rumores são reiniciados na sucessão para não atribuir os atos do falecido ao novo protagonista. O painel Vida social apresenta convites e alcance dos rumores, e o perfil permite alternar entre diário e memórias. Saves anteriores são migrados.

Limitações da 0.9: rumores são abstratos e sempre baseados em descoberta, sem notícias falsas ou rede de amizades entre NPCs; convites são de um tipo genérico. Os testes adicionais estão no arquivo tests.lua, mas ainda não foram executados de forma integrada. A interface LÖVE permanece sem validação gráfica.

0.10: catálogo de cinco eventos — encontro entre amigos (R$ 30), jantar a dois (R$ 65), festa na vizinhança (R$ 45), conversa sobre a relação (gratuita) e convite romântico (R$ 25). Convites consideram confiança, atração, orientação, curiosidade, compromissos, limites e interesse do NPC. Parentes e contatos indisponíveis não geram convites românticos. A aceitação de um convite romântico sinaliza interesse mútuo, mas não cria automaticamente um namoro; a proposta de namoro segue as regras existentes. Festas melhoram vínculos sociais no bairro, reconciliações aumentam a qualidade de um vínculo existente, e recusar convites não gera penalidade. O painel Vida social exibe contexto, custos, prazo e ações específicas. Eventos genéricos de saves 0.9 continuam válidos.

Limitações: um convite pendente por vez, sem cenas explícitas, sem agenda diária ou eventos com múltiplas etapas. Os preços e probabilidades são provisórios para balanceamento. Os testes foram adicionados; a suíte integrada e a interface gráfica ainda não foram executadas nesta sessão.

Próximas etapas: preferências românticas individuais, compatibilidade, interface profissional e balanceamento.

0.11: perfis de preferências separados de gênero e orientação. Seis hobbies, quatro expectativas de relacionamento, quatro estilos de afeto e três preferências de iniciativa romântica. O jogador edita seu perfil em Meu perfil, sem consumir ações. Os NPCs têm gostos individuais e revelam o perfil quando o jogador usa Conhecer melhor com confiança mínima de 40 (uma ação). A afinidade é um modificador limitado da avaliação de propostas e convites; não substitui interesse, limites, respeito à recusa ou acordos existentes. Também altera a probabilidade de novos casais entre NPCs. A sucessão reinicia o perfil editável do jogador e o conhecimento dos gostos alheios. Saves anteriores recebem valores padrão. As opções de iniciativa descrevem quem costuma iniciar a aproximação romântica, sem cenas ou mecânicas sexuais explícitas.

Limitações: preferências iniciais dos NPCs são distribuídas deterministicamente por índice, não por biografia. O perfil não simula gostos em múltiplos hobbies nem mudança espontânea das preferências. Testes de integração acrescentados; execução completa e validação visual ainda pendentes.

Próxima etapa: reformular a interface, navegação, legibilidade, responsividade e feedback das escolhas.


0.12: interface redesenhada em tema claro, menu lateral persistente, indicadores de semana, saldo, dívida e ações, painel inicial da vida, oito áreas de navegação, fichas de contatos com abas de perfil/memórias/gostos, diário, barras de atributos, feedback de ações, confirmação de nova vida e áreas com rolagem. Em janelas largas, o diário aparece em uma coluna independente; em janelas menores, fica no final do conteúdo. A escala visual preserva o layout mínimo virtual de 900 x 620. Espaço avança a semana; Escape cancela a confirmação de nova vida. O formato de save não foi alterado nesta etapa.

Validação: o módulo ui.lua foi copiado para o ambiente local e seu hash Git corresponde ao blob publicado. A sintaxe foi verificada com texluac e um teste com funções gráficas simuladas em texlua passou em cinco tamanhos, cobrindo escala, áreas de clique recortadas, controles desativados e limites de rolagem. O arquivo tests_ui.lua contém um teste de navegação integrado, ainda não executado porque o ambiente local não resolve github.com. A interface real não foi renderizada no LÖVE nesta sessão. A adaptação de layout por escala não equivale a uma interface móvel nativa.

Próxima etapa: executar a suíte integrada, corrigir regressões e balancear economia, progressão e relacionamentos antes da adaptação móvel.


0.13: revisão de estabilidade. Saúde agora converge para um patamar dependente da idade, evitando que a recuperação passiva anule a maior parte do envelhecimento. O condicionamento decai mais lentamente. A confiança não se deteriora indefinidamente abaixo do patamar de familiaridade, e os vínculos entre NPCs não possuem mais uma tendência aleatória permanentemente negativa. Contatos falecidos deixam de ter confiança e tempo de recusa atualizados. A leitura, validação, migração e escrita de saves têm proteção contra exceções de I/O e dados inválidos.

Validação executada: `texlua tests_stability.lua` passou em 100 simulações de 520 semanas (52.000 semanas e 1.248.000 atualizações de saúde dos NPCs), cobrindo economia, progressão profissional, compra de imóveis, saúde, envelhecimento e invariantes financeiros. Os seis módulos usados (economy.lua, city.lua, health.lua, npc_life.lua, preferences.lua e legacy.lua) e o arquivo de teste foram verificados por hash de blob Git idêntico ao conteúdo publicado; ui.lua também passou na verificação sintática. Os testes de falhas de leitura/gravação e histórico de NPCs foram incluídos em tests.lua, mas a suíte completa não foi executada: o ambiente local não consegue clonar o repositório, e a interface gráfica real não foi validada. A simulação de estabilidade não equivale a uma execução completa do jogo.

Comandos de validação a partir de entre-vidas/: `lua tests.lua`, `lua tests_stability.lua` e `lua tests_ui.lua` (ou texlua no lugar de lua). Próximas etapas: fechar as regressões integradas restantes, validar LÖVE graficamente e adaptar a interface para toque e Android.


0.14: layout vertical em janelas estreitas, largura lógica mínima de 360 e altura lógica mínima de 620, navegação inferior, botões de 44 unidades lógicas, rolagem por arrasto e distinção entre toque e arrasto. Um dedo controla cada gesto; eventos de mouse sintetizados pelo toque são ignorados. O layout de computador e formato de save permanecem.

Validação: texlua tests_touch.lua passou em sete resoluções simuladas: 320x568, 360x640, 390x844, 414x896, 768x1024, 900x620 e 1280x800. Testados toque simples, arrasto sem acionamento, segundo dedo, limites de rolagem e controles desativados. O hash Git de ui.lua testado corresponde ao publicado. Não houve teste em dispositivo Android, renderização real em LÖVE ou execução integrada nesta sessão. Tamanho lógico dos botões não garante tamanho físico em todos os dispositivos. Próxima etapa: empacotamento e teste de instalação Android.


0.15: empacotador Python para .love e APK de depuração. Usa lista explícita dos 13 arquivos Lua de runtime, ZIP reproduzível e verificação byte a byte. O build Android usa uma cópia temporária do love-android 11.5a com submódulos, dentro de .build-android/, nome Entre Vidas, ID br.com.srtristesad.entrevidas (provisório), versão 0.15, orientação retrato e variante embedNoRecordDebug. Os resultados ficam em dist/. O jogo mantém a identidade de save entre_vidas e não solicita microfone. O ícone do motor ainda é provisório.

No Windows, Linux ou macOS, abra um terminal em entre-vidas/:
- python build.py love — gera dist/entre-vidas-0.15.love (pode ser aberto no LÖVE 11.5).
- python build.py android — gera dist/entre-vidas-0.15-debug.apk se o ambiente estiver preparado.
- python tests_build.py — testa o empacotador sem Android SDK.

Requisitos Android: Git, Python 3, JDK 17 (JAVA_HOME), SDK Android API 34, NDK 25.2.9519653 e componentes de compilação do motor (instaláveis pelo Android Studio). Defina ANDROID_SDK_ROOT ou ANDROID_HOME. É necessária conexão para baixar o motor e dependências Gradle. Consulte https://github.com/love2d/love-android/tree/11.5a. O APK debug utiliza assinatura de desenvolvimento; não é uma versão pronta para Google Play. Para testar no aparelho, instale com adb install -r dist/entre-vidas-0.15-debug.apk ou transfira o arquivo gerado e abra no celular. Não existe APK compilado nesta sessão.

Validação: quatro testes offline passaram em Python sobre arquivos de teste artificiais: empacotamento reproduzível, preservação de arquivo anterior em caso de arquivo ausente, configuração Gradle e verificação de payload de ZIP simulando estrutura APK. O build.py local tem hash Git 095029e18c025ed310bea4bcc63b4e26313096db, idêntico ao publicado. O ambiente atual possui JDK 21, não JDK 17, não dispõe do Android SDK/NDK/adb e não resolve github.com. Compilação real, assinatura, instalação, teste gráfico e suíte integrada continuam pendentes. Próximo passo: validar o build em ambiente equipado e melhorar os recursos visuais.


0.16: retratos procedurais originais de NPCs e protagonista, determinados pelo nome e identificador, com variação de tons de pele, cabelo, penteado, roupa, fundo e óculos. Cabelos grisalhos após 65 anos e marca visual de falecimento. A ficha e os cartões de contatos exibem avatares; convites sociais mostram o anfitrião e ícone de evento. O diário agrupa informações por registro de semana e mostra pictogramas. Navegação com ícones vetoriais; todos os desenhos são produzidos em Lua, sem dependências de imagens externas. A aparência não modifica atributos, orientação ou regras sociais. O módulo art.lua integra o pacote 0.16; o comando de build permanece python build.py love ou python build.py android.

Validação executada: texlua tests_art.lua passou com 120 identidades (117 combinações distintas), 720 chamadas de retrato em três idades e dois estados de vida, 13 chamadas de ícones incluindo fallback, 10.656 chamadas simuladas de desenho, pilha gráfica equilibrada e estado de RNG preservado. Hash de art.lua testado: e5230cda2d60600651159d5d52c97460e13e25e3, idêntico ao GitHub. Não é um teste visual de pixels nem uma execução integrada do jogo. Os retratos são ilustrações geométricas simples, sem edição de aparência pelo jogador. Ícone Android, APK real e validação visual ainda pendentes. Próxima etapa: corrigir regressões integradas e preparar uma versão de teste jogável.


## 0.17 — Prévia de teste

Ao confirmar uma nova vida, ainda é possível voltar à vida anterior antes de iniciar outra partida. Iniciar uma nova partida substitui o save ativo. Execute `python verify.py` para rodar as seis suítes localmente, ou `python verify.py --package` para gerar um pacote somente após aprovação de todas. A execução integral do jogo, a interface real e o APK permanecem sem validação neste ambiente.
