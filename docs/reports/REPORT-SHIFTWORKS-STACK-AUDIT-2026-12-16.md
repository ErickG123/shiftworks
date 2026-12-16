# Auditoria Técnica e Modernização da Stack — SHIFTWORKS

> **Atualização final:** a execução consolidada posterior está registrada em [`REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md`](REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md). Métricas finais: 169 Vitest, 18 E2E em dev e Preview, Prettier global aprovado, build JS 780,76 kB bruto / 194,32 kB gzip. Este relatório mantém o diagnóstico de baseline e as medições históricas.

> Data: 2026-12-16 (America/Sao_Paulo)  
> Status: **PARCIAL** — gates locais verdes; divisão de módulos e perfil gráfico completo permanecem como pendências.  
> Escopo: stack, dependências, fronteiras arquiteturais, ciclo de renderização, bundle, testes e persistência.  
> Requisitos relacionados: RNF-001..RNF-014; SPEC-000, SPEC-002, SPEC-005, SPEC-006 e SPEC-007; ADR-0001, ADR-0009, ADR-0010 e ADR-0011.

## 1. Baseline e ambiente

- Node `v24.16.0`, npm `12.2.3`; o requisito de engines (`Node >=22.12`, `npm >=10`) é atendido.
- Stack confirmada: Vite, TypeScript estrito, Three.js, Vitest, Playwright, ESLint e CSS modular. Nenhuma dependência de framework ou engine alternativa foi introduzida.
- `npm run lint`, `npm run typecheck`, `npm test`, `npm run test:fixtures` e `npm run build` passaram na baseline anterior à atualização de dependências. O estado final e comandos repetidos estão registrados abaixo.
- `npm run format:check` falha por dívida de formatação preexistente. A formatação foi corrigida apenas nos arquivos de configuração, código/testes novos e relatórios desta execução; não houve reformat global.

## 2. Dependências e correções

| Pacote                   |            Antes | Lockfile atualizado | Decisão                                          |
| ------------------------ | ---------------: | ------------------: | ------------------------------------------------ |
| Vite                     |            8.3.8 |               8.4.4 | Atualização semver; build repetido.              |
| Vitest                   |            5.1.1 |               5.1.2 | Atualização semver; 167 testes repetidos.        |
| typescript-eslint        |           8.73.0 |              8.76.0 | Atualização semver; lint repetido.               |
| Prettier                 |           3.10.1 |              3.10.3 | Atualização semver; verificação global repetida. |
| eslint-config-prettier   |           10.1.8 |              10.2.0 | Atualização semver; lint repetido.               |
| cross-spawn (transitiva) | 7.0.x vulnerável |               7.1.2 | Corrigido por `npm audit fix`, sem `--force`.    |

`npm audit` inicialmente encontrou uma vulnerabilidade **critical** transitiva em `cross-spawn`, que afeta criação de processos no Windows. A correção semver disponível foi aplicada; a auditoria final reportou **0 vulnerabilidades** (prod e dev). `npm audit --omit=dev` também reportou 0. O script de licença encontrou 228 pacotes, metadados de licença para todos e nenhum arquivo obrigatório ausente.

Atualizações major (ESLint 10, TypeScript 7, jsdom 31 e `@types/jsdom` 30) e a atualização do Playwright pinado foram adiadas: não são necessárias para corrigir defeito observado e exigiriam uma migração isolada. Three.js e `@types/three` permanecem alinhados em `0.187.0`.

## 3. Arquitetura observada

| Área                       | Implementação observada                                                          | Observação                                                                                                      |
| -------------------------- | -------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| Composição e ciclo de vida | `src/main.ts`                                                                    | Conecta cena, editor, simulação, navegação e descarte em `pagehide`.                                            |
| Domínio e contratos        | `src/game/domain/*.model.ts`                                                     | Tipos e regras de campanha, grid, equipamentos, receitas e persistência.                                        |
| Simulação                  | `src/game/simulation/simulation-engine.ts`, `transfer-resolver.ts`               | Funções de tick e arbitragem separadas de Three.js; os testes determinísticos continuam verdes.                 |
| Editor                     | `src/game/editor/editor-controller.ts` e `editor-reducer.ts`                     | Reducer e validação são separados; o controlador concentra UI, eventos, inventário, tutorial e histórico.       |
| Renderização               | `src/game/rendering/scene-manager.ts`, `component-view.ts`, `item-view.ts`       | A cena principal tem um renderer e um scheduler; a geometria acompanha snapshots/eventos do jogo.               |
| Interface e progressão     | `src/game/ui/navigation-controller.ts`, `src/game/domain/level-catalog.model.ts` | Navegação e catálogo são data-driven, com persistência isolada pelo adapter.                                    |
| Persistência               | `src/game/persistence/storage-adapter.ts`                                        | JSON é validado por versão, IDs conhecidos e campos opcionais; falhas de storage preservam operação em memória. |

Os módulos de maior porte são `editor-controller.ts` (**1.311 linhas**), `simulation-controller.ts` (**1.025**), `campaign-levels.model.ts` (**676**), `scene-manager.ts` (**482**) e `equipment-preview-card.ts` (**460**). A separação do reducer/domínio reduz acoplamento, mas os dois controladores ainda acumulam responsabilidades. Não foi feita divisão especulativa nesta execução; o próximo passo arquitetural deve extrair limites observáveis e manter os eventos/ticks atuais.

