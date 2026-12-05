# LOOMFALL — The Five Factions

All factions share the core resources **Gold**, **Timber**, **Stone** and **Aether** (mana harvested from
Ley-Crystals) plus **Supply** (population cap). Each faction *twists* the economy and base-building rules.
Everything is high fantasy: steel, magic, beasts, spirits and runes. **No machines.**

Legend: `G` gold · `T` timber · `S` stone · `Æ` aether · `Sup` supply. Stats are Milestone-1 baselines and
live in `scripts/game/defs.gd` (data-driven; this doc mirrors it).

---

## 1. Sun-Crested Crystal Orders (Humans) — *"Hold the line. Let the dawn do the rest."*

**Look:** white-gold plate, rose/magenta capes, cyan crystal inlays, domed solar-mana sanctums with hexagonal
crystal panels, torii-style shrine gates, cobbled pilgrim roads.

**Economy twist — Ley Attunement:** buildings placed within 14 m of a Ley-Crystal node gain +25 % production
speed. **Ley Obelisks** convert nearby crystal resonance into Aether passively (no worker needed).
**Base twist — Domed Sanctums:** buildings can be **warded** (Æ upkeep) for a damage-absorbing shield.

| Building | Cost | Role |
|---|---|---|
| Crystal Sanctum (HQ) | 400G 200T 200S | Trains Acolytes, drop-off, tier upgrades |
| Hearth Hall | 80G 60T | +10 Sup |
| Knight Barracks | 160G 100T 40S | Crested Knight, Ranger, Spellblade (T2) |
| Ley Obelisk | 60G 60S | +Æ over time; must be near crystals |
| Watch Spire | 100G 40T 80S | Defensive arcane tower |
| Sun Shrine (T2) | 180G 120T 80S | Shrine-Priest, Mage |
| Griffon Aerie (T3) | 240G 180T 100S | Griffon Rider |

| Unit | Cost | Notes |
|---|---|---|
| **Acolyte** | 50G | Worker. Gathers G/T/S, builds, repairs. |
| **Crested Knight** | 110G 30T | Sword & tower shield. *Shield Wall* (block 80 % frontal). |
| **Ranger** | 80G 40T | Longbow; glowing arrow trails. *Volley*. |
| **Spellblade** | 120G 20T 20Æ | Crystal-imbued blade; *Blink Strike*, splash on 3rd hit. |
| **Shrine-Priest** | 90G 30Æ | Heals; *Sanctify Ground*. |
| **Arcane Mage** | 100G 50Æ | Orb projectiles; *Ley Lance*. |
| **Griffon Rider** | 220G 60T 40Æ | Flying lancer. |

**Heroes** (level 1–10, 6-slot inventory):
- **Seraphine Valcrest, Dawnblade Paladin** — *Radiant Slash* (cone), *Dawn Aegis* (shield allies),
  *Lightbound Charge* (dash), Ult: *Sunfall* (AoE nuke + heal).
- **Archmagister Oren Hale, Solar Astronomer** — *Starfall*, *Mana Lens*, *Orbit Ward*, Ult: *Eclipse*.
- **Tamsin Rook, Spellblade Vanguard** — *Blink Strike*, *Smoke Veil*, *Resonant Edge*, Ult: *Thousand Cuts*.

---

## 2. Verdant Choir (Elves) — *"Everything that grows remembers."*

**Look:** pale jade & silver, living-wood armour, leaf-capes, glowing spirit-lanterns, trees that *are* buildings.

**Economy twist — Growth:** buildings are **planted** as seeds and grow over time (no builder needed once
planted). Elves harvest Timber without felling trees (*Song-harvest*, trees regrow). Aether comes from
**Moonwells** that also heal.
**Base twist — Uprooting:** Ancient tree-buildings can uproot and **walk**, fight, and re-root elsewhere.
**Terrain manipulation:** *Thicket Wall* grows impassable brambles; *Wind Road* creates speed lanes.

| Unit | Role |
|---|---|
| Wisp-Tender | Worker/planter |
| Thornblade Dancer | Fast melee duelist |
| Glade Archer | Long range, *Wind Arrow* knockback |
| Mist Illusionist | Creates decoy copies of units |
| Treant Walker | Heavy siege/tank |
| Nature-Spirit Stag Rider | Cavalry, heals while moving |
| Elder Treant | Ultimate unit; walking garrison |

**Heroes:** Ilyrael Thornsong (Wind-Weaver), Old Barkhollow (Elder Treant), Neve of the Mists (Illusionist).

---

## 3. Abyssal Host (Demonic) — *"Every death is a doorway."*

