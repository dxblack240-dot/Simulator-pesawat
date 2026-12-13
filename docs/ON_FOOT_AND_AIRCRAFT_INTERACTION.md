# On-Foot & Aircraft Interaction Update

## Scope

This update adds a lightweight 3D player character, safe ground-only aircraft entry/exit, walking controls, and HUD control-mode switching. It is integrated into the existing Godot 4.4 project and preserves the existing 3D flight controller and the original 2D systems.

## Controls

### Desktop
- `W`, `A`, `S`, `D`: walk forward/left/back/right while outside the aircraft.
- `F`: enter or exit the aircraft.
- Existing flight keys remain active only while the player is piloting.

### Android
- On-foot mode: four directional touch buttons and `MASUK PESAWAT`.
- Aircraft mode: existing flight joystick, throttle slider, engine/brake/assist controls and `KELUAR PESAWAT`.
- The HUD swaps the visible control set when the player enters or exits.

## Interaction rules

- Exit is permitted only when altitude is at or below 0.5, speed is at or below 1.0, and engine is OFF.
- Entry requires the same grounded/stopped condition and engine OFF.
- Entry is allowed within 6 world units of the parked aircraft.
- Aircraft simulation and flight input are disabled while the character is on foot.
- The world streaming target follows the character on foot and the aircraft while piloting.

## Architecture

- `scenes/player/PlayerCharacter3D.tscn`: character capsule, low-poly placeholder body/head, third-person camera.
- `scripts/player/PlayerCharacter3D.gd`: CharacterBody3D movement and terrain-height following.
- `scripts/main/Main.gd`: enter/exit state orchestration and world target switching.
- `scripts/aircraft/AircraftController3D.gd`: `pilot_controlled` gate for flight input and physics.
- `scripts/ui/HUD.gd` + `scenes/ui/HUD.tscn`: touch D-pad and automatic flight/on-foot HUD switching.

## Skill-guided implementation rules

Follow the repository's `godot-gdscript`, `godot-nodes-scenes`, `godot-signals-groups`, `godot-physics`, `godot-3d-essentials`, `input-systems`, `game-ui-ux`, `camera-systems`, and `performance-optimization` skills. Keep movement in `_physics_process`, use Input Map actions rather than raw key polling, keep the character collision capsule uniform, and profile before adding costly character animation or shadows.

## QA checklist

- [ ] Start a new flight and confirm aircraft controls remain unchanged.
- [ ] Stop the aircraft, turn the engine OFF, approach within 6 units and press F / `MASUK PESAWAT`.
- [ ] Confirm aircraft chase camera and flight controls reactivate.
- [ ] Stop the aircraft and press F / `KELUAR PESAWAT`.
- [ ] Confirm the player appears beside the aircraft and the on-foot camera activates.
- [ ] Confirm WASD and Android D-pad move the player, including diagonal normalization.
- [ ] Confirm throttle/flight controls are hidden on foot and D-pad is hidden in aircraft mode.
- [ ] Confirm entering is rejected while engine is on, aircraft is moving, or airborne.
- [ ] Confirm exiting is rejected while moving or airborne.
- [ ] Confirm chunk streaming follows the player on foot.
- [ ] Run Godot headless import, script compile checks, main-scene smoke test, then Android device profiling.

## Verification status

Static file/path inspection and ZIP integrity checks are performed for this package. The Godot executable is not available in the current build environment, so GDScript parsing, live physics, touch input, and Android FPS/memory tests remain pending in the Godot editor/device.
