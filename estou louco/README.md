# Estou Louco

Nova base: EDGE-Classic 1.53 (C++ com Lua integrado), Windows x64. O motor LinuxDOOM 1.10 anterior foi preservado na branch backup-estou-louco-linuxdoom. O protótipo usa texturas, sons e monstros livres do Freedoom Phase 2, mas o primeiro mapa é uma masmorra original.

## Jogar no Windows

No pacote portátil, execute **JOGAR.bat**. O executável modificado e Freedoom acompanham o pacote; não é necessário instalar compiladores para jogar. Na cópia do repositório, COMPILAR.bat requer Visual Studio 2022 Build Tools com C++ e CMake. O menu principal, dificuldade, opções e slots de salvar/carregar usam cursor visível, seleção ao passar o mouse e clique esquerdo. Clique direito retorna ou fecha o menu. O teclado continua funcionando. Opções de rede/bots ainda usam a navegação original por roda/teclado.

## Desenvolver

A fonte integral do EDGE-Classic está em engine/, com alterações próprias de menu sobre o commit upstream indicado em UPSTREAM.txt. O diretório engine/ pode ser editado diretamente depois da importação. Para compilar, instale Visual Studio 2022 Build Tools com Desktop Development with C++ e CMake; execute COMPILAR.bat e depois JOGAR.bat. O compilador utiliza a configuração MSVC x64 documentada pelo projeto original. A compilação própria e o menu de mouse ainda precisam de validação.

## Pacote e teste

EMPACOTAR.ps1 gera dist/EstouLouco com o executável compilado, Freedoom e o código-fonte correspondente. TESTAR.ps1 inicia o mapa 1, verifica a mensagem de inicialização do motor e recolhe logs. Esse teste não comprova controles, áudio ou jogabilidade em uma máquina física. O empacotador verifica a árvore Git usada na compilação e inclui a fonte correspondente.

## Lua e conteúdo

EDGE-Classic já possui Lua nativo. A API é diferente da nossa API provisória doom.*; o script da base anterior não foi copiado para evitar incompatibilidade. A API nativa fica em engine/edge_defs/scripts/lua/edge_api.lua e o HUD original em engine/edge_defs/scripts/lua/edge_hud.lua. DDF, RTS, mapas WAD/UDMF e pacotes EPK permitem customizar o jogo. O conteúdo próprio fica em game/lua/main.lua. GERAR_CONTEUDO.ps1 monta um PWAD com MAP01 em formato UDMF, UMAPINFO e o lump LUAHUDS, carregado por JOGAR.bat. O script delega o desenho ao HUD original e registra a execução do Lua e do primeiro frame. Armas e tipos de inimigos permanecem os originais; o primeiro mapa e a distribuição dos inimigos são novos. Edite o Lua e reinicie o jogo; não precisa recompilar C++. O teste de inicialização verifica também os marcadores do script próprio.

Documentação: https://github.com/edge-classic/EDGE-classic e https://github.com/dashodanger/EDGE-classic/wiki.

## Masmorra MAP01

A planta em game/maps/MAP01/layout.txt é uma referência da geometria atual (não é lida pelo motor). O arquivo editável TEXTMAP.txt contém a geometria UDMF, também utilizável por editores de mapas compatíveis. UMAPINFO.txt define o nome A Masmorra e o encerramento do protótipo após uma saída. Há 202 áreas transitáveis de 128 unidades, 33 ciclos independentes de percurso, quatro becos sem saída além de dois ramos com interruptores de saída. Os dois caminhos de saída estão ligados à área inicial; os caminhos mínimos têm 58 e 54 células. Há 18 inimigos, munição, saúde, uma escopeta e armadura. A geometria foi verificada por conectividade e compartilhamento de arestas, mas ainda precisa de teste no motor.

Legenda da planta (contém spoilers): # parede; . passagem; S início; E saída; M/G inimigo; A munição; H saúde; W escopeta; C armadura. Para editar o nível, altere TEXTMAP.txt (ou use um editor UDMF e exporte o TEXTMAP) e rode JOGAR.bat. A planta é apenas documentação. O motor constrói os nós de renderização automaticamente.

## Licenças e distribuição

EDGE-Classic: GPL-3.0, preserve os avisos e forneça o código correspondente quando distribuir o executável. Freedoom: licença própria e créditos incluídos no download. As artes originais do futuro jogo poderão ter licença separada quando independentes. Não distribuir WADs comerciais sem autorização. Consulte LICENSE e UPSTREAM.txt.
