# Alpha 0.7 — Expressões, população e cache

As expressões foram mapeadas na folha facial original, separadas dos genes. Use `Life.appearance(person, "happy")` ou neutral, angry, sad, surprised, tired, closed. A forma facial ainda depende de sprites completos; não é possível manter todos os detalhes idênticos entre emoções. Olhos e boca neutros usam quatro variantes por grupo, em vez de sortear choro/raiva como identidade permanente.

`Life.population(123, 100)` gera uma população reproduzível. Roupas iniciais ganham cores por seed. As 85 caixas de corpo, cabelo, vestuário, acessórios e nariz foram medidas a partir dos componentes alfa principais das folhas originais (margem de 1 px); detalhes muito tênues ou separados podem precisar de revisão. Olhos e bocas mantêm as regiões anteriores.

## Integração gráfica
```lua
local Avatar = require("src.avatar")
local Cache = require("src.avatar_cache")
local Life = require("src.life")
local renderer = Avatar.new()
assert(renderer:mount("Downloads.zip"))
local cache = Cache.new(renderer, 64)
local people = Life.population(123, 100)
-- dentro de love.draw:
cache:draw(people[1], "neutral", 20, 20, 1)
```
Cache de 256x384 RGBA8, limitado por LRU; 64 texturas correspondem a cerca de 24 MiB de pixels, além das folhas originais e overhead. A chave inclui componentes e cores; mudanças de aparência geram uma nova entrada. Não guarda ajuste manual, pois usa Life.appearance. Não usar para animação quadro a quadro. Requer uma instância de renderer com o ZIP montado. A GPU e o encaixe não foram testados nesta etapa.

Teste puro: lua tests/population_test.lua. O ZIP original permanece externo.
