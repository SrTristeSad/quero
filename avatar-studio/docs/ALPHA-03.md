# Alpha 0.3 — Rig experimental
O modo Animacao usa a folha original de membros separados, com 21 componentes identificados pelo canal alfa. O esqueleto tem cadeias de ombro, cotovelo, pulso, quadril, joelho e tornozelo. A pose e calculada em Lua puro, separada do renderizador.

No painel esquerdo, alterne Modo: avatar / Modo: animacao. Clique no nome da animacao para alternar parado, andando, correndo, acenando e apontando. Pausar congela a pose; Ossos mostra as articulacoes; Reiniciar pose volta ao inicio. Exportar PNG salva o quadro atual, sem as linhas de debug.

O rig e apenas masculino adulto, independente do biotipo selecionado no editor estatico. Rosto, cabelo e cor de pele sao compartilhados. Roupas, acessorios, demais biotipos, colisao de membros e animacao facial ainda nao foram integrados ao rig. A folha contem roupa intima incorporada ao quadril; a peca de pescoco separada nao e empilhada porque a cabeca ja inclui pescoco. As poses sao procedurais e precisam de validacao artistica.

Teste numerico: na pasta avatar-studio execute `lua tests/rig_test.lua`. O editor requer LOVE 11.5 e o Downloads.zip original conforme IMPORTACAO.md.
