# Avatar Studio

Gerador de avatares 2D modulares em Lua e LÖVE2D, inspirado nas referências artísticas de Casos de Família (HQ).

## Escopo
- Bases corporais por biotipo e fase da vida, de bebês a idosos.
- Idade, biotipo e pose tratados separadamente.
- Cabelos, olhos, sobrancelhas, narizes, bocas, roupas e acessórios modulares.
- Recoloração por máscaras, pontos de ancoragem e compatibilidade por molde.
- Editor visual, geração aleatória, salvamento de personagens e exportação PNG.
- Núcleo reutilizável por outros jogos e suporte futuro a animação por recortes.

## Estrutura prevista
- `main.lua`: aplicação LÖVE2D.
- `src/avatar/`: núcleo de composição.
- `src/editor/`: interface de edição.
- `assets/`: sprites, máscaras e metadados.
- `tests/`: testes do núcleo.
- `docs/`: especificações dos moldes e importação.

## Restrição de desenvolvimento
Todas as alterações deste projeto devem permanecer dentro de `avatar-studio/`. Não modificar outros projetos, arquivos da raiz ou configurações compartilhadas do repositório.

## Estado
Inicialização do projeto. O código e os sprites de produção ainda não foram adicionados. As referências visuais não são sprites prontos para composição; o alinhamento deverá ser validado antes da expansão do catálogo.
