# Lua Local AI — Windows

Chat offline em Lua/LÖVE 11.5 e C++/llama.cpp (LuaJIT FFI). Modelo LFM2.5-350M-QAD-Q4_0, cerca de 219 MB. Sem Ollama, Python, servidor HTTP ou API. O aplicativo não adiciona filtros; o modelo mantém seu comportamento de treinamento. Português não é oficialmente suportado pelo modelo.

## Baixar versão portátil

Abra [GitHub Actions](https://github.com/SrTristeSad/quero/actions/workflows/lua-local-ai-windows.yml), selecione uma execução bem-sucedida e baixe o artifact **LuaLocalAI-Windows-x64**. Extraia todo o ZIP e abra LuaLocalAI.exe. Não é necessário instalar CMake ou LÖVE no computador que executa o pacote. Não mova apenas o EXE: mantenha DLLs e models ao lado.

## Compilar localmente

Git, CMake no PATH e Visual Studio 2022 Build Tools com Desktop C++/MSVC v143 e Windows SDK. Execute COMPILAR.bat. O script baixa LÖVE e GGUF, verifica hashes, compila a DLL e executa teste real de inferência antes de empacotar. O motor está fixado em um commit upstream para evitar mudanças silenciosas na API. ABRIR.bat inicia o aplicativo compilado.

## Uso e dados

Enter envia, Shift+Enter insere linha, Ctrl+V cola, Ctrl+L limpa o campo, Esc solicita cancelamento. Ajustes muda personalidade, temperatura e threads. Histórico e configurações em %APPDATA%/LOVE/lua-local-ai-windows. Contexto 2048 tokens; respostas de até 256 tokens; CPU. Geração em thread separada, resposta exibida ao terminar. O teste nativo confirma geração de texto, não qualidade da resposta ou funcionamento visual.

## Licenças

Modelo LFM Open License v1.0; leia os termos incluídos antes de redistribuir. Dependências: https://huggingface.co/LiquidAI/LFM2.5-350M-GGUF — https://github.com/ggml-org/llama.cpp — https://github.com/love2d/love/releases/tag/11.5

## Diagnostico
Execute DIAGNOSTICO.bat na pasta extraida do pacote. Ele testa o executavel empacotado, a thread Lua, a DLL e uma pergunta aritmetica sem abrir janela. A compilacao CI agora exige esse autoteste antes de publicar o ZIP. Isso ainda nao valida a renderizacao da janela em cada PC.
