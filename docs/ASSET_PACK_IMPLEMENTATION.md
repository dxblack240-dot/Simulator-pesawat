# SKYBOUND — Airport & Aircraft Asset Pack Implementation

## Reference review

Visual targets reviewed from the user-provided images:
- stylized civilian aircraft: light propeller plane, biplane, aerobatic plane, private/business jet and passenger jet;
- military aircraft silhouettes: twin-tail fighter and utility helicopter;
- airport: large hangar, terminal, ATC tower, runway, taxiway, apron, windsock and parking markings;
- remote desert airbase: tents, containers, fuel/support vehicles and perimeter props.

Project constraints verified from `project.godot`, `docs/GDD.md`, `scenes/world/Airport3D.tscn`, and `scenes/aircraft/Aircraft3D.tscn`:
- Godot 4.4 project, GDScript 2.0, GL Compatibility renderer;
- current default game is 2D top-down and targets Android landscape;
- 3D scene/controller scaffolding exists but is not the configured main scene;
- preserve the current main scene, 2D aircraft controller, mission/save systems and touch UI.

## Implemented starter pack

Location: `assets/3d/airport_lowpoly_pack/`

- `AssetPackBuilder.gd`: runtime construction of low-poly primitive hierarchies;
- `ASSET_MANIFEST.json`: provenance, license and technical-check status;
- `README.md`: reuse and known limitations.
- Preview scene: `scenes/showcase/AirportAssetShowcase.tscn`.

The pack includes a light aircraft, biplane, twin-engine jet, fighter-style jet, rescue helicopter, hangar, terminal, ATC tower, desert tents, runway/taxiway/apron, fuel truck, cargo container and windsock. These are original procedural starter meshes, not imported third-party GLB marketplace models.

## Required agent-skill order

Use the following skills from `awesome-gamedev-agent-skills` in this order:

1. Router: detect `project.godot` and select Godot 4.7-compatible skill instructions while respecting the actual project feature version (4.4).
2. `create-game-assets`: lock art direction, palette, silhouette, scale, triangle/texture budget, source/license and asset manifest.
3. `godot-3d-essentials`: renderer-aware materials, camera, lights, environment and scene preview.
4. `godot-nodes-scenes`: split reusable aircraft/buildings/props into small `.tscn` scenes and validate paths.
5. `godot-gdscript`: typed GDScript, resource loading and code conventions.
6. `godot-physics`: simple collision proxies, layers/masks and Area3D interaction zones.
7. `game-ui-ux`: hangar browsing, aircraft selection, safe-area layout and touch targets.
8. `godot-gdscript-headless-testing`: import and automated smoke tests; count failures and exit non-zero.
9. `godot-export`: Android export templates, ARM targets and final export validation.

Install the skills in a compatible coding-agent workspace with:

```bash
npx skills add gamedev-skills/awesome-gamedev-agent-skills
```

Relevant upstream references:
- https://github.com/gamedev-skills/awesome-gamedev-agent-skills
- https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
- https://mint.gg/free-3d-models/collection/airplanes/low-poly
- https://mint.gg/free-3d-models/collection/airport/low-poly

## Production sequence and acceptance gates

### Phase A — asset direction
- Match low-poly silhouette, proportions, palette, camera angle and detail density to the reference images.
- Define world units, forward axis (-Z), origin/pivot and scale for each aircraft/prop.
- Keep shared materials and use a small palette for Android.

### Phase B — modular assets
- Split aircraft and facilities into individual reusable scenes.
- Add separate simple collision proxies; never use detailed visual meshes as default collision.
- Add LODs or distance-based visibility for repeated scenery.
- Add propeller/rotor animation only after pivots and visual proportions are approved.

### Phase C — integration
- Keep the 2D main scene and its simulation intact unless the product owner explicitly approves a 3D game-mode migration.
- Integrate 3D assets first into the existing 3D preview/hangar/airport path.
- Keep UI text and controls native to Godot, not baked into textures.

### Phase D — QA and Android performance
- Run a fresh headless import before tests.
- Run scene/path checks and smoke tests; inspect logs for `SCRIPT ERROR` and `ERROR:`.
- Verify orientation, scale, normals, materials, camera visibility, collision fit and pivots.
- Profile draw calls, visible instances, texture memory, shadow cost and frame time on a real Android device.
- Test low/mid-tier devices and thermal behavior; do not claim a frame-rate target without measurement.

## Current validation status

Static file/path inspection completed. A Godot executable was not available in the execution environment, so no Godot import, headless parse, runtime screenshot, physics test, or Android export is claimed. `technical_checks_passed` remains `false` in the asset manifest until those gates are run.
