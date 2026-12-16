# SHIFTWORKS — Inspeção de Qualidade Visual

> Data: 2026-12-16  
> Estado: **PARCIAL** — capturas reais e responsividade aprovadas; sem medição de performance gráfica em hardware de referência.

## Inspeção e evidência

Capturas Chromium/WebGL foram produzidas durante jornadas de UI real:

- Resultados: L01, L04, L05, L09, L13, L17 e L20.
- Seleção de níveis após concluir L01–L20 e reload.
- Tabuleiro com os oito tipos de equipamento.
- Menu e UX em 1024×768, 1280×720, 1600×900 e 1920×1080.
- Tutoriais T00, victory overlay, gameplay L02 e preview 3D.

> Artefatos registrados em `artifacts/`; Playwright valida conteúdo visível, limites principais e seleção de células após pan/rotação/zoom. Screenshots L01/L13 e tabuleiro com oito equipamentos foram inspecionados visualmente nesta execução. Os modelos usam geometria procedural original e não adicionam assets externos.

## Resultado

- Os controles principais e a seleção por raycast permaneceram disponíveis nas quatro resoluções testadas.
- Os oito modelos têm silhuetas distintas e o preview dedicado pode abrir/fechar sem duplicar o canvas principal.
- Nenhuma falha visual bloqueante apareceu nas capturas inspecionadas; o aviso Three.js de `PCFSoftShadowMap` foi removido.
- O painel de resultado mostra metas, estrelas, eficiência, gargalos e conquistas; o HUD diferencia mensagens de diagnóstico do estado de produção.
- O idioma inicial observado é PT-BR; a alternativa EN e a troca durante navegação/partida passaram em E2E.

## Limitações

- A suíte não grava vídeo em sucesso; não há trace de uma execução verde.
- Não foram medidos FPS, tempo de frame, draw calls, heap, VRAM ou consumo de bateria em hardware real.
- A inspeção visual manual é amostral, não uma revisão pixel a pixel das 20 fases nos quatro viewports.
- Resultado **PARCIAL** até playtest independente e profiling em dispositivos representativos.
