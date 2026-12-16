# Estratégia de teste da PoC

## Headless

`godot --headless --path . --script res://tests/run_tests.gd` valida dados, determinismo tick a tick, eventos, resultado, score, pause/resume/reset, placements inválidos, ocupação, limites, inventário, regras do Processor, rota e variações de layout.

## Integração do jogador

Playwright abre os arquivos da exportação Web, via servidor estático local. A jornada usa o HUD e ponteiro/teclado: troca de idioma, movimentos e rotação da câmera, zoom, rotação do ghost, seleção de ferramentas, quatro construções, configuração do Processor, início, pausa, retomada e conclusão. O status acessível (`role=status`) reporta estados públicos da sessão. Traces, vídeo e screenshot são retidos em falhas; screenshots positivos são salvos em `test-results/`.

## Limites atuais

- Uma única jornada jogável e uma inicialização Chromium, ambas só para L02.
- Browser test usa Chromium com WebGL via SwiftShader nesta máquina; isso não valida GPU/hardware de produção.
- Negativos editoriais são cobertos pelo runner GDScript, sem E2E visual de cada mensagem.
- Não há matriz de resoluções, compatibilidade entre navegadores, teste de save, perfil heap/GPU, nem testes de campanha.
- Sessão humana independente: **NÃO EXECUTADA**.
