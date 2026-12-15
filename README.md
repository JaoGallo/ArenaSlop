# Arena Shooter — Etapa 02.1

Arena shooter FPS 3D em Godot e GDScript, com prioridade para navegadores desktop, renderizador Compatibility e física de 60 Hz. O workspace foi validado com Godot **4.7.2 stable**. A etapa atual é a revisão da movimentação e da câmera; multiplayer e armas ainda não foram iniciados.

## Executar

Abra `project.godot` no Godot:

- **F5:** laboratório de movimentação, `maps/arenas/movement_lab.tscn`.
- **F6 com `main.tscn` aberta:** benchmark original da Etapa 01, com 5 segundos de aquecimento e 10 segundos de medição.

Clique na arena para capturar o cursor. WASD movimenta, Espaço pula, um segundo toque no ar faz double jump e segurar Espaço ativa bunny hopping. Dois toques em WASD executam dodge no chão. R reinicia a posição; ESC libera o cursor; B alterna a câmera entre intensa, reduzida e desativada. Os dois pads lançam verticalmente e permitem escolher a trajetória com WASD no ar.

## Organização e ajustes

- `entities/player/movement_settings.gd`: parâmetros editáveis pelo recurso `movement` do jogador.
- `entities/player/movement_math.gd`: aceleração, atrito e controle aéreo.
- `entities/player/player_controller.gd`: entrada e simulação com `CharacterBody3D`.
- `entities/player/camera_motion.gd`: efeitos visuais, molas e contenção do deslocamento contra geometria. Intensidade e limites são editáveis em `Player/Head/Camera3D`; o FOV base é o `fov` da câmera.
- `core/components/jump_pad.*`: gatilhos de lançamento vertical.
- `ui/hud/`: diagnóstico de movimentação e benchmark.

Não há plugins instalados em `addons/`. As pastas reservadas para etapas futuras são intencionais.

A oscilação de caminhada usa escala 0.75. O FOV fica em 90° no chão, abre suavemente para 94° ao sair do chão em qualquer velocidade e volta ao normal ao aterrissar. `walking_sway_scale` e `air_fov_gain` permitem ajustar esse comportamento no Inspector.

## Web e validação

O preset **Web** exporta para `builds/web/index.html`, com threads e extensões desativadas e canvas adaptável. Os templates devem corresponder à versão do editor. Sirva a saída por HTTP local ou use Run in Browser do Godot; não abra o HTML por `file://`. As builds são geradas localmente e ignoradas pelo Git.

Consulte [tests/README.md](tests/README.md) para os testes automatizados, [tests/MOVEMENT.md](tests/MOVEMENT.md) para aceitação manual e [a auditoria de 14/12/2026](tests/AUDIT_2026-12-14.md) para os resultados e limitações observados. Uma exportação bem-sucedida e smoke tests não substituem testes de jogabilidade e desempenho no navegador.
