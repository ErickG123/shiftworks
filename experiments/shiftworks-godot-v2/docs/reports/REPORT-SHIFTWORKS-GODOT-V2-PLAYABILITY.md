# Jogabilidade e cobertura — Godot V2

## Evidência reproduzível

Comando: `npx playwright test --config experiments/shiftworks-godot-v2/playwright.config.ts` contra `exports/web`, servido localmente por HTTP estático com gzip.

Dois cenários passam em Chromium headless/WebGL software:

1. Inicialização do HTML compilado, estado público acessível e comparação de tamanhos WASM compactado/decodificado.
2. L02: idioma PT-BR↔EN na interface, WASD e Q/E, scroll, rotação do ghost por quatro ângulos, ESC, placement por clicks reais, seleção do Processor, salvar regras BLUE→CUT/AMBER→PRESS, Start, Pause, Resume, RESULT com seis entregas. Resultado observado: tick 68, 3 estrelas, 0 rejeições.

Screenshots aprovados: `../evidence/l02-empty-board.png` e `../evidence/l02-results.png`. A automação conserva vídeo e trace em falha (`test-results`, ignorado pelo Git).

## Lacunas

O fluxo UI ainda abre diretamente L02. Não há menu de campanha, desbloqueios, tutoriais acionados por ação, catálogo interativo, conquistas, preferências persistentes, blueprints ou migração de save. Ferramentas UI implementadas: CONVEYOR e PROCESSOR. L01 é comparado por tick no runner headless, mas ainda não pode ser selecionado na UI. Ver `../campaign-coverage.md`.
