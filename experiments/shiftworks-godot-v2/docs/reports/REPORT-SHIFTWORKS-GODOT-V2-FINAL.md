# Relatório final — SHIFTWORKS Godot V2

## Resultado

**ITERATE — PoC L02 implementada e jogável; V2 integral L01–L20 não concluída e não aprovada para publicação ou migração.** A V1 TypeScript/Vite/Three.js permanece a aplicação de referência e não foi substituída. Campanha completa, todos os equipamentos e saves ainda não foram portados.

## Implementação comprovada

- Projeto Godot 4.8/GDScript isolado, renderer Compatibility e exports Web e Windows.
- Exportador que deriva definições, catálogo, cinco setores, soluções de referência e 1,001 snapshots/eventos por tick das 20 fases diretamente dos módulos da V1. O JSON é versionado e validado.
- Engine V2 e UI 3D jogável de L02 com Source, Dock, Conveyor e SHIFT Processor, regras BLUE/CUT e AMBER/PRESS, construção, seleção, feedback, câmera, controles, pause/resume/reset e tela de vitória.
- Comparação estrita por estado e eventos em todos os ticks da solução referência de L01 e L02. L02 também passa pela UI exportada.
- Piso consolidado em `MultiMesh`; modelos próprios de geometria procedural, sem assets externos.
- Nenhuma dependência npm foi adicionada; saves V1 não são acessados ou sobrescritos.

## Causas-raiz corrigidas durante validação

1. Câmera sem referência ao nó `Camera3D`: cenário 3D fora de vista. Câmera agora resolve o nó filho no `_ready()`.
2. Hook de status Web gerava JavaScript inválido por usar interpolador GDScript `%s`; substituído por concatenação de JSON seguro. Isso criou status público para verificações E2E sem inspecionar motor interno.
3. Construção de referência falhou após exercício da tecla R porque ghost mantinha orientação Sul. O teste agora executa quatro rotações reais para retornar a Leste antes da solução e valida o comportamento de rotação.
4. Cabeçalho expansível obstruía parte do cenário e glifos de seta não tinham cobertura adequada na fonte. Painel foi fixado e os textos usam separadores compatíveis.
5. Renderizador do piso tinha 321 meshes individuais; tiles/linhas foram consolidados em quatro `MeshInstance3D`.
6. ESLint/Prettier percorriam WASM/JS/HTML gerados. Diretórios de exportação/cache/resultado são agora ignorados; código autoral continua verificado. Scripts Node usam imports explícitos para globals necessários.

## Cobertura e gaps

- Campanha importada: L01–L20 e cinco setores, com contratos e referência V1. Paridade V2: L01 e L02 somente. Jogabilidade UI: L02 somente.
- Editor Godot: CONVEYOR e PROCESSOR. DIVERTER, BUFFER, SENSOR, SPLITTER, MERGER e ASSEMBLER constam na campanha importada, mas não são construíveis na UI V2.
- Não implementados: campanha/seleção e progressão, menu inicial, modelos/animações das máquinas avançadas, tutoriais, catálogo, conquistas, persistência própria, migração de save em dry-run e blueprints.
- Playtest independente, WebGPU/GPU real, perfil e comparação de memória/FPS contra Three.js: **NÃO EXECUTADOS**.
- Windows export iniciou em headless; playthrough nativo interativo não foi executado.

## Arquivos e evidência

Implementação e instruções estão nesta pasta. Artefato canônico inicial da L02 permanece rastreável ao commit V1 informado no JSON; `campaign.v1.json` inclui referências para as 20 fases. Evidência visual positiva em `docs/evidence/`. O relatório de cobertura `docs/campaign-coverage.md` separa disponibilidade de dados, paridade e jogabilidade.

## Decisão

Continue a V2 como experimento isolado. Não promova a V2 a release principal até existir motor e fluxo UI comparados fase a fase, equipamentos utilizáveis nos setores apropriados, progressão/saves testados, e validação humana/perfil em hardware representativo. Nenhum pacote foi publicado e nenhum save real foi migrado.
