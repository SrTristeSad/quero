# Estou Louco — protótipo do motor

Motor **LinuxDOOM 1.10** original da id Software (GPL-2.0), com camada SDL2 e Lua 5.4 incorporado ao executável. Os arquivos originais de plataforma foram mantidos para referência; o CMake compila os substitutos em port/. A ABI ainda é 32 bits para respeitar os formatos e ponteiros históricos.

## Windows 10/11

**Pacote portátil:** execute JOGAR.bat na pasta dist/EstouLouco. Não requer CMake, MSYS2 ou Lua instalados na máquina do jogador. Os dados e a DLL SDL2 são incluídos pelo empacotador.

**Compilar do código:** instale MSYS2, atualize com pacman -Syu e execute COMPILAR.bat. O script usa somente GCC i686 do MSYS2 e baixa SDL2 2.32.10 e Lua 5.4.9 com SHA256 fixo. O CMake antigo permanece como opção. Execute JOGAR.bat para iniciar. TESTAR.bat executa o motor real em modo sem janela, verificando 105 callbacks Lua e frames renderizados; o teste tem limite de 45 segundos. EMPACOTAR.ps1 cria a pasta portátil após a compilação.

## Controles iniciais

W/S: avançar/recuar; A/D: deslocar lateralmente; mouse ou setas esquerda/direita: virar; botão esquerdo ou Ctrl: atirar; E: usar portas e interruptores; Shift: correr; números: armas; Tab: automapa; Esc: menu. Para usar as teclas novas, remova a configuração antiga se necessário.

## Lua

Edite scripts/main.lua. O motor chama on_tick(tick) a cada tic de uma partida local ativa, fora de demonstrações e pausas. Exemplo:

    function on_tick(tick)
        local p = doom.player()
        if p and p.health < 20 and tick % 35 == 0 then
            doom.heal(1)
        end
    end

API inicial: doom.player() retorna health, armor, map, episode, tick, kills, items e secrets; doom.message(texto) escreve no HUD; doom.heal(n) recupera até 100 de vida. -lua caminho.lua substitui o script padrão; -nolua desativa scripts. Erros Lua são registrados e desativam o script. Scripts locais têm acesso às bibliotecas padrão de Lua, portanto execute apenas scripts confiáveis.

## Recursos e licenças

Os WADs comerciais do DOOM não estão incluídos. O launcher usa Freedoom, que possui recursos e níveis livres sob sua própria licença; preserve os arquivos de licença e créditos instalados em data/. Código original: https://github.com/id-Software/DOOM. Dados: https://github.com/freedoom/freedoom/releases/tag/v0.13.0. Lua: https://lua.org/license.html. SDL2: https://github.com/libsdl-org/SDL.

## Estado desta versão

Camada de vídeo, entradas, temporização, áudio PCM e API Lua implementadas. Música MUS/MIDI e multiplayer ainda não implementados. Mapas e limite de salvamento do motor histórico ainda podem exigir correções. O código inclui compilador direto, teste de integração e empacotamento. A aprovação do teste e a execução gráfica real devem ser verificadas separadamente.
