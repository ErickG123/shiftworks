# Relatórios de execução

Relatórios registram evidências de implementação e gates executados. Um estado PASS vale apenas para os testes nomeados no documento; release externo exige evidência de publicação.

Padrão das fases: `REPORT-PHASE-XX-<slug>.md`, seguindo `docs/templates/PHASE-REPORT-TEMPLATE.md`.

Relatórios recentes:

- `REPORT-SHIFTWORKS-E2E-PLAYABILITY-2026-12-16.md` — auditoria, correções e jornada real L01–L20.
- `REPORT-SHIFTWORKS-STACK-AUDIT-2026-12-16.md` — dependências, arquitetura, renderização, bundle e gates locais.
- `REPORT-SHIFTWORKS-VISUAL-QUALITY-2026-12-16.md` — capturas e responsividade com limitações de profiling.
- `REPORT-SHIFTWORKS-RELEASE-READINESS-2026-12-16.md` — estado parcial dos gates de release.
- `REPORT-SHIFTWORKS-FINAL-QA-2026-12-16.md` — consolidação dos gates e Playwright em dev e artefato de produção.
- `REPORT-SHIFTWORKS-PLAYTEST-PROTOCOL-2026-12-16.md` — protocolo independente para sessões humanas; não executado.

O relatório de cada etapa é leitura obrigatória pela próxima. Desvios de requisitos/contratos exigem ADR ou decisão explícita e atualização da rastreabilidade. Nunca copiar logs inventados.
