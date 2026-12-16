# Matriz de paridade determinística

O arquivo gerado pela V1 contém o snapshot inicial e um snapshot/eventos para cada avanço até o resultado. `tests/run_tests.gd` cria uma sessão nova da V2 com o layout canônico e compara cada tick e lista de eventos, incluindo os dados de itens, slots, máquinas, objetivos, métricas e modo.

| Verificação               | V1                                     | V2                                           | Evidência                                           |
| ------------------------- | -------------------------------------- | -------------------------------------------- | --------------------------------------------------- |
| Estado inicial            | edição, tick 0                         | igual                                        | saída headless                                      |
| Rastro por tick           | 68 transições                          | snapshots e eventos iguais em cada transição | `data/canonical/l02.v1.json` + `tests/run_tests.gd` |
| Vitória                   | RESULT no tick 68                      | tick 68                                      | headless e fluxo Web E2E                            |
| Entregas                  | 3 CUT_PLATE + 3 PRESSED_BLOCK          | iguais                                       | headless e HUD Web                                  |
| Métricas                  | 24 movimentados, 5 shifts, 0 rejeições | iguais                                       | headless                                            |
| Pontuação                 | 3 estrelas                             | 3 estrelas                                   | headless e tela de resultado                        |
| Processor nas colunas 1–4 | variantes aprovadas                    | quatro variantes aprovadas                   | headless                                            |

O E2E comprova a operação de uma solução construída pela interface do jogador. Não chama o motor para forçar estado vencedor. Os comandos de referência usados pelo teste headless não são prova de integração à UI por si só.
