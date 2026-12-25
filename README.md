# The Lost Kingdom: Shadows of Eldoria

A complete, self-contained 2D pixel-art action-RPG built in **Godot 4.7** — every sprite, tile, sound and tune is generated in code. No art assets, no plugins: just `project.godot` and a handful of GDScript modules (~176 KB total).

> The night the sky split, a shadow crawled beneath the kingdom. Wake up in Willowbrook, gear up, and face the Shadow King.

| | |
|---|---|
| ![Title](docs/screenshots/1_title.png) | ![Village](docs/screenshots/2_village.png) |
| ![Battle](docs/screenshots/9_battle.png) | ![Cave](docs/screenshots/6_cave.png) |

## Features

- **6 hand-crafted areas** — Willowbrook Village, Whispering Forest, Crystal Caverns (dark + dynamic light), Forgotten Mountains (snow), Shadow Castle Courtyard (braziers), Shadow Castle (ominous brick depths)
- **Turn-based combat with a spellbook** — Attack / Spells / Items / Run; MP pool and three Blade-of-Dawn spells (Righteous Slash, Dawnlight, Smite) awakened by the Golem Warden
- **Crits, statuses & juice** — 8% base crit chance (gear can raise it), poison & stun ailments from bats, wraiths and the Shadow King, damage popups, hit-stop, screen shake, flashes and particle bursts
- **6 NPCs + roadside events** — Elder Rowan, Mira the Hunter, Smith Torvald (shop), Toby, the Watchman, a forest spirit; plus wandering travellers, peddlers and rainstorms that strike on the road
- **4 quests** — The Elder's Ask, Beasts of the Glade, A Song for the Forest, The Blade of Dawn — with gold / XP / gear rewards
- **Progression** — XP levels raise max HP, MP & attack; armor & rings (Leather Cuirass, Frost Cloak, Dawn Ring +crit) from chests, dig sites and the shop
- **Hidden dig sites** — cracked soil hides gold & potions; dig it up with SPACE
- **Bestiary & achievements** — every defeated enemy gets a lore entry in the pause menu; 10 achievements pop as toasts and collect on a TITLE trophy shelf
- **New Game+** — after the Shadow King falls, replay with a stronger hero against a tougher world
- **Persistence** — save / load from the pause menu; CONTINUE on the title screen
- **Chiptune audio** — a distinct music track per area plus SFX, all synthesized at runtime
- Retro dialogue boxes with typewriter text, treasure chests, signs, quest log, inventory screen, victory & death screens

## Controls

| Input | Action |
|---|---|
| WASD / Arrows | Move |
| SPACE / ENTER | Interact · advance dialogue · confirm |
| ESC | Pause menu (Resume · Inventory · Quests · Bestiary · Save · Load · Title) |
| Mouse | Menu / battle buttons |

## Screenshots

![Forest](docs/screenshots/5_forest.png)
![Dialog](docs/screenshots/3_dialog.png)
![Mountain](docs/screenshots/7_mountain.png)
![Castle](docs/screenshots/8_castle.png)
![Battle hit](docs/screenshots/9b_battle_hit.png)
![Spellbook](docs/screenshots/9c_spells.png)
![Quests](docs/screenshots/4b_quests.png)
![Inventory](docs/screenshots/10_inventory.png)
![Bestiary](docs/screenshots/10b_bestiary.png)
![Smithy](docs/screenshots/10c_shop.png)
![Victory](docs/screenshots/11_victory.png)
![Courtyard](docs/screenshots/8b_courtyard.png)

## Run it

**Grab a ready-to-play build** from the [Releases](../../releases) page — no engine install needed:

- `TheLostKingdom_macOS_arm64.zip` — macOS on Apple silicon (arm64, macOS 13+). Unsigned: right-click → Open on first launch.
- `TheLostKingdom_win64.zip` — Windows 64-bit.
- `TheLostKingdom_linux.zip` — Linux x86_64 (`chmod +x` first).
- `TheLostKingdom_web.zip` — unzip and serve the folder (`python3 -m http.server`).

All four are produced by `./build_all.sh` (macOS is exported universal by Godot 4.7, then thinned to arm64 with `lipo`).

Or run from source:

```sh
# with Godot 4.7+ on your PATH
git clone https://github.com/gnubyte/halvel-worlds.git
cd halvel-worlds
godot --headless --path . --editor --quit   # first run: rebuild the script-class cache
godot --path .
```

The project window is 640×360 (crisp-pixel `canvas_items` scaling) — it scales cleanly to any window size.

### Headless self-test

The repo ships with an end-to-end smoke test that plays the game by itself — accepts quests, fights through both mini-bosses and the final boss, casts spells, applies statuses, digs up a cache, triggers an event, saves, reloads, and asserts 62 checks:

```sh
godot --headless --path . -- --hv-test   # prints: === HV selftest OK ===
```

## How it's built

| Module | Role |
|---|---|
| `src/gfx.gd` | Every sprite/tile: 24-colour palette, ASCII-art → `ImageTexture`, outlined sprites, animated water, particle textures, dynamic light cookie |
| `src/hui.gd` | Retro 9-slice panels, buttons, HP bars, typewriter dialogue, toasts |
| `src/gdata.gd` | Area layouts (tile grids, spawns, exits), item/enemy/boss tables, dialogue |
| `src/world.gd` | Tile rendering, Y-sorted actors, collision, camera, darkness + light, sparkle ambience, triggers |
| `src/battle.gd` | Turn-based combat scene, AI-free player choices, damage flash & shake, boss variants |
| `src/hero.gd` | HP/XP/levels/inventory/equipment, save-load serialisation |
| `src/audio.gd` | Square/triangle/noise chiptune sequencer + SFX, generated on the fly |
| `src/main.gd` | Game state machine, quest logic, encounters, menus, save/load, self-test driver |

No external assets: `Image` → `ImageTexture` for art, and raw PCM `AudioStreamWAV` for all audio.

## License

MIT — do whatever you like with it.
