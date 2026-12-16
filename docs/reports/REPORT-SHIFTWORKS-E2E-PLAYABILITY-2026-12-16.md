# Relatório de Auditoria, Correções e Jogabilidade E2E — SHIFTWORKS

> Data: 2026-12-16  
> Estado: **PARCIAL** — campanha e equipamentos passaram pela UI; lacunas E2E e validação humana estão listadas ao final.  
> Evidências detalhadas: [`E2E-COVERAGE-MATRIX.md`](../qa/E2E-COVERAGE-MATRIX.md) e artifacts locais em `artifacts/`.

> **Atualização final:** os números e lacunas históricos abaixo foram supersedidos por [`REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md`](REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md): suíte completa 18/18 em Vite dev e 18/18 contra Vite Preview; drag foi implementado; Prettier global passou. Pendências de tutoriais e casos adversariais específicos permanecem.

## Resumo executivo

A suíte foi ampliada de smoke/regressão de fluxo curto para uma jornada real de navegador que desbloqueia e conclui L01–L20. No percurso final, **14/14 testes Playwright passaram em 4,4 minutos**. A jornada usa layouts de referência somente como dados e executa seleção de ferramentas, colocação por mouse no canvas, configuração pelo inspetor, Start, espera pela tela de resultado, avanço normal de nível e reload via DOM/controles visíveis. Não injeta vitórias, estado do motor nem saves.

As 20 fixtures continuam sendo uma verificação independente e todas atingem `RESULT`, 3 estrelas e zero rejeições. Isso complementa, sem substituir, a validação pela interface.

## Problemas encontrados e causa-raiz

| Problema                                                                                                        | Causa-raiz                                                                                   | Correção                                                                                                                                        |
| --------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| Títulos de L04–L20 apareciam como chaves técnicas em resultados.                                                | Chaves de título, lição e tutorial da expansão não existiam em ambos os catálogos de locale. | Adicionadas traduções PT-BR/EN e assertion que rejeita `levels.` na UI.                                                                         |
| Seletor de idioma mostrava `PortuguÃªs (Brasil)`.                                                               | Texto português corrompido foi hardcoded no `NavigationController`.                          | Opção agora usa `i18n` e assertion de texto legível.                                                                                            |
| Diagnósticos eram função de domínio e não apareciam no jogo.                                                    | `detectBottlenecks` e `computeEfficiencySnapshot` não eram ligados ao controlador/HUD.       | Controller calcula uma vez por identidade do snapshot e apresenta diagnósticos no inspetor e em RESULT.                                         |
| Conquistas de setor não tinham evento real verificável no resultado.                                            | Faltava derivar o unlock do estado final de uma conclusão persistida.                        | Cinco conquistas de setor são verificadas somente ao concluir a fase terminal do setor; T00 concede a conquista após a sequência real de ações. |
| Um teste de catálogo esperava cinco ferramentas e contradizia o contrato atual de dez entradas fixas/editáveis. | Assertion unitária estava obsoleta em relação ao catálogo expandido.                         | Expectativa foi atualizada para o conjunto contratual, com checagem de desbloqueio por nível.                                                   |
| Three.js emitia aviso por `PCFSoftShadowMap` removido.                                                          | Constante antiga de shadow map.                                                              | Substituída por `PCFShadowMap`; fluxo Chromium repetido sem falha.                                                                              |
| O caso de campanha tentava clicar no menu sob o modal de resultado.                                             | Seletor de teste apontava para o botão de fundo em vez do CTA do diálogo.                    | Jornada usa `#result-main-menu`; sem alteração da regra de navegação.                                                                           |
| `ItemView` concorria com o scheduler do renderer durante movimentos.                                            | Interpolação criava seu próprio loop RAF em paralelo à cena principal.                       | ItemView agora atualiza no timestamp do loop do `SceneManager`; teste cobre interpolar/pausar/retomar e E2E de campanha passou depois.          |

Falhas antigas de inicialização (`spawn EPERM`) eram bloqueio do ambiente de processo Chromium, não defeitos de interação. Executando no ambiente atual, `responsive-ux`, `expansion-features` e `keyboard-ux` passaram.

