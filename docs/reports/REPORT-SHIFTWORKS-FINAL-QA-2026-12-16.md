# Consolidação final de QA e Release Candidate — SHIFTWORKS

**Data:** 2026-12-16  
**Classificação:** **PARCIAL** — candidato local executável e testado no artefato de produção; faltam validação humana, profiling em hardware representativo e cobertura adversarial/tutorial indicada abaixo. Nenhuma publicação externa foi executada.

## Baseline confirmada e delta

Relatórios anteriores descreviam 167 Vitest, 14 Playwright, build JS de 777,18 kB bruto / 193,16 kB gzip e dívida de 317 arquivos Prettier. Após as mudanças atuais, verificações repetidas resultaram em 169 Vitest, 18 Playwright, build JS de 780,76 kB / 194,32 kB gzip e `format:check` sem arquivos pendentes após a rodada dedicada `npm run format`. Aumentaram 3,58 kB bruto e 1,16 kB gzip, incluindo perfil opt-in e favicon. O aviso de chunk bruto acima de 500 kB permanece; não foi mascarado nem dividido sem evidência de benefício.

Ambiente: Windows PowerShell, Node v24.16.0, npm 12.2.3, Chromium headless do Playwright 1.65.1; viewport principal 1280×720, DPR 1. Os quatro viewports responsivos passam separadamente. O profiling reporta ANGLE/Intel Iris Xe via Direct3D11 nesta máquina automatizada.

## Defeitos reproduzidos e correções

| Problema                                                                  | Causa-raiz                                                                     | Correção/evidência                                                                                                                                                                                                                        |
| ------------------------------------------------------------------------- | ------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Arrastar na grade não construía esteiras.                                 | Planejador de caminho existia, mas o canvas não encaminhava o gesto ao editor. | SceneManager captura pointer down/up/cancel, `main.ts` encaminha ao `EditorController.onDrag`, valida e confirma uma operação atômica existente no domínio; mensagens PT-BR/EN. E2E arrasta seis células, confere inventário e Undo/Redo. |
| Falhas de arrasto podiam deixar construção parcial/inventário divergente. | Não existia integração de arrasto com transação do editor.                     | Testes E2E de célula ocupada e orçamento insuficiente verificam que nada foi construído.                                                                                                                                                  |
| `/favicon.ico` produzia erro de rede.                                     | Não havia favicon nem link para ícone.                                         | Criado `public/favicon.svg` vetorial local e declarado no HTML; teste de profiler verifica erros de console/network.                                                                                                                      |
| Mudanças visuais não tinham medição objetiva opt-in.                      | Stats do renderer não incluíam amostras de frame.                              | `?diagnostics=render` mantém janela limitada a 60 amostras; API global é exposta somente nesse modo e removida em pagehide.                                                                                                               |
| Interpolação mantinha RAF transitório separado.                           | ItemView possuía scheduler próprio.                                            | Atualização usa timestamp do SceneManager; Vitest cobre interpolação/pausa/retomada/descarte e a campanha repetiu após a correção.                                                                                                        |

## Gates técnicos medidos

| Comando                                             | Resultado desta consolidação                                                                                                                                                                       |
| --------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `npm ci`                                            | PASS, lockfile instalado, 0 vulnerabilidades reportadas na instalação.                                                                                                                             |
| `npm run lint`                                      | PASS, 9,29 s wall time.                                                                                                                                                                            |
| `npm run typecheck`                                 | PASS, 8,81 s wall time.                                                                                                                                                                            |
| `npm test`                                          | PASS, **169/169** em 34 arquivos; Vitest informa 6,08 s (8,40 s wall time durante gates paralelos). JSDOM avisa que `canvas.getContext()` não está implementado nos testes de preview, sem falhas. |
| `npm run test:fixtures`                             | PASS em 3,78 s; L01–L20 alcançam RESULT, 3 estrelas e 0 rejeições por fixture.                                                                                                                     |
| `npm run format` + `npm run format:check`           | PASS; lote Prettier separado. Verificação global final ~10 s; a primeira verificação após novos relatórios apontou 4 arquivos, formatados e verificados novamente.                                 |
| `npm run build`                                     | PASS, 9,53 s wall time; Vite 8.4.4; 66 módulos; HTML 30,63 kB, CSS 23,77 kB (5,63 gzip), JS 780,76 kB (194,32 gzip). Aviso do chunk permanece.                                                     |
| `npm audit`                                         | PASS em 4,09 s, 0 vulnerabilidades conhecidas. `node scripts/audit-licenses.mjs` em 0,50 s: 228 pacotes, sem metadados ausentes/avisos.                                                            |
| `npm run test:e2e`                                  | PASS, **18/18 em 4,8 min** no servidor Vite de desenvolvimento.                                                                                                                                    |
| `$env:PLAYWRIGHT_SERVE_BUILD='1'; npm run test:e2e` | PASS, **18/18 em 4,8 min** contra Vite Preview servindo `dist/`; sem servidor de desenvolvimento.                                                                                                  |

