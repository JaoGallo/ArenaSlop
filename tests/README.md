# Testes e validação

Execute na raiz do projeto com Godot 4.7.2:

```powershell
$godot = 'C:\path\to\Godot_v4.7.2-stable_win64.exe'
& $godot --headless --path . --script res://tests/movement_smoke.gd
& $godot --headless --path . --script res://tests/movement_regression.gd
& $godot --headless --path . --script res://tests/turn_speed_regression.gd
& $godot --headless --path . --script res://tests/wall_mantle_regression.gd
& $godot --headless --path . --script res://tests/viewmodel_smoke.gd
& $godot --headless --path . --export-release Web
```

Cada script automatizado retorna código 1 quando uma verificação falha. Os testes de movimento cobrem aceleração, binds, jump pads, velocidade, colisões, respawn, câmera em taxas simuladas de 15 a 240 FPS, wall jump e mantle. `viewmodel_smoke.gd` verifica o HUD comum, catálogo de dez armas, normalização de comprimento, direção do cano, SubViewport isolado, camadas, marcadores, projétil, cadência, munição, recarga e recoil.

Headless não captura o mouse nem verifica a apresentação renderizada. Após os testes, confira manualmente no desktop e no navegador: captura do cursor, visual do modelo, tiro/crosshair, ADS, pose de sprint, editor F8, salvamento/exportação e desempenho. Sirva a build Web por HTTP local, não use `file://`.
