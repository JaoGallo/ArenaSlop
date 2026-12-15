# 02.3 — Stance, Wall Dodge and Momentum (prototype)
Apply only to the 02.2 snapshot supplied in ArenaShooter.rar. Back up the changed files first.
- C: toggle crouch on ground. Space requests standing; no special crouch jump.
- CapsLock: toggle run lock (starts ON); Shift temporarily inverts walk/run. Crouch overrides both.
- Jump near a wall, double tap the direction away from it (250 ms). One wall dodge per airtime; double jump remains independent.
- Directional landing adds local horizontal momentum to existing vertical spring. No fall damage or active ground slam.
- Preserve jump pads and current air steering. Existing mouse input uses screen_relative.

## Manual checks (not executed in this environment)
1. F5: no parse errors, movement lab opens. C toggles stance and smoothly lowers and raises eye. Enter a low opening while crouched, attempt standing: capsule must not expand through ceiling. Exit and stand. R restores full height. Test multiple simultaneous player instances for independent shapes.
2. CapsLock and Shift in both modes: run 8.5 m/s, walk 4 m/s, crouch 3.2 m/s nominal. Check browser keyboard events.
3. Wall dodge from an arena wall: double tap away while in air. Verify outward movement, no second dodge until landing, and double jump still available. Test no wall, ramp, ceiling, corners.
4. Landing after forward and lateral movement: compression remains; roll/pitch react to travel and fall speed. B still cycles intensity. Ground FOV remains 90 and air 94.
5. Jump pads launch vertically; R resets; compare benchmark and run existing movement_smoke.gd and movement_regression.gd in local Godot.

Not included: mantle/vault, stairs-only step handling, stamina, moving map components or combat. No exact BF3 animation values were verified. Timing and heights are initial approximations, exposed in movement_settings.gd.
