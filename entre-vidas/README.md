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

Testes: execute `lua tests.lua` (ou `texlua tests.lua`) dentro de `entre-vidas/`. A suíte inclui 50 simulações de 156 semanas, casos de relacionamento e família, carreira, dívida, serialização, recuperação de corrupção e falha de gravação. Os testes da 0.4 foram escritos, mas não executados nesta sessão: o acesso do ambiente local ao GitHub falhou por DNS. A interface gráfica também não foi validada em LÖVE.

Limitações atuais: não há imóveis adquiríveis, economia autônoma dos NPCs, juros, herança ou continuação por descendentes. O save persiste o estado da partida, mas não o estado do gerador aleatório.