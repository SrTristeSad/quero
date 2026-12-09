# Alpha 0.5 — Vestuario deformavel
No modo Animacao, selecione Roupa superior ou Roupa inferior e use as setas para escolher uma peca. O botao Malha liga/desliga a renderizacao de vestuario. Posicao, escala e cor usam os ajustes existentes do editor, compartilhados com a versao estatica. A malha acompanha as poses prontas e a linha do tempo.

A grade de 16 x 20 celulas (357 vertices, 640 triangulos) usa pesos por regiao e transformacoes de ossos em relacao a pose neutra. Oito partes superiores e seis inferiores possuem perfis iniciais. Os vertices sao atualizados a cada quadro, com textura do atlas original. As roupas de manga longa e calcas recebem pesos adicionais de cotovelos e joelhos.

As folhas de roupas sao frontais e o rig e em tres quartos: o encaixe inicial e experimental, especialmente em poses extremas. Nao ha simulacao de tecido, mascara de oclusao da pele, ajuste individual dos vertices, sapatos articulados ou novos biotipos. A escala e posicao ainda precisam de calibracao. O ZIP permanece externo.

Teste puro: lua tests/skinning_test.lua. Os testes verificam topologia, pesos, identidade da pose neutra, coordenadas finitas e acompanhamento de uma articulacao. A validacao visual requer LOVE 11.5 e o pacote original.
