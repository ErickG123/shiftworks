# Exportação e comparação inicial

Godot 4.8 stable, renderer Compatibility (`gl_compatibility`), web threads desabilitadas. Pacotes exportados são artefatos locais ignorados pelo Git.

| Artefato                                                                             | Observação deste ambiente                     |
| ------------------------------------------------------------------------------------ | --------------------------------------------- |
| Godot Web WASM                                                                       | 32,012,415 bytes bruto                        |
| Web engine JS                                                                        | 282,807 bytes bruto                           |
| Dados Web PCK                                                                        | 519,120 bytes após otimização de renderização |
| Windows exe                                                                          | 104,403,968 bytes no primeiro release export  |
| Windows PCK                                                                          | 498,864 bytes após otimização de renderização |
| Web transferido com gzip (wasm/js/pck/html e worklets; PNG sem compressão adicional) | 10,096,501 bytes calculados localmente        |
| Heap, FPS e frame time em hardware                                                   | NÃO MEDIDOS                                   |

V1 baseline de produção: chunk principal ~780,760 bytes bruto / ~194,320 bytes gzip. O custo V2 comprimido de todos os assets principais excede 10 MB, cerca de 52× o JS principal gzip da V1, embora inclua engine/renderer e conteúdo; não é comparação de mesmas funções/técnicas de compressão. O pacote Windows é grande. Não há alegação de ganho de desempenho sobre Three.js.

A exportação Web foi servida por HTTP estático local com gzip e carregada em Chromium com WebGL software. O navegador confirmou que o WASM comprimido é menor que seu corpo decodificado, e o E2E passou em construção, configuração, pausa, retomada e vitória. O executável Windows exportado inicializou e saiu com código 0 em modo headless; interface nativa interativa não foi medida. O piso foi reduzido de 321 nodes de mesh para 4 `MeshInstance3D`; não é uma contagem instrumentada de draw calls em GPU. Godot 4.8 recomenda Compatibility para a exportação Web; consultar [renderers Godot 4.8](https://docs.godotengine.org/en/4.8/tutorials/rendering/renderers.html).
