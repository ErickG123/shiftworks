# Baseline — Godot V2

Data: 16/12/2026. Projeto/artefatos locais, sem alterações ao runtime da V1.

## Ambiente

- Repositório iniciado em `3eac5752992d6e1b988b64456e73bfe19eed3be5` (`main`, limpo antes da PoC).
- Node v24.16.0, Vite 8.4.4, Vitest 5.1.2, Playwright 1.65.1.
- Godot 4.8.stable.official.6b1d9928d; binário Windows e templates Web/Windows verificados contra SHA256 da distribuição oficial.
- Playwright: Chrome/Chromium headless com SwiftShader/WebGL de software, viewport 1440×900.

## V1 antes da implementação experimental

| Gate | Resultado observado |
| --- | --- |
| `npm run lint` | PASS na baseline; a reexecução final deste trabalho está no relatório de prontidão |
| `npm run typecheck` | PASS |
| `npm test` | 169/169 em 34 arquivos |
| `npm run test:fixtures` | L01–L20 RESULT, 3 estrelas, 0 rejeições |
| `npm run build` | PASS; JS principal 780.76 kB bruto / 194.32 kB gzip; warning do chunk >500 kB |
| `npm run format:check` | PASS na baseline |
| `npm run test:e2e` | 18/18 Playwright na V1 |

Baseline existente de campanha é evidência da V1, não da implementação Godot. A V2 inicialmente não tinha projeto, templates nem editor instalado; engine/template foram obtidos da distribuição oficial, sem dependência npm nova.