## 4. Renderização e ciclo de vida

- `SceneManager` mantém o renderer principal e atualiza câmera, cena e callback em um único loop.
- O catálogo usa um renderer/canvas isolado, aberto sob demanda e descartado ao fechar, como previsto pela ADR-0009.
- **Defeito corrigido:** `ItemView` mantinha um segundo `requestAnimationFrame` transitório durante a interpolação de itens. A animação agora recebe o timestamp do callback de `SceneManager`; pause, resume e o progresso visual continuam usando o mesmo relógio de apresentação. O motor determinístico não foi alterado.
- Um teste Vitest novo cobre posição interpolada, congelamento em pausa, retomada e descarte do mesh. Playwright foi repetido após a mudança para cobrir o percurso da campanha.
- Não há instrumentação nesta auditoria para draw calls por frame, VRAM, FPS em hardware real ou contagem de geometria/material em runtime. Capturas Chromium provam renderização visual, não medem esses valores.

## 5. Bundle e carregamento

| Build               | JavaScript bruto | JavaScript gzip | CSS bruto / gzip | Resultado                            |
| ------------------- | ---------------: | --------------: | ---------------: | ------------------------------------ |
| Vite 8.3.8 baseline |        778,24 kB |       193,54 kB |  23,77 / 5,63 kB | aviso de chunk bruto acima de 500 kB |
| Vite 8.4.4 final    |        777,18 kB |       193,16 kB |  23,77 / 5,63 kB | build verde; mesmo aviso             |

A troca de Vite mudou o artefato em menos de 1 kB; portanto não foi usada como justificativa para divisão dinâmica. Three.js é necessário na tela central do jogo e a transferência comprimida medida ficou em 193,16 kB. O chunk único merece uma rodada de profiling em dispositivo-alvo antes de separar módulos; não se elevou o limite para ocultar o aviso.

## 6. Testes, evidência e estado

| Comando / observação                                                   | Resultado                                                                                                                                                              |
| ---------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `npm run lint`                                                         | PASS                                                                                                                                                                   |
| `npm run typecheck`                                                    | PASS                                                                                                                                                                   |
| `npm test`                                                             | PASS — **34 arquivos, 167 testes**, incluindo o teste de interpolação novo. Duração final após `npm ci`: **3,27 s**.                                                   |
| `npm test -- --isolate=false --sequence.shuffle --sequence.seed=73192` | PASS — **166/166** antes do novo teste, ordem embaralhada.                                                                                                             |
| Vitest sem isolamento por arquivo                                      | **2,86–4,59 s** nos ensaios medidos; baseline com isolamento: **41,78 s**. Mantido `isolate: false` após ordem normal e embaralhada passarem.                          |
| `npm run test:fixtures`                                                | PASS — **L01–L20**, resultado `RESULT`, 3 estrelas, zero rejeições por fixture.                                                                                        |
| `npm run test:e2e`                                                     | PASS — **14/14 em 4,4 min** após atualização da stack e centralização do loop; inclui campanha L01–L20, oito equipamentos, teclado, quatro viewports, sandbox e áudio. |
| `npm run build`                                                        | PASS — 65 módulos transformados.                                                                                                                                       |
| `npm audit`                                                            | PASS — 0 vulnerabilidades após correção de `cross-spawn`.                                                                                                              |
| `npm run format:check`                                                 | FAIL global — 317 arquivos continuam fora da formatação; apenas arquivos do escopo foram formatados.                                                                   |

As capturas Chromium preservadas em `artifacts/` incluem resultados L01, L04, L05, L09, L13, L17 e L20, conclusão da seleção de fases, catálogo de oito equipamentos e resoluções 1024×768, 1280×720, 1600×900 e 1920×1080. O fluxo atual não grava vídeo em sucesso; traces ficam retidos somente em falha, conforme `playwright.config.ts`.

## 7. Pendências e prioridades

- **P0 — resolvido:** dependência transitiva `cross-spawn` crítica atualizada de forma semver; `npm audit` final em zero.
- **P1 — resolvido:** loop de interpolação paralelo removido; movimento sincronizado com o renderer principal e pausa preservada por teste.
- **P1 — pendente:** particionar incrementalmente os controladores de 1.311 e 1.025 linhas. Exigir cobertura de integração a cada extração; preservar saves, estados e ticks.
- **P2 — pendente:** medir draw calls, taxa de frames, heap, recursos GPU e tempo de carregamento em perfis de dispositivo; avaliar divisão sob demanda com baseline comparável.
- **P2 — pendente:** atualizar major versions adiadas em tarefa própria, com revisão de compatibilidade Node/CI.
- **P2 — pendente:** dívida global de Prettier (317 arquivos no resultado final; 323 na primeira baseline); corrigir em lote isolado e revisar diffs antes de misturar com mudanças funcionais.
- **P2 — pendente:** validar migração de saves de forma explícita para fixtures antigas reais; o adapter atual valida e tolera dados inválidos, mas esta execução não incluiu uma rodada de migrações de produção.

**Decisão:** arquitetura base e gates técnicos locais estão saudáveis após a atualização e correção do loop. Classificação **PARCIAL** porque a refatoração dos controladores e o perfil gráfico com métricas objetivas não foram concluídos. Não há mudança de engine ou framework proposta.
