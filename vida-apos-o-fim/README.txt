VIDA APÓS O FIM — Protótipo 0.3

Como jogar no Windows:
1. Instale LÖVE 11.5: https://love2d.org/
2. Arraste a pasta vida-apos-o-fim (que contém main.lua) para love.exe.
3. Escolha uma profissão. Explore, coma, beba, durma e melhore seu abrigo.

A partida é salva automaticamente após cada ação. Iniciar nova partida substitui o salvamento anterior.
Não há instalador, executável independente, APK, mapa 3D, romance, filhos ou gerações jogáveis nesta versão.
O envelhecimento ocorre a cada 365 dias. A infecção zumbi não tem cura neste protótipo.

Arquivos:
main.lua: interface e integração com LÖVE.
character.lua: criação, atributos, XP, níveis e especializações por profissão.
people.lua: sobreviventes procedurais, necessidades, confiança, amizade e atividades diárias.
sim.lua: regras de sobrevivência e persistência sem dependência de LÖVE.
conf.lua: configuração de janela.
test.lua: testes da simulação; execute lua test.lua no diretório do projeto.

Todo o código é editável. Nenhum asset externo é necessário.
Regra de manutenção: alterar exclusivamente arquivos dentro de vida-apos-o-fim/. Não modificar a raiz, outros projetos ou configurações do repositório.

Novidades 0.2: até 40 sobreviventes conhecidos, moradores limitados pelo nível do abrigo + 1, encontros recorrentes, ajuda, amizade, simulação diária de moradores e conhecidos fora do abrigo. A interface Sobreviventes permite consultar cada personagem. O formato V2 lê automaticamente salvamentos V1; a próxima ação grava V2. Não há romance, filhos ou comunidades completas ainda.

Novidades 0.3: criação de personagem com nome, idade inicial (18–65), identidade, distribuição de cinco pontos e bônus por profissão. Atributos alteram resultados de exploração, tratamento, energia e conversas. XP por exploração, treino, construção e interações; cada nível concede um ponto de atributo. A ficha permite distribuir pontos. V3 aceita salvamentos V1 e V2, usando nome e atributos padrão quando ausentes. Romance ainda não implementado.