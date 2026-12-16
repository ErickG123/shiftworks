# Roadmap de migração L01–L20

1. **Gate PoC L02:** manter paridade do motor, fluxo de jogador, exportação Web/Windows e perfil em hardware representativo; executar playtest independente. Não aprovado ainda.
2. **GOD-10 — Importador:** formato versionado para catálogo, regras, objetivo e fixtures de todas as fases; validações contra contratos canônicos.
3. **GOD-11 — Equipamentos:** suportar por prioridade de fase (PROCESSOR, DIVERTER, BUFFER, SENSOR, SPLITTER, MERGER, ASSEMBLER), incluindo inventário, configuração, bloqueios, conservação e comparação de traços.
4. **GOD-12 — L01–L05:** carregar pelo importador, provar fixture tick a tick e fluxo de UI representativo antes de adicionar setores.
5. **GOD-13 — L06–L12; GOD-14 — L13–L20:** seguir só após aprovar o gate anterior, com fixtures e interação real por fase.
6. **GOD-15 — dados e saves:** somente após ADR, política de migração opt-in e backups comprovados; nunca sobrescrever save da V1 no primeiro lançamento.
7. **GOD-16 — decisão de produto:** comparar manutenção e experiência nas mesmas máquinas/browsers e manter a V1 disponível até existir decisão explícita de substituição.

**Não portar fases ou formatar saves automaticamente como consequência desta PoC.**
