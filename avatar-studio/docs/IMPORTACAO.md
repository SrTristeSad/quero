# Importacao do pacote Gemini

Copie o arquivo original `Downloads.zip` para a pasta `avatar-studio/`, ao lado de `main.lua`. Mantenha os nomes internos originais. Instale LÖVE 11.x e execute `love avatar-studio` a partir da raiz do repositorio (ou arraste a pasta para love.exe no Windows).

A biblioteca monta o ZIP em modo de leitura e recorta as folhas por regioes catalogadas em `src/catalog.lua`. A caixa alfa e reduzida ao conteudo visivel e os recortes sao armazenados em cache. Nao e necessario descompactar o ZIP nem instalar Python.

## Alpha
- 6 corpos adultos, 9 bases de idade, 40 conjuntos de olhos/sobrancelhas, 10 narizes, 20 bocas, 16 cabelos, 8 partes superiores, 6 inferiores, 6 calcados e 24 acessorios cadastrados.
- Roupas e acessorios sao opcionais, pois a arte nao foi desenhada para um unico molde. Ajustes de escala e posicao sao provisórios.
- Os olhos ja incluem sobrancelhas. A linha isolada de sobrancelhas ainda nao esta integrada.
- As folhas de articulacoes e mascaras nao estao integradas; recoloracao atual por multiplicacao RGB, nao por mascara.
- O ZIP original nao foi publicado pelo conector; deve ser copiado manualmente.
- Salvar/carregar e exportar PNG usam o diretorio de dados do LÖVE.
- A alpha ainda precisa de teste visual no LÖVE e verificacao dos recortes individuais, especialmente rostos e acessorios.

Use as setas do teclado ou botoes para posicionar uma peca. Tab alterna a categoria. As roupas sao removidas ao trocar o corpo para evitar incompatibilidades automaticas.
