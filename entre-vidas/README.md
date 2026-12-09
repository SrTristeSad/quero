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

Testes: execute `lua tests.lua` dentro de `entre-vidas/`. Motor e testes verificados em Lua (50 simulações de 156 semanas, além dos casos específicos). Interface gráfica ainda não validada em LÖVE.
