# Auditoria visual de baseline — Godot V2

Data: 16/12/2026. Baseline do projeto atual antes do redesign VIS-01 a VIS-08. Capturas são da exportação Web compilada executada em Chromium/SwiftShader; não são mockups.

Comando de captura: `npx playwright test --config experiments/shiftworks-godot-v2/playwright.config.ts --grep 'tela Godot atual'`.

| Viewport | Evidência |
| --- | --- |
| 1024×768 | `evidence/baseline-1024x768.png` |
| 1280×720 | `evidence/baseline-1280x720.png` |
| 1600×900 | `evidence/baseline-1600x900.png` |
| 1920×1080 | `evidence/baseline-1920x1080.png` |

## Gaps reproduzíveis

- A cena é um tabuleiro quase plano com fundo uniforme; ambiente sem silhueta fabril.
- Câmera tem tamanho ortográfico fixo: em viewport baixo o piso e HUD se sobrepõem; abertura lateral de painéis não refaz o enquadramento.
- Source é caixa/cilindro simples e Dock uma plataforma colorida; não há feedback do pedido no Dock.
- Conveyor e Processor são legíveis, mas modelos ainda são protótipos procedurais com poucos detalhes.
- Cabeçalho concentra identidade, instrução e estatísticas; texto ocupa altura excessiva e a última linha de métricas encosta/corta na borda.
- Rodapé de 150px usa uma faixa de botões e deixa espaço vertical vazio.
- Ao vencer, o modal tem somente texto central; não há estrelas visuais ou CTAs. O inspetor e a barra continuam visíveis atrás.
- O botão `EN` é, na prática, alvo para alternar de PT-BR para EN, mas não explica o idioma de destino.
- “GODOT EXPERIMENTAL” aparece como branding de jogador.
- Configuração do Processor fica aberta durante resultado e pode receber foco atrás do modal.

## Cena observada

O root `SHIFTWORKS` instancia o tabuleiro e `CameraRig` em `application/main.gd`; o HUD é um CanvasLayer programático em `ui/hud.gd`. `factory_board.gd` cria piso/grid e `MultiMesh`; `component_view.gd` gera geometrias e animações por equipamento. O estado visual do Processor recebe snapshots. Não há WorldEnvironment, Theme compartilhado, menu, catálogo de preview nem serviço de som.
