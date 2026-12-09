# Vidas Infinitas 0.2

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
