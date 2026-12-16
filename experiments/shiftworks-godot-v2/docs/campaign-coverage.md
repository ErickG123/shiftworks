# Cobertura da campanha importada

O exportador canônico contém definições e solução/traço de referência V1 para as 20 fases. Esta matriz separa conteúdo importado de paridade do motor e jogabilidade pela UI.

| Fase | Conteúdo V1 importado | Paridade V2 por tick/evento | Jogável pela UI Godot            |
| ---- | --------------------- | --------------------------- | -------------------------------- |
| L01  | Sim                   | Sim                         | Não; fluxo UI ainda inicia L02   |
| L02  | Sim                   | Sim                         | Sim; Chromium E2E conclui a fase |
| L03  | Sim                   | Não executada na V2         | Não                              |
| L04  | Sim                   | Não executada na V2         | Não                              |
| L05  | Sim                   | Não executada na V2         | Não                              |
| L06  | Sim                   | Não executada na V2         | Não                              |
| L07  | Sim                   | Não executada na V2         | Não                              |
| L08  | Sim                   | Não executada na V2         | Não                              |
| L09  | Sim                   | Não executada na V2         | Não                              |
| L10  | Sim                   | Não executada na V2         | Não                              |
| L11  | Sim                   | Não executada na V2         | Não                              |
| L12  | Sim                   | Não executada na V2         | Não                              |
| L13  | Sim                   | Não executada na V2         | Não                              |
| L14  | Sim                   | Não executada na V2         | Não                              |
| L15  | Sim                   | Não executada na V2         | Não                              |
| L16  | Sim                   | Não executada na V2         | Não                              |
| L17  | Sim                   | Não executada na V2         | Não                              |
| L18  | Sim                   | Não executada na V2         | Não                              |
| L19  | Sim                   | Não executada na V2         | Não                              |
| L20  | Sim                   | Não executada na V2         | Não                              |

O runner GDScript valida que há 20 IDs únicos, cinco setores, contratos completos, solução de referência com resultado e tick terminal consistente. Isso não executa o motor V2 para L03–L20. Equipamentos dos layouts importados: CONVEYOR em todas; PROCESSOR em L02–L09/L12–L13/L17–L18/L20; DIVERTER em L03/L04/L08/L12/L17/L18/L20; BUFFER em L05–L08/L17/L20; SENSOR em L09/L12/L18/L20; SPLITTER L10; MERGER L11; ASSEMBLER L14–L16/L19.