## Evidência de jogabilidade e limites

- L01–L20 foram abertas via desbloqueio normal, construídas/configuradas por interface, simuladas e concluídas. Teste não escreveu save nem estado interno para forçar desbloqueio/vitória; reload final confirma persistência.
- Os oito equipamentos têm disponibilidade, inventário, colocação, orientação, configuração prevista nos níveis e modelo Three.js; o teste de integração verifica os oito no browser. Isso prova uso de campanha/Sandbox, mas não cobre todas as combinações adversariais.
- Quatro novos cenários adversariais cobrem layout desconectado/sem vitória falsa, drag/Undo/Redo/câmera, ocupação/inventário insuficiente e pause/resume/reset/navegação durante simulação.
- E2E restantes: saída bloqueada, Buffer cheio e FIFO sob pressão, disputa concorrente por transferência, validação negativa individual de regras de Sensor/Processor e entradas incompatíveis de Assembler. Testes de domínio existentes não são tratados como cobertura de UI.
- T00 verifica ações reais. Tutoriais contextuais funcionais para cada um dos oito equipamentos ainda não foram implementados; os cards/catálogo demonstram os modelos, mas não substituem essas lições.

## Perfil Three.js observado

Playwright headless Chromium em Windows, 1280×720, DPR 1, renderer identificado como ANGLE/Intel Iris Xe via Direct3D11. Em uma execução de 60 frames: menu 261 calls / 4.938 triângulos / 208 geometrias / 3 texturas, ~120 fps, ~2,22 ms de trabalho+render; preview 152 calls / 982 triângulos / 141 geometrias / 3 texturas, ~98 fps, ~3,60 ms; após fechar ~120 fps / ~1,50 ms. `performance.memory` forneceu heap Chromium (aprox. 11,7–21,7 MB entre amostras) sem tendência de leak conclusiva. Variação temporal é esperada; é amostra automatizada, não benchmark de hardware real, VRAM ou dispositivo-alvo.

## Humano, publicação e recomendações

Playtest humano independente **NÃO EXECUTADO**. Protocolo e tarefas sem assistência estão em [`REPORT-SHIFTWORKS-PLAYTEST-PROTOCOL-2026-12-16.md`](REPORT-SHIFTWORKS-PLAYTEST-PROTOCOL-2026-12-16.md). Não inferimos entendimento, aprendizagem ou conforto dos testes automatizados.

| Prioridade | Pendência                                                                                                                                                                                              |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| P0         | Nenhum bloqueio crítico encontrado nos gates automatizados executados; manter campanha completa como gate obrigatório após mudança de domínio/editor.                                                  |
| P1         | Implementar tutoriais por equipamento com verificação de ação real; criar E2E para backpressure/FIFO/conflitos e configurações inválidas; realizar playtest independente antes de afirmar compreensão. |
| P1         | Perfilar em dispositivos/browser representativos e avaliar estabilidade/limite gráfico; os números atuais são apenas Chromium automatizado.                                                            |
| P2         | Rever divisão do chunk após medir carregamento inicial em alvo, e decompor controladores extensos incrementalmente com testes de regressão.                                                            |

**Decisão RC local:** os testes técnicos e a suíte do artefato compilado passaram. O candidato local **não está aprovado para publicação** enquanto P1 funcionais/UX e validações humanas/de hardware forem necessários para a alegação pretendida. Upload, tag, itch.io e submissão externa não foram tentados.
