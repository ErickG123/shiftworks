# Contrato funcional da L02

Dados importados da V1, conferidos no model, fixture e semântica de simulação:

- Grade 8×8. Coordenadas inteiras `(x,y)`; entrada `(0,3)` e dock `(5,3)`, ambas voltadas para Leste.
- Entrada `source-1`: BLUE_BLANK e AMBER_BLANK alternados, um a cada 10 ticks.
- Dock aceita CUT_PLATE e PRESSED_BLOCK.
- Inventário: 10 CONVEYOR, 1 PROCESSOR, 0 DIVERTER.
- Meta: 3 CUT_PLATE e 3 PRESSED_BLOCK entregues; pontuação de referência de 3 estrelas.
- Processor SHIFT pode ocupar uma das células da rota e aplica BLUE→CUT, AMBER→PRESS. Cada modo muda em 2 ticks; cada processamento custa 3 ticks.
- Solução de referência testada: Processor `(2,3)` Leste; conveyors em `(1,3)`, `(3,3)`, `(4,3)` Leste. As quatro posições de Processor entre x=1 e x=4 foram comparadas no teste headless.
- Resultado de referência: tick 68, seis itens emitidos, 24 movimentações, 5 trocas de modo, 0 rejeições e 3 estrelas.

As propriedades não são redefinidas manualmente pelo GDScript: o JSON gerado pela ferramenta de importação é a fonte canônica desta PoC.
