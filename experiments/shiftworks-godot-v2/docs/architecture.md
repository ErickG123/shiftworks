# Arquitetura experimental

O executável principal da V1 não depende deste projeto. Godot é usado somente sob `experiments/shiftworks-godot-v2/`.

| Responsabilidade                | Implementação                                    |
| ------------------------------- | ------------------------------------------------ |
| Inicialização e fluxo de sessão | `application/main.gd`                            |
| Contrato de nível e catálogo    | `domain/level_data.gd`, `domain/item_catalog.gd` |
| Pontuação                       | `domain/scoring.gd`                              |
| Simulação lógica                | `simulation/simulation_engine.gd`                |
| Construção e configuração       | `editor/factory_editor.gd`                       |
| Representação de equipamento    | `equipment/component_view.gd`                    |
| Tabuleiro e itens 3D            | `rendering/factory_board.gd`                     |
| Câmera                          | `rendering/camera_controller.gd`                 |
| HUD e apresentação              | `ui/hud.gd`                                      |

O motor recebe dados simples e devolve estado/efeitos. A cena e HUD consomem snapshots; animação, FPS, câmera e WebGL não avançam ticks. O ritmo real da partida é um acumulador no adaptador da aplicação. O tabuleiro agrupa as 64 células em dois `MultiMesh` de tiles e um `MultiMesh` de linhas, em vez de emitir um draw call por tile/aresta.

O renderer de compatibilidade é configurado para desktop e Web. Modelos da PoC são geometrias procedurais próprias; não há assets de terceiros.
