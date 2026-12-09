# Alpha 0.4
No modo Animacao, abra Editor de poses. Clique na linha do tempo para selecionar um quadro (0 a 60, 30 fps), escolha uma das oito articulacoes e altere o angulo em passos de cinco graus. Editar cria uma chave automaticamente. Quadros intermediarios sao interpolados linearmente. O quadro zero e protegido. Use Tocar/Pausar ou espaco; setas movem o quadro ou ajustam o angulo.

Salvar animacao grava animation.avt no diretorio de dados do LOVE. Carregar valida os numeros e a versao sem executar codigo. Exportar quadro PNG salva a pose atual. Piscar e Fala sao efeitos opcionais de escala vertical das pecas selecionadas, nao fonemas nem sprites de olhos fechados; nao sao gravados na timeline.

O rig masculino experimental permanece independente do editor de corpos estaticos. Roupas animadas, outros biotipos e validacao visual ainda pendentes. Testes: lua tests/rig_test.lua e lua tests/timeline_test.lua, a partir da pasta avatar-studio.
