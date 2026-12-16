# SHIFTWORKS Godot V2 — prova de conceito isolada

PoC de L02 em Godot 4.8 e GDScript. A V1 permanece como aplicação principal e fonte canônica de domínio; esta pasta não participa do build Vite.

## Executar

Abra esta pasta como projeto no Godot 4.8. A cena inicial oferece a L02 experimental.

```powershell
$godot = 'C:\caminho\para\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --editor --path . --quit
& $godot --headless --path . --script res://tests/run_tests.gd
node tools/export_v1_l02.mjs
& $godot --headless --path . --export-release Web
& $godot --headless --path . --export-release 'Windows Desktop'
```

Do diretório raiz do repositório, os mesmos comandos usam `experiments/shiftworks-godot-v2` como `--path`. Os testes E2E usam a exportação estática, servida localmente:

```powershell
npx playwright test --config experiments/shiftworks-godot-v2/playwright.config.ts
```

O arquivo canônico `data/canonical/l02.v1.json` é gerado do código TypeScript da V1 por `tools/export_v1_l02.mjs`; execute o importador após atualizar contratos da V1.

## Escopo e estado

Há uma cena 3D jogável para L02, editor real, configuração do Processor SHIFT, motor determinístico e comparação de rastro por tick. Ainda não há campanha, persistência de jogo, tutorial completo, importador genérico de níveis nem validação humana. Consulte `docs/final-report.md` antes de interpretar a PoC como candidata a migração.
