# Movement lab acceptance test (Etapa 02.1)

- Run `main.tscn` with F6 for the original baseline; it remains unchanged. Keep the browser focused and note average FPS after 15 s; 59.x is normal on a 60 Hz display.
- F5 / Web export should open `maps/arenas/movement_lab.tscn`. Click canvas to lock pointer; ESC releases; click recaptures. Confirm mouse look in both axes.
- WASD: accelerate, stop, diagonal speed; run into wall and orange blocks, check collision.
- Space: tap to jump; release and tap once in air for double jump; a third tap must not jump again. Hold space for auto bunny hop, steer with mouse + A/D to build momentum.
- Double-tap W/A/S/D within 250 ms on ground; dodge follows view-relative direction. Repeated tap in air must not dodge.
- Walk onto each cyan pad; check launch and landing on elevated platforms. R resets pose and speed. Walk off arena if possible: y < -12 resets.
- Compare desktop and browser, keep browser tab visible, check F12 Console. No networking or weapon systems yet.
- Headless automatic tests check acceleration, cap, friction, InputMap, floor, pad impulse, respawn. They do NOT test real pointer lock or hands-on input.

## 02.1 manual checks
- Run, strafe, turn quickly: sway/roll/bob should be visible without input delay.
- Jump, dodge and land: check spring feedback, B cycles strong/reduced/off.
- Both pads launch straight up from rest and when entering at speed.
- While airborne hold W/A/S/D, reverse and release; check landing accuracy.
- Verify Web export and FPS. Camera values are in player.tscn > Head > Camera3D.
- Check ramps, wall edges and low ceilings while jumping, looking up/down and using intense camera effects. Cosmetic displacement must retract near solids without moving the player capsule or adding mouse-look delay.
- Repeat at different viewport aspect ratios and frame rates. The automated rate checks establish finite, bounded effects, not perceptual equivalence.
- After exporting a new build, reload the browser to use it. Record browser/GPU/resolution and FPS over the full benchmark; a single HUD reading does not establish sustained performance.
- Walking sway now defaults to 75% of the original intensity: compare straight walking and strafing with jumping/landing feedback. Adjust `walking_sway_scale` on the camera if needed.
- FOV stays at 90 degrees on the ground and opens smoothly toward 94 degrees whenever airborne, regardless of horizontal or vertical speed. Check a stationary jump, vertical pad launch, falling from a ledge and the apex of a jump. Landing returns it smoothly to base. B reduced/off must also reduce/disable the FOV effect.
