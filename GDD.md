# LOOMFALL — Game Design Document

**Genre:** Hero-led RTS (Warcraft III-style heroes & squads × Battle for Middle-earth-scale armies) with
seamless **RTS ↔ 3rd-person soldier possession**.
**Engine:** Godot 4.3, 3D, GDScript, Compatibility renderer (runs natively *and* in the browser via WebGL2).
**Style:** vibrant anime/illustrated cel shading, crisp dark ink outlines, glowing cyan ley-crystals, cherry petals.
**World rule:** pure high fantasy. Knights, mages, spirits, beasts, runes. No mechs, no sci-fi.

---

## 1. Pillars
1. **Command and be there.** Any soldier, any moment, one key: you go from general to blade-in-hand and back.
2. **Big, readable armies.** Hundreds of units with clear silhouettes, team colours and clean flow through chokes.
3. **A world worth wandering.** Wildlife, captives, shrines, caches and secret bosses reward leaving the road.
4. **Five truly different peoples.** Asymmetric economies, base rules and heroes (see `FACTIONS.md`).

## 2. Core loop
```
gather (G/T/S/Æ) → build/expand → train army & level heroes → scout/explore (camps, captives, bosses)
     ↑                                                                                 ↓
     └──────────── win fights (RTS micro + possession moments) ←── engage enemy ───────┘
```

