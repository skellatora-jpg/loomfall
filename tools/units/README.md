# Painted unit pipeline (Blender, headless)

Loomfall's units are original models built by script in Blender and animated in-game by the
procedural `UnitRig`. Nothing is hand-sculpted or downloaded, so the whole roster can be
regenerated from text.

## Setup
```bash
pip install bpy==5.1.2          # Blender 5.1 as a Python module (headless, includes Cycles + glTF)
```

## Build
```bash
python3 tools/units/build.py human_knight     # one model (~10 s)
python3 tools/units/build.py all              # every recipe in recipes/
godot --headless --import                     # let Godot pick up the new files
```
Output: `assets/units/<model>/<model>.glb`, `albedo.png`, `mask.png`. `ModelFactory` uses a
painted model automatically when its folder exists; otherwise it falls back to the code-built mesh.

## How a model is made
1. **Recipe** (`recipes/<model>.py`) places primitives with `u.part(segment, region, prim, size, pos, rot, ...)`.
   - Coordinates are Godot rig space: metres, y up, **-z forward**, y = 0 at the hip joint. Joint heights
     match `UnitRig` (`SPINE_Y 0.22`, `NECK_Y 0.66`, shoulders at ±0.33/0.56, hips at ±0.13/-0.02,
     elbow 0.3 below the shoulder, knee 0.44 below the hip, ankle 0.42 below the knee).
   - `prim`: box, sph, hemi, cyl (with `taper`), cone, torus (`ring` = thickness), wedge. `bevel` adds
     a chamfer that catches painted edge highlights; `mirror=True` mirrors left/right.
   - `segment` is the bone the part rides on: pelvis, torso, head, uarm_l/r, arm_l/r (forearm, hand
     and held item), thigh_l/r, shin_l/r, foot_l/r. `u.tip("arm_r", pos)` marks the weapon tip.
   - `region` picks the paint: steel, steel_dk, gold, leather(_dk), wood, skin, chain, cloth_dk, white,
     ink, glow, and the team-tinted regions **team** / **team_metal**. Palette lives in `kit.REGIONS`.
2. **Finish** (`kit.Unit.finish`): apply modifiers, join parts per segment, move each origin onto its
   joint pivot, decimate down toward the recipe's `TRIS` budget (never below 50 %), smart-UV and pack
   all segments into one atlas.
3. **Paint bake** (Cycles, emission bake): base colour × ambient occlusion × top-front key light ×
   vertical gradient (darker toward the feet) × brush noise, plus warm edge wear from a Bevel-node
   edge mask and a painted highlight band on metal. Wood gets grain, chain gets rings. Team regions
   bake in grey. A second bake writes `mask.png` (R = team, G = glow).
4. **Export** GLB: one mesh node per segment, plus `tip_*` empties. No materials: the game applies
   `shaders/painted_unit.gdshader` (team tint from the mask, soft two-tone light, rim, glow) and the
   shared ink outline.

## Budgets (web)
Rank-and-file about 2–2.5k triangles and a 512 px atlas; heroes and bosses about 5–8k triangles and
1024 px (`TRIS = 6000`, `TEX = 1024` in the recipe).

## Checking a model
```bash
xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/anim_gallery.gd -- out idle walk attack --models=human_knight
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 -- --shot=out.png --lineup --units=knight,knight,spellblade
```
The first writes animation strips; the second places the listed units (alternating player and enemy
team colours) in a real match and saves a close-up.
