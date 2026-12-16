# Regra — execução sequencial de prompts

1. Validar fase atual, dependências e último relatório: status `PASS`, `PARTIAL` ou `BLOCKED`.
2. Se último relatório for `PARTIAL/BLOCKED`, priorizar resolver bloqueios antes de avançar; documentar se replanejar.
3. Associar código a IDs RF/RNF/SPEC e testes; manter rastreabilidade.
4. Ao concluir, gerar relatório usando template e listar comandos de verificação executados, evidências e links locais de arquivos.
5. Nunca marcar `PASS` por inferência ou por existir código sem teste; distinguir resultado de teste, review de código e inspeção visual.
6. Na existência de mudança incompatível de contrato, criar ADR e registrar migração; não alterar GDD original silenciosamente.
7. Implementar o menor escopo capaz de passar o gate; acompanhar risco de entrega do evento.
8. Em auditorias de jogabilidade, separar evidência de fixture, teste DOM e interação real no navegador. Não declarar fase/equipamento jogável sem E2E dirigido por ações do jogador e progressão normal; não injetar estado/saves para abrir conteúdo.
9. Ao executar uma campanha longa, navegar pelos CTAs de vitória e validar meta, inventário, estrelas, desbloqueio e persistência; capturar screenshots e reter trace em falha.
10. Antes de recomendar release candidate, executar Playwright também contra o build de produção usando `PLAYWRIGHT_SERVE_BUILD=1`; distinguir essa evidência da execução no servidor dev.
11. Se a correção de formatação envolver muitos arquivos, fazer isso em etapa própria e executar todos os gates após concluir; não misturar o diff de estilo com a explicação funcional.