## 3. Camera & control state machine
```
            ┌───────── F / HUD "Possess" (unit selected) ──────────┐
            │          or "Possess Random Soldier" button          ▼
   ┌────────────────┐   swoop tween (0.8 s)   ┌───────────────────────┐
   │  RTS_COMMAND   │ ───────────────────────▶ │  TRANSITION_DOWN      │
   │ high-angle cam │                          └──────────┬────────────┘
   └────────────────┘                                     ▼
            ▲              ┌──────────────────────────────────────────┐
            │              │  POSSESSED (3rd-person over-the-shoulder)│
            │              │  WASD · mouse-look · Space jump ·        │
            │              │  Shift dodge-roll · LMB attack ·         │
            │              │  RMB block/parry · 1–4 abilities         │
            │              └───────────────┬──────────────────────────┘
            │   unit dies / F / Esc        ▼
            │              ┌──────────────────────────┐
            └──────────────│  TRANSITION_UP (0.8 s)   │
                           └──────────────────────────┘
```
- The simulation **never pauses**. Other units keep executing orders and auto-engaging.
- **Commander's Presence**: the possessed unit emits an aura (12 m): allies +20 % damage, +2 armour.
  The possessed unit itself gets +35 % HP regen-free toughness and **manual-aim crits** (ranged shots
  that hit within the crosshair core / melee hits landed during the swing's sweet spot deal ×1.75).
- **Block/parry:** holding RMB blocks 75 % of frontal damage; pressing RMB within 0.22 s before a hit
  = **parry** (0 damage, attacker staggered 0.8 s, spark burst, hitstop).
- **Hitstop:** 60–90 ms global time-scale dip on heavy hits when possessing; camera shake scaled by damage.

## 4. RTS systems
| System | Implementation |
|---|---|
| Selection | Click, Shift-add, box select (screen-space rect), double-click selects same type on screen |
| Control groups | `Ctrl+1–9` assign, `1–9` recall, double-tap to centre camera |
| Orders | Right-click: move / attack / gather / build-resume; `A` + click attack-move; `S` stop; `H` hold; `Shift` queues waypoints |
| Pathfinding | `AStarGrid2D` on a 1 m navigation grid (obstacles from buildings/trees/rocks/cliffs/water) + **flow-of-crowd steering**: path following, separation, avoidance, arrival slowdown |
| Formations | Group moves are assigned slots in a box formation around the target, facing the move direction; ranged units placed behind melee |
| Economy | Workers gather 10 G / 10 T / 8 S per trip, drop-off at HQ (or nearest drop-off building); Obelisks give Æ near crystals |
| Building | Worker selected → build card → ghost placement (green/red validity) → worker walks & constructs; buildings rise from the ground |
| Tech | Tier upgrades at HQ (T1 → T2 unlocks Sun Shrine/Spellblade/Mage); weapon/armour upgrades |
| Fog of War | Per-team visibility grid (2 m cells): unexplored = black, explored = dimmed, visible = full. Enemy units hidden outside vision |
| Minimap | Terrain colours + fog + unit dots; click to move camera, right-click to order |
| AI | State machine: `ECONOMY → EXPAND → MASS_ARMY → ATTACK → DEFEND → REBUILD`, difficulty scales APM, build speed, wave size, resource bonus |

## 5. Living world ecosystem
| Element | Behaviour |
|---|---|
| **Ley-Stags** | Ambient herds; flee from battles. Heroes can **bind** them (ability) → join as fast scouts. |
| **Shadow Stalkers** | Territorial packs guarding gold; leash back to den when kited away. |
| **Stone-Shell Tortoises** | Slow, tanky; guard crystal fields; drop Stone. |
| **Crystal Wyverns** (M2) | Flying; perch on crystal spires; tameable. |
| **Captive cages** | Guarded camps; destroying the cage (or all captors) frees **Liberated Mercenaries** that join permanently. |
| **Secret side-boss** | *Corrupted Shrine Guardian* in a secluded ruin; drops **Heart of the Old Shrine** (army-wide +15 % damage aura) + rare spell scroll. |
| **Wayshrines** | Activate with any unit: temporary blessing (Petal Storm haste / Dawn Ward armour / Ley Surge regen) for that team. |
| **Treasure caches** | Placed on raised ledges reachable by **jumping in 3rd-person** (RTS units can't path there) → gold/items. |
| **Unstable mana-crystals** | Struck → crack → detonate after 1.2 s, damaging everything nearby. |
| **Merchant caravans** (M2) | Wander between roads; buy items/mercenaries. |
| **Collapsing bridges** (M2) | Destructible terrain on bridge maps. |

Neutral **density** (lobby setting: Sparse / Normal / Wild) scales number of packs, caches and crystals.

## 6. Biomes (palette + shader params + feature set)
| Biome | Palette | Features | Status |
|---|---|---|---|
| Cherry-Blossom Ley-Sanctuary | lush greens, pink petals, cyan crystals | torii, stone roads, cherry trees, crystal domes | **M1** |
| Crystalline Tundra / Astral Mirror-Plains | snow white, ice blue, violet aurora | reflective ice, blizzards, wild-magic anomalies | **M1 (palette + snow)**, anomalies M2 |
| Volcanic Rune-Forge | basalt, ember orange, magma glow | magma channels, rune-bridges, vents | **M1 (palette)**, hazards M2 |
| Shattered Sky-Archipelago | sky blue, gold, cloud white | floating isles, light-bridges, wind currents | M2 |
| Petrified Titan Graveyard | bone ivory, ochre, dusk purple | colossal fossils as terrain | M2 |
| Bioluminescent Deep-Caverns | deep teal, glow-magenta | crystal tides, narrow chokes | M3 |

## 7. Skirmish lobby
Player faction · AI opponent faction(s) · team setup (1v1 in M1; 2v2/FFA in M2) · AI difficulty
(Squire/Knight/Warlord) · neutral density · biome · starting resources · map seed.

## 8. Art & tech direction
- **Toon shader** (`shaders/toon.gdshader`): 3-band ramp with warm light/cool shadow tint, rim light, emissive.
- **Outline** (`shaders/outline.gdshader`): inverted-hull next-pass, constant-ish screen width, ink colour.
- **Terrain** (`shaders/terrain.gdshader`): vertex-colour splat (grass/dirt/road/rock), procedural cobblestones on
  roads (voronoi), painted noise grass, petal speckles, fog-of-war sampling.
- **Crystals** (`shaders/crystal.gdshader`): fresnel glow, internal pulsing bands, additive.
- **Units:** hand-painted models built in headless Blender (`tools/units/`): one mesh per rig segment
  with a baked painted atlas (hue-shifted light ramp, AO, edge wear, metal highlight bands) and a
  team/glow mask, drawn by `shaders/painted_unit.gdshader` with the ink outline. All 33 bipeds come from
  the unit library's spec table; quadrupeds and the showcase knight are hand recipes. Budgets are about
  2k triangles and a 512 px atlas for rank-and-file units, and up to 6k triangles and 1024 px for heroes
  and large units. Animation is **procedural skeletal-style** (`UnitRig`: idle breathing, gait, key-posed
  attacks, casts, spring secondary motion, ragdoll-lite deaths).
- **Buildings and props:** procedural (`ModelFactory` + `MeshBuilder`): domes, spires, torii, walls, with the toon shader.
- **Audio:** fully synthesized offline (`tools/gen_audio.py`): sword clashes, bow shots, spell whooshes,
  footsteps, UI clicks, and a pentatonic koto/strings music loop.
- **Voices:** `tools/gen_voices.py` (edge-tts or Piper, local/free) → OGG. M1 ships text barks; voices wired in M2.
- **UI:** stone-and-gold framed panels with cyan crystal gem accents, carved-corner buttons, parchment tooltips,
  all drawn via a code-built `Theme` (`scripts/ui/ui_theme.gd`) + custom `_draw` ornaments; font: Cinzel-style serif.

## 9. Milestones
- **M1 — Playable core & skirmish vertical slice** *(this build)*: cel-shaded terrain/outlines, RTS camera, possession
  with melee/block/parry/projectiles/death fallback, crowd pathfinding, G/T/S/Æ economy, base building, combat,
  neutral creatures, 1 captive camp, 1 side-boss, wayshrine, treasure cache, unstable crystals, fog of war,
  minimap, 1v1 AI skirmish, 2 playable factions, 3 biome palettes, web build.
- **M2:** remaining three factions, hero inventories & items shop, voiced lines, portraits polish, 2v2/FFA,
  sky-archipelago + titan graveyard biomes, taming, merchants, collapsing bridges.
- **M3:** Campaign (prologue + Act I), cutscene DSL, campaign save/progression, remaining biomes.
- **M4:** Acts II–V, secret missions, balance, polish.