## Alterações implementadas

- `e2e/campaign-completion.spec.ts`: jornada real da campanha inteira, inventário, regras, metas, resultados, estrelas, unlocks, conquistas, screenshots e persistência após reload.
- `e2e/equipment-integration.spec.ts`: oito equipamentos, inventário no Sandbox, posicionamento, giro R, seleção, preview Three.js individual e controles de Sensor/Assembler.
- `e2e/adversarial-gameplay.spec.ts`: linha desconectada, diagnóstico, ausência de vitória falsa e retorno de PAUSED a EDITING.
- `e2e/responsive-ux.spec.ts`, `e2e/keyboard-ux.spec.ts`, `e2e/l03-victory.spec.ts`: assertions de localização, foco, fluxo e regressão.
- `src/game/simulation/simulation-controller.ts`, `src/game/editor/editor-controller.ts`, `src/game/domain/achievements.model.ts`, `src/game/domain/expansion-contracts.model.ts`: diagnóstico, anúncio de conquista, eventos reais e cache por snapshot.
- `src/game/rendering/scene-manager.ts`, `src/game/rendering/item-view.ts`, `src/main.ts`: correção Three.js e animação no loop de cena.
- `src/i18n/locales/en.ts`, `src/i18n/locales/pt-BR.ts`, `src/game/ui/navigation-controller.ts`, `index.html`, `src/styles/main.css`: localização, HUD, tela de resultados e saída legível.
- `src/game/domain/expansion-features.test.ts`, novo `src/game/rendering/item-view.test.ts`: contratos e interpolação visual.
- `AGENTS.md`, `.agents/rules/sdd-execution.md`, `.agents/rules/rendering-ux.md` e `docs/architecture/TESTING-STRATEGY.md`: critérios de evidência de jogabilidade e renderização.

## Verificações finais

| Comando                 | Resultado                                                                                                          |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `npm run lint`          | PASS                                                                                                               |
| `npm run typecheck`     | PASS                                                                                                               |
| `npm test`              | PASS — 34 arquivos, 167 testes.                                                                                    |
| `npm run test:fixtures` | PASS — L01–L20, 3 estrelas e zero rejeições.                                                                       |
| `npm run test:e2e`      | PASS — 14/14, Chromium, 4,4 min.                                                                                   |
| `npm run build`         | PASS — chunk JavaScript 777,18 kB bruto / 193,16 kB gzip; permanece aviso de chunk acima de 500 kB.                |
| `npm audit`             | PASS — zero vulnerabilidades depois da correção semver de `cross-spawn`.                                           |
| `npm run format:check`  | FAIL global — mais de 300 arquivos continuam fora de formatação; escopo modificado foi formatado de modo limitado. |

Capturas reais incluem 7 resultados de fases/setores, progresso L01–L20, os oito modelos no tabuleiro e 4 resoluções. Nenhum vídeo ou trace foi gerado porque a rodada terminou verde e a configuração grava trace somente em falha.

## Pendências e prioridade

- **P1:** adicionar jornada E2E de construção por arrasto e casos separados de saída bloqueada, buffer cheio, regras inválidas, conflito de células e conservação de itens.
- **P1:** se tutoriais adicionais estiverem no escopo, criar e executar tutoriais para cada novo equipamento; hoje T00 é o tutorial real coberto.
- **P2:** gravar vídeo/traces também em execução de diagnóstico manual e captar erros de console explicitamente em todos os testes críticos.
- **P2:** executar playtest humano independente para validar entendimento, câmera e legibilidade sem usar soluções de referência.
- **P2:** verificar performance em hardware/browser alvo; screenshot não prova FPS ou uso de GPU.
- **Release:** upload, URL pública, licenças finais e submissão externa permanecem ações não realizadas.

**Classificação:** **PARCIAL**. O jogo demonstrou progressão jogável L01–L20 e todos os oito equipamentos pela interface. As lacunas acima impedem declarar a cobertura de qualidade/release completa.
