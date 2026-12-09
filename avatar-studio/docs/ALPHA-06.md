# Alpha 0.6 — Gerador para simuladores de vida

O nucleo `src/life.lua` nao depende do LOVE. Use o mesmo seed e as mesmas opcoes para gerar a mesma identidade. Os jogos devem salvar o snapshot inteiro, nao apenas o seed, pois idade, vestuario e estilo podem mudar.

```lua
local Life = require("src.life")
local mae = Life.new(123, {model="female", age=29})
local pai = Life.new(456, {model="male", age=31})
local filho = Life.child(mae, pai, 789)
Life.setAge(filho, 7)
local dados = Life.snapshot(filho) -- tabela serializavel pelo jogo
local restaurado = assert(Life.restore(dados))
local look = Life.appearance(restaurado)
-- No LOVE, apos montar o ZIP original no renderer:
-- renderer:applyAppearance(look)
-- renderer:draw(x, chao, altura)
```

O modulo usa cinco fases (0–2, 3–12, 13–17, 18–64, 65+), quinze bases corporais ja cadastradas, seis tracos hereditarios discretos e um modelo visual masculino/feminino. Penteado, tintura, peso, gestacao e roupa ficam separados dos genes. Heranca visual simplificada, nao simulacao biologica. Nascimento usa base de bebe e o envelhecimento preserva genes. Olhos usam formas do atlas, nao recoloracao de iris. O corte de cabelo e adquirido, a cor natural e herdavel. Idosos sem tintura recebem cinza. Mudanca de peso troca biotipo adulto discreto, nao deforma o corpo.

No editor, clique Gerador de vida para testar personagens, progenitores, nascimento e envelhecimento. O painel e uma demonstracao; a persistencia de dados de vida e via snapshot/restore no jogo. O salvamento antigo do editor guarda somente a composicao visual. Para editar pecas manualmente, volte ao painel de pecas. Ajustes de encaixe manuais nao sao preservados ao regenerar a aparencia.

O pacote atual nao contem roupas infantis separadas e ajustadas; bebes e criancas usam a roupa basica ja desenhada na base. Adultos, adolescentes e idosos recebem uma combinacao inicial de roupas, ainda sujeita ao encaixe experimental. O motor animado permanece opcional e nao foi modificado. ZIP original externo. Teste: lua tests/life_test.lua na pasta avatar-studio.
