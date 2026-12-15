# 02.4b — Mantle Sway + Lateral Wall Jump
Base: 02.4a (Turn Speed Fix), aplicada após 02.4. Extrair na raiz do projeto.

- Wall jump: apenas A/D + Espaço no ar, junto a uma parede lateral. Normal da parede deve ficar a até aproximadamente 37° de um dos lados do personagem. W/S sozinhos não disparam wall jump; diagonais são aceitas se a parede for lateral. Double jump continua como alternativa e mantle frontal mantém prioridade.
- Mantle: pequeno movimento de ombro, inclinação de pitch e roll durante a travessia. Amplitude configurável por mantle_sway_scale no Camera3D. Mantém os limites de câmera, modos B e as colisões anteriores. Nenhuma alteração nos tempos/alcance do mantle.
- Teste manual: pule junto à parede esquerda e segure A + Espaço; repita à direita com D. Olhe diretamente para uma parede alta e teste W + Espaço no ar: deve executar double jump se disponível, não wall jump. Teste também uma parede atrás. Suba os blocos 0.9m e 1.3m, observe o sway e teste B para desativar. Verifique corrida a 8.5m/s ao girar o mouse.
- Testes de regressão atualizados: `godot --headless --path . --script res://tests/wall_mantle_regression.gd`. Não executados neste ambiente.
