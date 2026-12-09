# Vidas Infinitas 0.20 — Alpha visual

Simulador de vida com elementos de RPG, em Lua e LÖVE2D.

## Executar
Instale LÖVE 11.x (https://love2d.org/) e execute `love .` dentro desta pasta, ou arraste a pasta para love.exe.

## Escopo
Modificar exclusivamente `Vidas-Infinitas/`. Não alterar outros projetos nem configurações globais.

O jogador começa aos seis anos, com três ações por ano. A versão 0.2 adiciona genealogia, genes simplificados, casamento, separação, famílias autônomas de NPCs e sucessão por um filho vivo após a morte. O patrimônio é dividido entre os filhos vivos (o escolhido recebe eventual resto). Partidas 0.1 são migradas automaticamente. A população é limitada a 120 registros, incluindo falecidos; contatos manuais têm limite de 45. Nomes de bebês dos NPCs são provisórios. Não há simulação genética realista ou regras jurídicas de herança.

## Código
- sim.lua: motor original.
- family.lua: extensão de família e gerações.
- main.lua: interface.
- tests.lua e test_family.lua: testes.

## Testes
Execute `lua tests.lua` e `lua test_family.lua` nesta pasta. Testados localmente com Lua 5.4; interface com sintaxe validada, sem teste gráfico em LÖVE.

## Economia (0.3)
A aba Finanças permite comprar e vender uma casa, um carro e uma empresa, contratar crédito em parcelas de R$ 5.000 (limite de contratação R$ 20.000), amortizar dívidas e solicitar aposentadoria a partir dos 65 anos com 10 anos trabalhados registrados. Juros anuais de 8%, manutenção anual e despesas por dependente menor de idade. A empresa pode lucrar ou dar prejuízo. Na sucessão, bens são liquidados e dívidas abatidas antes da divisão da herança; dívidas excedentes não passam aos herdeiros. São regras fictícias, não regras econômicas ou jurídicas reais. Valores e limites são provisórios. Partidas 0.1/0.2 recebem automaticamente a estrutura econômica; anos trabalhados anteriores não são recuperáveis. NPCs mantêm a economia da versão anterior.

- economy.lua: extensão econômica independente.
- test_economy.lua: regressões econômicas; execute `lua test_economy.lua`. A execução dos novos testes e a validação gráfica ainda estão pendentes.

## Educação e carreira (0.4)
A aba Carreira contém três painéis: Educação, Habilidades e Empregos. Escolas e universidades públicas ou particulares, 6 habilidades treináveis, certificados ao atingir 50 pontos e 12 profissões com IDs estáveis. Entrevistas probabilísticas consomem uma ação, mesmo quando rejeitadas. Promoções exigem desempenho e experiência; cada nível acrescenta 25% do salário-base. A dedicação melhora o desempenho, que decai a cada ano; demissões podem ocorrer. Ao assumir um novo emprego ou herdar uma vida, a progressão profissional é reinicializada. Salvamentos antigos recebem os novos campos automaticamente. Custos, chances e critérios são fictícios e provisórios; não há universidades específicas por curso ou simulação completa de empregadores.
- career.lua: extensão de carreira.
- test_career.lua: regressões. Execute `lua test_career.lua` além dos testes anteriores.
- A execução dos novos testes e a validação gráfica permanecem pendentes.

## Rotina e saúde (0.5)
A aba Saúde agora tem Cuidados, Rotina e Hábitos. Quatro rotinas persistentes (alimentação, sono, higiene e lazer) afetam indicadores anuais; alterar uma rotina consome uma ação, não exige simular cada dia. Necessidades regulares são a opção inicial. Rotinas aprimoradas podem gerar despesas adicionais na idade adulta; saldo insuficiente vira dívida. Descanso, lazer e trabalho interagem com energia e estresse. Infecções, lesões e condições crônicas têm estados e tratamentos; hábitos de tabaco e álcool são restritos a personagens adultos e podem ser abandonados por ações de apoio. Os efeitos influenciam saúde, felicidade e desempenho profissional. Na sucessão, os novos indicadores são inicializados para o herdeiro. Valores, doenças e probabilidades são simplificações de jogo e não representam orientação médica. Não há simulação de necessidades individuais dos NPCs nesta versão.
- wellness.lua: extensão de rotina e saúde.
- test_wellness.lua: regressões; execute `lua test_wellness.lua` e as suítes anteriores.
- Testes de execução e validação gráfica ainda pendentes.

## Relações e personalidade (0.6)
Perfis com dois interesses, objetivo pessoal e progresso. Afinidade, confiança, tensão e até oito memórias por vínculo, identificados por pares de IDs familiares estáveis. A aba Pessoas tem lista de contatos, interações e perfil próprio. Conversas, atividades, presentes, discussões e reconciliação alteram relações. Confiança e tensão influenciam o início do namoro; crises de confiança podem ocorrer. NPCs criam vínculos de amizade ou conflito em interações anuais limitadas, além da simulação familiar anterior. Na sucessão, o perfil do herdeiro e vínculos já registrados são preservados. Partidas anteriores recebem os campos sociais na carga. Não há diálogo livre ou IA generativa; rivalidade é um estado de vínculo, não uma simulação de combate. A personalidade e os objetivos são simplificados.
- social.lua: extensão social.
- test_social.lua: testes de regressão; execute `lua test_social.lua`.
- Testes de execução desta versão ainda não realizados; a validação gráfica permanece pendente.

## Acontecimentos interativos (0.7)
Oito modelos de eventos condicionais: projeto escolar, bolsa, missão profissional, ajuda familiar, conversa de casal, reparo, amizade e descanso. Após avançar um ano há uma chance de evento, com peso e intervalo de três anos por tipo. O jogador escolhe entre alternativas de custo, relações, atributos e consequências futuras. Eventos pendentes impedem avançar ou executar ações e são preservados no salvamento. Consequências agendadas são aplicadas no próximo ano, com identificação do personagem e contato. O histórico guarda até 40 decisões. A sucessão cancela pendências da vida anterior. O conteúdo é inicial, sem mudança real de cidade ou simulação de infidelidade.
- events.lua: motor e catálogo de acontecimentos.
- test_events.lua: testes de regressão; execute `lua test_events.lua` e os testes anteriores.
- Testes de execução e validação gráfica desta versão ainda pendentes.

## Localização e moradia (0.8)
Seis cidades fictícias em Brasil, Portugal e Uruguai; três tipos de bairro. A aba Moradia mostra índices de renda, despesas básicas e oportunidades de entrevista. A mudança exige idade adulta, uma ação e saldo; se possuir casa, venda-a primeiro. Mudança de cidade encerra o emprego atual, mas preserva escolaridade e habilidades. Parceiro e filhos menores acompanham o jogador; outros contatos mantêm sua localização. A sucessão conserva a residência do herdeiro. Salvamentos antigos começam na cidade padrão Vila Aurora, bairro Residencial (índices 100%). Os valores são fictícios, em reais para todos os países; não há vistos, câmbio, mapa explorável, aluguel por imóvel ou economia regional dos NPCs. Preços de bens continuam globais.
- places.lua: catálogo regional.
- world.lua: residência e mudança.
- test_world.lua: regressões. Execute `lua test_world.lua`.
- Testes de execução e validação gráfica ainda pendentes.

## Patrimônio e empreendedorismo (0.9)
A aba Finanças foi dividida em Resumo, Empresa e Imóveis. Uma empresa pode atuar em comércio, serviços ou tecnologia, contratar e desligar funcionários, expandir até cinco níveis e divulgar serviços. A sede permanece na cidade de abertura; demanda, custos e habilidade de negócios afetam o resultado anual. A folha salarial é contabilizada no custo anual. É possível comprar até 20 imóveis de investimento (apartamento, casa de aluguel, loja comercial), anunciá-los, retirar anúncios e vender por 90% do preço pago. Aluguéis variam por localização; há vacância e manutenção. A residência principal continua separada. Na sucessão, o valor de liquidação dos novos bens e melhorias é incorporado ao patrimônio, sem dupla contagem do negócio. Partidas anteriores recebem os novos campos; negócios antigos são convertidos automaticamente. Valores provisórios e fictícios. Funcionários e inquilinos são contagens/estados econômicos, ainda não NPCs individuais; não há múltiplas empresas nem negociação de contratos.
- assets_model.lua: cálculo econômico dos novos ativos.
- enterprise.lua: ações de gestão.
- test_enterprise.lua: regressões; execute `lua test_enterprise.lua` e suítes anteriores.
- A execução dos testes e a validação gráfica ainda estão pendentes.

## Interface e legado (0.10)
Modo retrato para proporções estreitas, com navegação entre conteúdo, diário e opções, controles por toque e avanço anual fixo. Modo paisagem mantém a interface anterior. Avatares vetoriais procedurais, com tom de pele, cabelo, penteado e roupa personalizáveis sem gastar ações. Aba Legado: árvore familiar imediata, oito conquistas persistentes e histórico das gerações. Aparência dos herdeiros e NPCs preservada. Sem recursos gráficos externos, APK ou validação em aparelho real; os retratos são estilizados e não há editor de corpo. Testes de execução e validação visual pendentes.
- presentation.lua: aparência, conquistas e família.
- avatar.lua: desenho vetorial dos retratos.
- test_presentation.lua: regressões.

## Estabilização (0.10.1)
O salvamento usa um codec de dados limitado, sem execução de código, que rejeita conteúdo excedente, chaves duplicadas, números inválidos e campos básicos ausentes. A partida anterior válida é mantida em life.backup; um arquivo principal corrompido é preservado em life.corrupt (ou nome numerado) antes de ser substituído. A recuperação tenta o backup automaticamente. O carregamento está protegido contra erros de decodificação. A validação estrutural é básica, não cobre todos os campos das extensões. Corrigido o destaque de botões no modo retrato e o isolamento do estado gráfico dos avatares.

Para executar todas as suítes: `lua run_tests.lua` (ou `texlua run_tests.lua`). Para empacotar o jogo no formato .love, use `python build.py` e abra Vidas-Infinitas.love com LÖVE 11.5. O empacotador inclui somente módulos de execução; não inclui dados pessoais nem partidas. Não há APK. Testes locais isolados de codec e armazenamento realizados; a suíte completa da versão publicada e a validação gráfica continuam pendentes.

## Alpha de teste (0.10.2)
Abra **Vidas-Infinitas.love** com LÖVE 11.5 para testar sem montar o pacote manualmente. O arquivo contém somente os 17 módulos de execução. Correções: limite de idade dos NPCs, consistência de vínculos conjugais após morte e sucessão, rejeição de acontecimentos inválidos em saves e prevenção de dois cliques sobre a mesma tela antes de redesenhar. Foram acrescentados testes de borda familiar e integração (incluindo callbacks gráficos simulados). A execução integral das suítes e a validação gráfica em LÖVE permanecem pendentes. Não é uma versão estável nem um APK. A instalação do LÖVE é necessária.

## Histórias de vida (0.11)
O catálogo passa de 8 para 20 acontecimentos: 8 novos eventos comuns, condicionados à fase da vida e às relações ou patrimônio, e 4 continuações narrativas exclusivas. Escolhas na feira escolar, em projetos independentes, ações comunitárias e contratos empresariais podem gerar novos diálogos interativos um ou dois anos depois. As continuações são gravadas no save, têm prioridade sobre os eventos aleatórios e são canceladas ao trocar de geração. A chance anual de evento comum, quando há candidatos elegíveis, sobe de 55% para 65%. Conteúdo e valores são fictícios e provisórios. O novo teste test_stories.lua foi adicionado ao executor; não foi executado neste ambiente. Validação gráfica e execução integral da Alpha continuam pendentes.

## Família e criação (0.12)
A aba Legado > Criação permite adoção por personagens solteiros ou casados de 25 a 65 anos (faixas 0–4, 5–9 e 10–15, reserva familiar fictícia R$ 2.000, uma adoção por ano, até cinco dependentes para novas adoções). Não é uma representação do processo legal. Filhos adotivos têm os mesmos vínculos familiares e direitos de sucessão. Apoio, aprendizado, bem-estar e conflitos influenciam o desenvolvimento; há ações de tempo juntos, estudo, saúde e diálogo. Irmãos existentes ou nascidos pela simulação são identificados por pais compartilhados. A experiência de criação influencia a felicidade e inteligência ao assumir o herdeiro; não altera seus genes. Ainda não há guarda compartilhada, processo judicial, adoção por NPCs ou nascimento garantido de irmãos. O teste test_parenting.lua foi escrito, mas não executado nesta etapa. A validação gráfica continua pendente.

## Autonomia dos NPCs (0.13)
NPCs agora têm carreira, habilidades, desempenho, promoções, aposentadoria, renda, despesas, dívidas, felicidade e histórico próprios. Os salários e as despesas usam a localização individual; a economia antiga dos NPCs é desativada quando a nova camada está ativa. Adultos independentes sem parceiro nem filhos menores podem mudar de cidade dentro do país, com custo e perda do emprego anterior. NPCs próximos podem iniciar contato e registrar memórias. O painel Pessoas > Vida NPC exibe os dados do contato selecionado. Na sucessão, carreira, habilidades, dívidas e anos trabalhados do herdeiro são preservados. Regras simplificadas, sem migração de famílias inteiras, contratos reais ou IA generativa. A migração de saves antigos inicializa os novos campos, sem reconstruir históricos anteriores. O teste test_npc_life.lua foi adicionado, mas ainda não executado; validação gráfica pendente.

## Sociedade e economia dinâmica (0.14)
Cada cidade possui ciclos econômicos persistentes, preços, salários, oportunidades de trabalho e segurança. Os índices têm limites e afetam salários, despesas básicas, entrevistas, contratação dos NPCs e demanda/custos empresariais; não são estatísticas reais. O jogador pode contribuir para a comunidade e ganhar reputação. Quatro acontecimentos novos tratam de furto sofrido, objeto perdido, responsabilização e recuperação do bairro; escolhas podem gerar restituição, dívida e alteração da reputação. São regras fictícias, sem sistema penal realista, prisão, polícia simulada ou crime organizado. Moradia > Sociedade apresenta indicadores e histórico pessoal de ocorrências. Os ciclos permanecem na sucessão; a reputação individual reinicia. Preços de imóveis, aluguéis e custos de mudança ainda são estáticos. Os testes foram escritos; execução integral e validação gráfica pendentes.

## Lazer e viagens (0.15)
Saúde > Lazer oferece seis hobbies com progressão de 0 a 100: esporte, arte, música, jogos, leitura e culinária. Interesses pessoais aceleram a prática; os custos acompanham o custo de vida. Competições a partir de 12 anos e nível 35 têm resultados probabilísticos, experiência e possíveis prêmios/reputação, uma vez por hobby por ano. Adultos podem visitar outras cidades sem mudar a residência; passeios locais e viagens reduzem estresse e aumentam felicidade. Histórico e contadores persistem no save. O lazer individual reinicia na sucessão; não há minijogos interativos, festas com NPCs nem exploração de mapas nesta etapa. O módulo de lazer passou por teste isolado com dependências simuladas; test_leisure.lua e a integração completa ainda precisam ser executados em ambiente Lua/LÖVE.

## Carreiras públicas (0.16)
Carreira > Fama oferece cinco trajetórias paralelas ao emprego convencional: artista, escritor, músico, atleta e influenciador. Produzir uma obra exige dinheiro, energia e uma ação; qualidade depende de atributos, hobby e variação aleatória. Catálogo de até 60 trabalhos, divulgação, seguidores, fama e reputação pública. Rendimentos anuais diminuem com a idade da obra, e temporadas esportivas remuneram apenas o primeiro ano. Parcerias comerciais a partir de 18 anos e mil seguidores, uma por ano. A inatividade reduz a audiência. O catálogo permanece ao trocar de carreira, mas não é herdado; a sucessão reinicia os indicadores públicos. Valores e nomes de obras são fictícios, sem publicação online, criação de conteúdo real ou campeonatos jogáveis. Testes de execução e validação gráfica pendentes.

## Romance (0.17)
Pessoas > Romance permite configurar identidade e preferências de gênero (incluindo não buscar romance), escolher encontros gratuitos ou pagos, convidar adultos não aparentados e construir interesse recíproco. A recusa impede novas tentativas naquele ano; os convites recusados não cobram dinheiro. Namoro exige interesse 60 e encontro aceito, além das condições anteriores; casamento exige confiança 70 e tensão até 25. Ex-parceiros podem reconstruir amizade antes de um novo namoro; conflitos intensos podem levar o parceiro a terminar espontaneamente. Perfis antigos recebem preferências abertas e identidades iniciais procedurais, editáveis pelo jogador. A compatibilidade de NPCs entre si continua usando as regras antigas; adoção e demais mecânicas de família foram mantidas. Testes integrais e validação gráfica ainda pendentes.

## Clubes e círculos sociais (0.18)
Pessoas > Grupos contém cinco clubes locais (leitura, esporte, arte, tecnologia e culinária), inscrição em até três, reunião por clube a cada ano, desenvolvimento de habilidades e convívio com contatos que compartilham interesses. O círculo pessoal aceita até seis amizades locais com afinidade e confiança suficientes; encontros anuais exigem dois amigos na cidade. Dois novos acontecimentos interativos oferecem convites de amigos e atividades especiais em clubes. Vínculos utilizam IDs persistentes, contatos falecidos saem do círculo e mudanças de cidade encerram inscrições locais; amizades distantes permanecem no círculo. As atividades não alteram preferências nem iniciam romance automaticamente. Clubes ainda não geram NPCs novos por conta própria, e os grupos não são herdados. Valores e limites são provisórios. Teste de integração escrito; execução completa e validação gráfica pendentes.

## Ambições de vida (0.19)
Legado > Metas oferece sete ambições opcionais, cada uma com três marcos (21 metas). O jogador pode trocar de ambição ou voltar ao modo livre sem gastar ações. A ambição ativa registra o melhor progresso observado e concede 100, 200 ou 300 pontos por marco, uma vez por personagem, sem alterar o dinheiro. Marcos podem ser conquistados fora de ordem e não são perdidos. Na sucessão, a pontuação e o número de marcos do antecessor são arquivados (até 100 gerações), e o novo personagem escolhe suas metas livremente. Os objetivos sociais anteriores permanecem independentes. Os pontos são somente indicadores de legado, sem loja ou vantagens. O módulo de ambições foi testado isoladamente com dependências simuladas; o teste de integração foi escrito, mas a suíte completa e a validação gráfica permanecem pendentes.

## Primeira camada visual (0.20)
Vida agora abre um cenário interativo (quarto, sala ou cozinha) com objetos clicáveis, personagem temporário, movimento até a posição do objeto e poses visuais breves. Cama = descanso; mesa do quarto = estudo; sofá/mesa da cozinha = lazer e relaxamento; tapete = exercício. A ação é validada e registrada pela simulação no clique, antes da animação, evitando perda ou duplicação ao trocar de tela. As três ações anuais permanecem; Atributos mantém o painel antigo. Os cenários são vetores provisórios, não a arte aprovada. O controlador scene_state.lua foi testado isoladamente com texlua; a execução gráfica e a integração integral continuam pendentes.

### Integração do gerador externo de avatar
O jogo não implementa nem altera o gerador. Opcionalmente, adicione nesta pasta um módulo avatar_provider.lua retornando uma tabela com a função draw(person,x,y,height,pose,phase,facing). Coordenadas de pé/âncora no cenário lógico de 430x260; altura em pixels lógicos, pose idle/walk/rest/study/exercise, phase em radianos, facing -1/+1. O objeto person contém uid, age, appearance, romanceProfile e demais campos existentes. O provedor controla apenas desenho, sem mutar a simulação, e deve restaurar o estado gráfico. Sem provedor, usa-se um marcador corporal temporário. Recursos opcionais podem ficar em avatar_assets/; build.py inclui o módulo e essa pasta se presentes. Outros módulos Lua exigidos pelo provedor precisam ser incorporados ao build quando a integração for definida. A API é uma proposta de integração, não um requisito definitivo do gerador externo.
