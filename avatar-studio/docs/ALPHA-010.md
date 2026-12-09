# Alpha 0.10 — Calibração compartilhada

Ajuste uma peça no painel estático usando posição e escala. Gravar encaixe salva a combinação corpo + categoria + peça no arquivo calibration.avf. O mesmo encaixe passa a valer para outros personagens com o mesmo biotipo e peça, inclusive os gerados automaticamente, galeria e retratos. Apagar encaixe restaura o padrão. O ajuste é aditivo em posição e multiplicativo em escala, em unidades de referência de 520 pixels, e acompanha o tamanho da renderização. O ajuste corporal também acompanha a altura de renderização. O cache inclui a revisão da calibração.

O arquivo é local ao diretório de dados do LÖVE, não contém código executável e pode ser distribuído junto com o pacote visual. A animação esquelética não utiliza essas calibrações. Não há calibrações artísticas prontas nesta versão: é necessário ajustar e inspecionar as combinações reais. O ZIP externo foi inspecionado (11 folhas RGBA, 2688x1512); o canal alfa apresenta múltiplos componentes em várias folhas, portanto não é seguro separar todas as peças apenas por componentes conexos.

Teste executado localmente com texlua tests/fit_test.lua: isolamento entre biotipos e peças, escala, roundtrip de persistência, rejeição de dados inválidos e restauração. Integração gráfica ainda não executada.
