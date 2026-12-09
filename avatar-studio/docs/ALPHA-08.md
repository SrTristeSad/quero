# Alpha 0.8 — Perfis e retratos

No Gerador de vida, use Personalizar para escolher cabelo, tintura, roupas e acessórios, e alternar a base gestante quando disponível. As mudanças são adquiridas e não alteram os genes. A seleção de roupas fica guardada por fase da vida. Bebês e crianças ainda dependem da roupa básica incorporada à base.

Salvar perfil cria characters/<seed>.avp no diretório de dados do LÖVE. O mesmo seed atualiza o perfil existente; Carregar próximo percorre os perfis por ID. O formato é texto versionado, validado, sem execução de código. O estado da expressão momentânea, pais de teste e calibrações manuais do editor não fazem parte do perfil. Para jogos, use src.profiles.encode/decode ou Life.snapshot/restore.

Retrato 512x512 transparente usa os pontos anatômicos da cabeça, incluindo as diferentes proporções por idade. A exportação de corpo inteiro permanece disponível. Para integração gráfica, use src.portrait.capture(renderer, 256) depois de aplicar a aparência; a função retorna uma Canvas premultiplicada, ou nil e erro. Para salvar PNG transparente, use src.portrait.export(renderer, "portrait.png", 512). O enquadramento e encaixe ainda exigem inspeção gráfica no LÖVE, especialmente cabelos volumosos.

Teste: lua tests/profiles_test.lua. O ZIP original permanece externo. Animação não foi alterada.
