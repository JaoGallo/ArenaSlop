# Arena Shooter

Projeto FPS em Godot 4.7.2, com renderer Compatibility e exportação para Web.

## Executar

Abra `project.godot` no Godot e rode o projeto com **F5**. O menu permite escolher:

- **Fase 1:** laboratório de movimentação.
- **Fase 2:** mapa quadriculado de parkour.
- **Fase 3:** arena simétrica com pátio aberto, jump pad, corredores laterais elevados e posições de sniper.

Clique uma vez na arena para capturar o mouse. WASD movimenta, Espaço pula, um segundo toque no ar executa double jump e segurar Espaço ativa bunny hopping. Dois toques em WASD executam dodge no chão. Segure `Q` e use `A`/`D` para escolher uma arma; solte `Q` para equipá-la. A roda do mouse ou as teclas `1` a `9` e `0` também selecionam armas. `T` reinicia a posição; `Esc` volta ao menu; `B` alterna os efeitos da câmera.

### Armas

O primeiro clique captura o mouse; depois, o botão esquerdo dispara. O botão direito ativa ADS, `R` recarrega e `F8` abre o editor do viewmodel. Cada arma mantém 30 tiros no pente e 90 de reserva. Até 200 m, o acerto é resolvido instantaneamente; além disso, o projétil avança a 300 m/s até 500 m e deixa um traçante de 1 m em forma de gota, com núcleo branco, emissão amarelada suave e luz pontual fraca, saindo do `MuzzlePoint`. Há impacto temporário e recoil visual. A queda é calibrada para 6 cm aos 200 m, 18 cm aos 300 m e 1,4 m aos 500 m.

O seletor usa esta ordem: `1` M4A1, `2` Barrett M82, `3` HK MP5, `4` SPAS-12, `5` Desert Eagle, `6` Colt Python, `7` Milkor MGL, `8` Mosquefal M968, `9` RPG-7 e `0` baioneta MSBS Grot.

O projeto ainda não tem inimigos ou um sistema de vida. Ao atingir um objeto, o disparo chama `apply_damage(10.0)` ou, como alternativa, `take_damage(10.0)` se o collider oferecer um desses métodos.

## Sistema modular de viewmodel

- `entities/weapons/weapon_viewmodel.gd` sincroniza a câmera exclusiva e aplica poses e movimentos procedurais.
- `entities/weapons/viewmodel_system.tscn` contém o SubViewport transparente, a hierarquia de pivôs, o overlay e o contador de munição.
- `entities/weapons/weapon_viewmodel_data.gd` define `WeaponViewmodelData`; cada recurso em `entities/weapons/data/` configura uma arma.
- `entities/weapons/imported_weapon_adapter.gd` mede os GLBs, normaliza a escala usando comprimentos reais, orienta o cano para `-Z` e cria os marcadores `GripPoint`, `SupportPoint`, `AimPoint` e `MuzzlePoint`.
- `entities/weapons/models/` contém as cenas-wrapper dos dez GLBs de `gun_models/`; os arquivos originais permanecem intactos.
- `entities/weapons/weapon_fire_controller.gd` separa projétil balístico, cadência, munição, recarga, impacto e tracer da representação da arma.
- `entities/weapons/viewmodel_editor.gd` implementa o editor compacto acessível por F8.

Os marcadores usam coordenadas locais normalizadas: `-Z` aponta para a boca do cano, `+Y` é para cima; `GripPoint` fica no punho, `SupportPoint` sob a parte dianteira, `AimPoint` no eixo da mira e `MuzzlePoint` na saída do cano. O seletor mantém o mesmo sistema de pivôs e poses para todos os modelos.

O editor ajusta as poses Idle, Sprint e ADS, FOV, sway, bob e recoil. Ele também mostra os marcadores, desenha uma grade de enquadramento, ativa/desativa os movimentos procedurais, restaura os valores padrão e salva em `user://weapon_viewmodel_<configuration_id>.tres`. **Exportar** salva uma cópia separada e aciona o download no Web.

A câmera do viewmodel usa a camada de renderização 20, FOV vertical independente de 55°, near 0.02 e far 5. O SubViewport usa um `World3D` isolado com fundo transparente, para a geometria da arena não cobrir a arma, e atualiza sua resolução conforme a janela. Uma luz direcional própria ilumina o modelo.

## Organização

- `entities/player/`: controlador, física e efeitos de câmera do jogador.
- `entities/weapons/`: catálogo, adaptadores, configurações, viewmodel, editor e disparo.
- `ui/hud/player_hud.tscn`: HUD compartilhado pelas três fases, instanciado junto ao jogador.
- `maps/arenas/`: laboratório, mapa de parkour e arena simétrica.
- `ui/menus/`: seletor de fases.
- `ui/hud/`: diagnóstico de movimento e crosshair.
- `core/components/jump_pad.*`: jump pad vertical compartilhado.
- `tests/`: testes de movimento e smoke test do viewmodel.

Não há addons externos instalados.

## Web e validação

O preset **Web** exporta para `builds/web/index.html`. Sirva a pasta por HTTP local ou use Run in Browser do Godot; não abra o HTML por `file://`. O SubViewport alfa e os recursos do viewmodel foram mantidos compatíveis com o renderer Compatibility. As builds geradas são ignoradas pelo Git.

Execute os scripts descritos em [tests/README.md](tests/README.md). O smoke test headless confirma a estrutura, marcadores, camadas, projétil, cadência, recarga e recoil; ele não substitui a verificação visual de pointer lock, enquadramento e desempenho no navegador.
