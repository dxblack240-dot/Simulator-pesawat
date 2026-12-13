# SKYBOUND Low-Poly Airport & Aircraft Starter Pack

A modular, original procedural 3D starter pack for Godot 4.x, inspired by the uploaded visual references. It contains light aircraft, biplane, twin-engine jet, fighter-style jet, rescue helicopter, terminal, hangar, ATC tower, desert tents, runway/taxiway/apron markings, fuel truck, container, and windsock.

## Preview

Open `scenes/showcase/AirportAssetShowcase.tscn` in Godot 4.4+ and run the scene. The pack is intentionally separate from the default 2D main scene; it does not silently replace the current game mode or the existing 2D aircraft physics.

## Reuse

`AssetPackBuilder.gd` creates each object as a named Node3D hierarchy using primitive meshes and shared material colors. You can copy the builder into another scene and call its build functions, or split each `make_*` function into a dedicated reusable `.tscn` when the art direction is approved.

## Scope and production notes

- These are lightweight stylized starter meshes, not detailed marketplace-grade GLB models.
- No external asset pack was embedded. This avoids uncertain redistribution terms and keeps the project self-contained.
- Original geometry is released under CC0-1.0.
- Collision proxies, LODs, UV textures, animated control surfaces, rotating rotor/propeller animation, and model-specific flight physics are not included yet.
- The reference image includes both civilian and military aircraft. Military aircraft are included as visual scenery only; the pack does not add weapon systems or combat gameplay.
- Renderer target remains the project's existing GL Compatibility renderer for Android compatibility.

## Suggested next production pass

1. Replace blockout proportions with reviewed GLB models where needed.
2. Split aircraft and facilities into independent reusable scenes.
3. Add simple collision proxies and LOD variants.
4. Add propeller/rotor animations and landing-gear details.
5. Profile on a target Android device before increasing geometry, lights, or shadow count.
