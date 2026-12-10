# Estou Louco

Nova base: EDGE-Classic 1.53 (C++ com Lua integrado), Windows x64. O motor LinuxDOOM 1.10 anterior foi preservado na branch backup-estou-louco-linuxdoom. O protótipo utiliza Freedoom Phase 2 como conteúdo temporário livre, sem os dados comerciais de DOOM.

## Jogar no Windows

Execute **JOGAR.bat**. Na primeira execução, PREPARAR.ps1 baixa o executável oficial EDGE-Classic 1.53 de 64 bits, verifica o SHA-256 publicado no GitHub e baixa Freedoom. Não é necessário instalar CMake, MSYS2, Git ou Lua para jogar. Requer internet na primeira execução; depois funciona offline. O título da janela e a configuração local são definidos por branding.cfg. A tela de título e os níveis ainda pertencem ao conteúdo de teste.

## Desenvolver

A fonte integral do EDGE-Classic será importada em engine/ pelo workflow de migração (commit upstream fixo indicado em UPSTREAM.txt). Se a importação ainda não estiver presente, OBTER_FONTE.ps1 pode obter a mesma versão localmente. O diretório engine/ pode ser editado diretamente depois da importação. Para compilar, instale Visual Studio 2022 Build Tools com Desktop Development with C++ e CMake; execute COMPILAR.bat e depois JOGAR.bat. O compilador utiliza a configuração MSVC x64 documentada pelo projeto original. A compilação própria ainda precisa de validação.

## Lua e conteúdo

EDGE-Classic já possui Lua nativo. A API é diferente da nossa API provisória doom.*; o script da base anterior não foi copiado para evitar incompatibilidade. A API nativa fica em engine/edge_defs/scripts/lua/edge_api.lua e o HUD original em engine/edge_defs/scripts/lua/edge_hud.lua. DDF, RTS, mapas WAD/UDMF e pacotes EPK permitem customizar o jogo. Ainda não alteramos a jogabilidade ou os assets: primeiro vamos testar o motor.

Documentação: https://github.com/edge-classic/EDGE-classic e https://github.com/dashodanger/EDGE-classic/wiki.

## Licenças e distribuição

EDGE-Classic: GPL-3.0, preserve os avisos e forneça o código correspondente quando distribuir o executável. Freedoom: licença própria e créditos incluídos no download. As artes originais do futuro jogo poderão ter licença separada quando independentes. Não distribuir WADs comerciais sem autorização. Consulte LICENSE e UPSTREAM.txt.
