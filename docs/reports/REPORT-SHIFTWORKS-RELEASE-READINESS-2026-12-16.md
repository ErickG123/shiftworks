# SHIFTWORKS — Prontidão para Release

> **Atualização final:** consultar [`REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md`](REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md). A formatação global agora passa e os 18 E2E passam em dev e no artefato Preview. Estado permanece PARCIAL devido a tutoriais por equipamento, casos adversariais de UI, playtest humano e profiling em hardware representativo pendentes.

> Data: 2026-12-16  
> Classificação: **PARCIAL — candidato local validado; release externo não comprovado.**

## Gates locais

| Gate local                     | Evidência                                                                             | Estado                          |
| ------------------------------ | ------------------------------------------------------------------------------------- | ------------------------------- |
| Instalação reproduzível        | `npm ci` com lockfile atualizado.                                                     | PASS                            |
| Lint e tipos                   | `npm run lint`, `npm run typecheck`.                                                  | PASS                            |
| Testes de domínio              | `npm test`: 34 arquivos, 167 testes.                                                  | PASS                            |
| Conteúdo determinístico        | `npm run test:fixtures`: L01–L20 concluídas, 3 estrelas, zero rejeições.              | PASS                            |
| Jogabilidade de browser        | `npm run test:e2e`: 14/14, campanha sequencial real e validações adicionais.          | PASS                            |
| Build estático                 | `npm run build`: PASS, 65 módulos, JS 777,18 kB bruto / 193,16 kB gzip.               | PASS com aviso de chunk >500 kB |
| Auditoria de dependências      | `npm audit`: zero vulnerabilidades; `cross-spawn` corrigido sem force.                | PASS                            |
| Formatação                     | `npm run format:check`: falha global; 317 arquivos ainda não aderem ao Prettier.      | PARTIAL                         |
| Playtest humano                | Sem sessões independentes registradas.                                                | NOT RUN                         |
| Deploy/itch.io/URL pública/tag | Nenhum upload, submissão, remote público ou tag de release foi criado nesta execução. | NOT RUN                         |

## Bloqueios antes de declarar release

1. Resolver a falha global de Prettier em lote controlado e repetir `format:check`.
2. Completar os E2E adversariais pendentes (arrasto, bloqueios, inventário e disputas), executar playtest humano e registrar resultados.
3. Captar métricas gráficas no hardware/browser alvo e decidir sobre divisão do chunk com dados comparáveis.
4. Rever licença/README/build de publicação, testar o artefato hospedado e validar saves reais antigos.
5. Só então aprovar upload e release; gates G15/G16 e a confirmação externa permanecem bloqueados.

## Decisão

O build local e a campanha inteira passaram por navegador, sem vulnerabilidades conhecidas na árvore atual. A prontidão de **release público** é **PARCIAL**, pois a auditoria de formatação falha e não houve playtest independente, validação do pacote hospedado, upload ou submissão externa. Não marcar CONCLUÍDO nem criar uma tag de versão com base apenas nestes testes.
