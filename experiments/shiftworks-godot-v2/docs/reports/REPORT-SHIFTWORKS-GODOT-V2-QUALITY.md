# Qualidade técnica e exportação — Godot V2

- Renderer Compatibility em Web/Windows.
- Exportação Web estática inicializa em Chromium; 2 testes E2E do projeto experimental passaram.
- Exportação Windows release produziu um exe de aproximadamente 104 MB e PCK de aproximadamente 0.5 MB; executável iniciou/saiu com sucesso usando `--headless --quit-after 5`. Janela nativa interativa não testada.
- Godot Web: WASM 32,012,415 bytes bruto / 9,644,701 gzip; JS 282,807 / 70,575 gzip; PCK da campanha atual deve ser medido novamente após o bundle final. O conjunto previamente medido de assets (sem campanha completa) era 10,096,501 bytes comprimidos.
- Tabuleiro: o piso passou de 321 nodes de mesh para 4 `MeshInstance3D` com `MultiMesh`. Não houve instrumento de GPU; draw calls, FPS, frame time, VRAM/heap, leaks e hardware real são **NÃO MEDIDOS**.
- V1 gates executados sem modificar o runtime V1: typecheck, Vitest, fixtures e build passaram. Lint/Prettier tiveram um problema de configuração ao incluir artefatos gerados; a configuração passou a ignorar apenas diretórios de build gerados. Resultado final está no relatório consolidado.

Classificação técnica: **ITERATE**. O escopo L02 é demonstrável; a versão não está pronta para substituir V1, publicar como campanha ou recomendar migração.