**Look:** obsidian black, blood-red rune veins, magenta hellfire, horned helms, jagged crystal spires.

**Economy twist — Essence:** any unit dying near an Abyssal **Soul-Well** yields **Essence** (replaces Aether).
Thralls mine gold, but Timber is replaced by **Blood-Obsidian** grown from corrupted ground.
**Base twist — Corruption:** buildings may only be placed on **corrupted terrain**, which spreads from Rift-Keeps
and Blight Spires; corruption slowly damages enemy units and heals demons.
**Rift summoning:** units arrive through **dimensional rifts** that can be opened anywhere you have vision
(at high Essence cost) — enables flanking.
**High-risk heroes:** Abyssal heroes are stronger but **lose a level** if they die.

| Unit | Role |
|---|---|
| Thrall | Worker |
| Bloodguard | Axe & spiked shield melee |
| Hexcaster | Hellfire bolts, *Hex* (slow) |
| Obsidian Brute | Large tank, *Ground Slam* |
| Rift Stalker | Invisible assassin, blinks |
| Soul-Midwife | Converts corpses into Essence/minions |
| Abyssal Behemoth | Ultimate siege-beast |

**Heroes:** Vharok the Unbound (Obsidian Warlord), Mother Sallow (Soul-Midwife), Kezrith (Rift-Herald).

---

## 4. Mirefang Clans (Goblins) — *"If it explodes, it's a weapon. If it doesn't, shake it."*

**Look:** mossy greens, mushroom caps, bone & rope, glowing alchemy flasks, giant toads and scrappy wyverns.

**Economy twist — Scavenging:** every corpse, wreck, or destroyed building on the map leaves **Scrap & Mana-Scraps**
that Goblin scavengers loot (big economy boost from *other people's* battles).
**Fungal farms** produce supply instead of houses; they spread and can be "popped" as gas traps.
**Base twist — Tunnels:** **Burrow Hubs** link into a tunnel network; any unit can travel hub-to-hub instantly.
**Unstable alchemy:** potion units have a % chance to misfire (randomised friendly-fire chaos, big payoff).

| Unit | Role |
|---|---|
| Scavenger | Worker/looter |
| Hex-Bomb Thrower | Arcing AoE potions |
| Shroom Shaman | Spore buffs/debuffs |
| War-Toad Rider | Tongue-grab cavalry |
| Wyvern Raider | Flying harasser |
| Bogmaw (unique) | Colossal war-toad |

**Heroes:** Grizzleguts Pox (Chemist), Queen Morra Toadcrown (Beast Queen), Skint (Scout-Thief).

---

## 5. Runeforged Holds (Dwarves) — *"Stone forgets nothing. Neither do we."*

**Look:** granite greys, bronze, ember-orange rune glyphs, braided beards, monolith fortresses on rune-rails.

**Economy twist — Rune Carving:** Stone is the primary resource; buildings are cheap in Gold but expensive in Stone.
Units can be **rune-inscribed** after training (choose 1 of 3 runes: Ward, Fury, Ember).
**Base twist — Relocatable Monoliths:** the Hold's core monolith can **pack up and roll** along self-laid
rune-rails to a new location, carrying the drop-off with it.
**Geomancy:** raise walls of earth, open fissures, create ramps (terrain-shaping).
**Bound Elementals:** Ancestor-spirits bound into stone/magma golems.

| Unit | Role |
|---|---|
| Delver | Worker/miner |
| Rune-Shield | Heavy phalanx; *Phalanx Lock* |
| Thunder-Axe | Thrown axes, chain lightning |
| Geomancer | Terrain-shaping caster |
| Stone Golem / Magma Golem | Bound elementals |
| Ancestor Colossus | Ultimate |

**Heroes:** Thane Brunhild Ashanvil (Geomancer-Thane), Grandfather Stone (Ancestor Golem), Dorrik Saltbeard.

---

## Milestone 1 implementation status
| Faction | Status |
|---|---|
| Sun-Crested Orders | **Playable** (Acolyte, Knight, Ranger, Spellblade, Mage, hero Seraphine; Sanctum, Hearth, Barracks, Obelisk, Spire, Sun Shrine) |
| Abyssal Host | **Playable / AI** (Thrall, Bloodguard, Hexcaster, Brute, hero Vharok; Rift-Keep, Blood Pit, War Pit, Soul-Well, Blight Spire, Hellforge) — shares M1 economy core, essence/corruption twists are Milestone 2 |
| Verdant Choir, Mirefang, Runeforged | Designed above — Milestone 2/3 |
