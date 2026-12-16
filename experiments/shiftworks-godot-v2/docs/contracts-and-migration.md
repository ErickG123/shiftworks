# Contratos, formato e migração de saves

## Importação da L02

`tools/export_v1_l02.mjs` carrega módulos reais da V1 pelo Vite e exporta nível, catálogo necessário, layout de referência e rastro completo de estado/eventos. O artefato `data/canonical/l02.v1.json` contém `schemaVersion`, `sourceCommit`, fase, layout de referência e traço dourado. Seu commit de origem atual é `3eac5752992d6e1b988b64456e73bfe19eed3be5`.

A V2 valida o número da versão, ID, dimensões, fontes, docas, lista de objetivos e inventário antes de construir estado. Identificadores como `BLUE_BLANK`, `CUT_PLATE`, `PROCESSOR` e `L02` são preservados internamente.

## Saves

A PoC não lê nem escreve saves da V1. Um migrador futuro deverá:

1. Fazer backup imutável do objeto original.
2. Identificar e validar sua versão, decodificando apenas os campos de campanha, estrelas, conquistas e configurações com contrato conhecido.
3. Preservar dados desconhecidos em uma seção de extensão; nunca reinterpretar um blueprint entre versões sem migração explícita.
4. Validar limites e invariantes antes de gravar um novo arquivo temporário, reler e só então substituir atomicamente o destino.
5. Em JSON inválido, oferecer recuperação do backup e registrar erro sem apagar dados.
6. Testar fixtures de cada versão antiga, corrupção truncada e campos desconhecidos antes de qualquer importação opt-in.

A chave de save, schemas e política de sincronização ainda não foram implementados nem aprovados. Não copiar progresso de usuários na PoC.
