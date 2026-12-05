# CLAUDE.md — Loomfall

High-fantasy RTS with RTS <-> third-person possession. Godot 4.3, GDScript, GL Compatibility
renderer (must run as WebGL2). Design docs: `GDD.md` (systems), `FACTIONS.md`, `STORY.md`.

## World rule
100% high fantasy: knights, mages, spirits, demons, beasts. No mecha, guns or sci-fi, in art or text.

## Architecture
- `main.tscn` is a bare Node running `scripts/core/main.gd` (`Main`). It builds everything in code.
  The only autoload is `Audio` (`scripts/core/audio.gd`).
- `Game` (`scripts/game/game.gd`, static `Game.I`) owns the match: world build, update loop,
  economy, spatial hash (6 m cells), fog, encounters, victory. It also runs the menu's AI-vs-AI
  showcase (`cfg.showcase`).
- Data lives in `Defs` (`defs.gd`): factions, units, buildings, research, abilities, items, biomes, difficulty.
- Entities: `Entity` -> `Unit` / `Building`; `ResNode` for resources; `Projectile`; `Vfx` helpers.
- Models: `ModelFactory` + `MeshBuilder` merge procedural primitives into one mesh with vertex colours.
  COLOR.a < 1 marks emissive parts. Uses the toon material plus an inverted-hull outline `next_pass`.
  **Painted units** (the art target): `tools/units/` builds models in headless Blender (`pip install bpy==5.1.2`)
  as one mesh per rig segment with a baked hand-painted atlas and a team/glow mask
  (`assets/units/<model>/`). `ModelFactory._seg()` uses them automatically, with `painted_unit.gdshader`.
  Every unit has one: bipeds come from the spec table in `tools/units/lib.py`; quadrupeds and showcase
  units from `tools/units/recipes/`. New and reworked units go through this pipeline; see `tools/units/README.md`.
  `UnitRig` animates procedurally (see Animation below).
- Navigation: `NavGrid` (AStarGrid2D, 1 m cells on a 192 m map). Solid values: 1 static, 2 building, 3 jump platform.
- Control: `RTSController` (camera, selection, orders, command card) and `Possession` (third person).
- AI: `AIPlayer` state machine (economy -> mass army -> attack, with defend interrupts).
- Teams: 1 player, 2 AI, 3 creeps, 4 wildlife, 5/6 extra players (2v2 / FFA).
- Campaign: `Missions` (data for all 26 missions), `Campaign` (progress in `user://campaign.json`,
  match config), `MissionDirector` (objectives, triggers, actions, win/lose), `DialogueBox`
  (portraits from `assets/portraits/` with expressions and talking mouths).

## Animation (`unit_rig.gd`)
- Bipeds: pelvis -> spine -> neck, shoulder -> elbow, hip -> knee -> ankle. Quads: body, head, tail,
  four two-segment legs. `ModelFactory` builds one mesh per segment; `MeshBuilder.origin` sets the pivot.
- Pose = array of channels (`PY`, `SPX`, `ARX`, ...). Base layer is procedural (breathing, weight shift,
  glances, gait timed from real ground speed). Knees are solved from thigh angle and hip height so
  feet stay on the ground.
- Actions are key-posed clips in `_build_clips()` (`[t, ease, {channel: value}]`; channels a key
  omits follow the base pose). Variants are chosen per weapon and per possession combo step.
  Melee contact happens at t~0.52, so keep strikes between 0.44 and 0.6.
- Secondary motion uses damped springs: momentum lean, cape, tail, hit flinch (`hit()`), and the
  ragdoll-lite death (`begin_death()`: gravity topple toward the push, bounce, limp limbs).
- Review changes visually: `xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/anim_gallery.gd -- <out_dir> walk attack death ...`
  writes one strip per model (columns = time samples).

## Conventions
- **Never write `var x := <expr>` when the expression is untyped** (Variant from a Dictionary,
  an untyped array element, or a Variant-returning call). It is a parse error under our settings.
  Use `var x = ...` or an explicit type.
- Prefer named methods over multi-line lambdas.
- No placeholder assets. A new unit mesh is a `SPECS` entry in `tools/units/lib.py` or a recipe in `tools/units/recipes/` (other meshes are built in `ModelFactory`). A new UI art piece is added to
  `tools/gen_ui.py`, and a new sound to `tools/gen_audio.py`. Re-run the tool and commit the output.
- UI uses the theme from `scripts/ui/ui_theme.gd` (variations Title, Header, Value, Small,
  BigButton, DarkPanel). Do not hard-code default Godot styles.

## Commands
```bash
godot --headless -- --autotest                 # full AI-vs-AI match smoke test, exits when done
godot --headless -- --campaigntest [--only=m3] [--secs=75]   # runs every campaign mission briefly
python3 tools/units/build.py all               # rebuild painted unit models (headless Blender)
godot --headless --export-release "Web" build/web/index.html
cd build/web && python3 -m http.server 8765    # then open index.html (#skirmish / #possess hooks skip the menu)
python3 tools/gen_ui.py && python3 tools/gen_audio.py   # regenerate assets
```
Headless runs print `mesh_get_surface_count: Parameter "m" is null`. That comes from the dummy
renderer and is harmless.

## Deploy
`.github/workflows/pages.yml` downloads Godot 4.3 and its templates, exports the Web preset and
publishes to GitHub Pages on every push to `main`. The Web preset has threads off, so no
COOP/COEP headers are needed.
