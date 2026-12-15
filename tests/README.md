# Foundation acceptance test

1. Run main.tscn in the editor. Floor, orange cube, light and FPS overlay must appear.
2. Export the Web preset and run it on localhost (HTTP, not file://).
3. Keep the browser tab visible and focused for at least 15 seconds. Record average FPS and browser/GPU/version. Browser refresh rate and VSync can cap FPS; 59.x on a 60 Hz display is not proof of a performance failure.
4. Open browser developer tools (F12), check the Console for errors and reload once.
5. Check `git status` and verify `.godot` and generated builds are ignored.

Target: about 60 FPS or above in the baseline. This does not establish performance of future arenas or multiplayer.

## Automated checks (02.1)

From the project root, using the installed Godot executable:

```powershell
$godot = 'C:\Users\Joao Gallo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
& $godot --headless --path . --script res://tests/movement_smoke.gd
& $godot --headless --path . --script res://tests/movement_regression.gd
& $godot --headless --path . --export-release Web
```

Both suites return exit code 1 on a failed check. The original smoke suite covers movement math, input bindings, scene loading, floor, direct pad launch and respawn. The regression suite exercises actual Area3D pad triggers, vertical launches from rotated pads, duplicate impulses during ascent, air-jump availability, the speed limit, wall collision, falling respawn, camera bounds at simulated 15/30/60/144/240 FPS, intensity cycling and clearance below a low ceiling.

Headless mode cannot acquire a real pointer lock. These tests do not establish hands-on jump/dodge input, perceived camera consistency, comfort or GPU performance. The camera rate checks verify stability and bounds, not identical presentation at every FPS. Test desktop and browser controls using [MOVEMENT.md](MOVEMENT.md).

See [AUDIT_2026-12-14.md](AUDIT_2026-12-14.md) for the executed checks and environment messages.
