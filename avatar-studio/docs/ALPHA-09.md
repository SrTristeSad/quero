# Alpha 0.9 — Galeria de avatares
Abra Galeria de avatares no topo do editor. A galeria gera 48 personagens com idades de 0 a 80, mostra oito por página, oferece filtro pelas cinco fases de vida e abre cada personagem no gerador para edição. Perfis salvos permite navegar pelos arquivos .avp. As miniaturas usam o cache existente; apenas uma miniatura ainda não preparada é solicitada por desenho da tela. Setas navegam, Escape retorna ao editor.

Foram revistas associações de olhos e bocas com a folha facial original. A expressão neutra usa um conjunto menor de variações, e a tristeza não usa necessariamente lágrimas. Ainda não são emoções independentes de cada formato facial: a arte possui olhos e sobrancelhas combinados. Não há novos sprites nem ajuste automático definitivo de vestuário.

Teste puro: texlua tests/gallery_test.lua (ou lua tests/gallery_test.lua). A lógica de paginação e filtros foi executada localmente com texlua, usando a mesma fonte adicionada neste commit. A interface gráfica e a integração completa com o LÖVE não foram executadas; o ambiente não contém LÖVE e não consegue clonar o repositório. O pacote Downloads.zip continua externo.
