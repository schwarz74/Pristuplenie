# Pristuplenie (Преступление)

A fast-paced, PS2-style 3D First-Person Shooter set in Russia, built in **Godot 4** and **GDScript** for 8 players (1 human + 7 AI bots, structured for easy expansion).

---

## Features

- **PS2-Style Aesthetics**
  - Procedural low-resolution `TEXTURE_FILTER_NEAREST` Soviet textures (`TextureFactory`): Khrushchevka panel blocks, faded floral/striped wallpapers, hanging Soviet wall rugs (*kovry*), checkered linoleum, oak parquet, 3-stripe gopnik tracksuits, and Russian Militsiya/Politsiya uniforms.
  - Full-screen PS2 post-process shader (`assets/shaders/ps2_postprocess.gdshader`) with 640×360 downsampling, ordered 4×4 Bayer dithering, color quantization, and subtle CRT scanlines/vignette (toggleable in the Main Menu or Pause Menu).
  - Procedural 22 kHz retro WAV sound effects (`AudioSynth`) for all firearms, melee swings, hits, pickups, smoking cigarettes, and chugging vodka.
- **Two Game Modes (8 Players)**
  1. **Free For All**: All 8 Gopniks fight everyone; kills award points; dead players respawn after a **10-second timer**; player with the most points when the timer ends wins.
  2. **Team Deathmatch (4v4 Elimination Rounds)**: **Russian Cops vs. Gopniks**. No respawning during a round; eliminating the entire enemy team wins the round; timer expiration ends the round as a **draw** (first to 3 rounds wins the match).
- **Weapons & Inventory**
  - **Starters**: Gopniks spawn with a **Butterfly Knife**; Cops spawn with a **Police Baton (PR-73)**.
  - **Random Map Pickups** (carry at most **one** firearm at a time, with limited ammo per pickup):
    - **M9 Beretta Pistol** (fast semi-auto, 24 total rounds)
    - **AK-47 Rifle** (full-auto, 36 total rounds)
    - **Sawed-Off Shotgun** (8-pellet close-quarters blast, 6 shells)
    - **Mosin-Nagant Rifle** (high-damage precision bolt-action, 6 rounds)
- **Health & Healing Consumables**
  - Players start at **100 HP** with **no automatic regeneration**.
  - **Cigarettes** (`3` / `C`): Fast 1.5s use, restores **+25 HP**.
  - **Vodka** (`4` / `V`): Slow 4.5s chug, restores **full HP (+100)**, but leaves you moving slowly and unable to shoot while drinking (left-click cancels early).
- **Two Compact 8-Player Maps**
  1. **Dvor (`map_courtyard.tscn`)**: Inner courtyard with a Soviet playground (sandbox, climbing fort, swingset, slide, ping-pong table, wooden gazebo), parked Lada cars, benches, and porches completely enclosed by tall Soviet apartment blocks.
  2. **Khrushchevka (`map_apartments.tscn`)**: One-story interior of a Soviet apartment building with 4 interconnected apartments featuring adjoining pass-through rooms (*prokhodnyye*) around a central corridor with zero dead-ends.

---

## Controls

| Action | Key / Input |
|---|---|
| Move | `W` `A` `S` `D` |
| Look / Aim | Mouse |
| Fire / Melee Slash | `Left Mouse Button` |
| Sprint / Crouch / Jump | `Shift` / `Ctrl` / `Space` |
| Reload | `R` |
| Switch to Melee / Picked-up Firearm | `1` / `2` or Mouse Wheel |
| Swap Carried Firearm with Nearby Pickup | `E` |
| Smoke Cigarette (+25 HP, quick) | `3` or `C` |
| Drink Vodka (+100 HP, slow/vulnerable) | `4` or `V` |
| Scoreboard | `Tab` (hold) |
| Pause / Settings | `Esc` |

---

## Project Architecture (Guide for Future Expansion)

```text
assets/
  shaders/ps2_postprocess.gdshader   # PS2 low-res + Bayer dithering + CRT overlay
scenes/
  main_menu.tscn                     # Entry scene (mode/map/team selection)
  match.tscn                         # Active match host (MatchManager + Map + HUD)
  maps/
    map_courtyard.tscn               # Map 1: Dvor (Soviet Courtyard)
    map_apartments.tscn              # Map 2: Khrushchevka (Soviet Apartments)
scripts/
  core/
    game_config.gd                   # Shared enums, constants, physics layers, tuning
    game_state.gd                    # Autoload: match settings, weapon/consumable/map registries, InputMap setup
    texture_factory.gd               # Autoload: procedural PS2 textures & material cache
    audio_synth.gd                   # Autoload: procedural retro SFX generator
    match_manager.gd                 # Core FFA & TDM round loop, timers, spawns, scoring
  data/
    weapon_data.gd                   # WeaponData Resource schema
    consumable_data.gd               # ConsumableData Resource schema
  combat/
    combatant.gd                     # Shared CharacterBody3D base (HP, weapons, consumables, hitscan/melee)
    player_controller.gd             # Human FPS camera, input, viewmodel hooks, spectator cam
    bot_controller.gd                # AI state machine (patrol, loot, combat, heal) using AStar3D
    weapon_viewmodel.gd              # First-person viewmodel & static low-poly mesh builders
    character_visuals.gd             # Low-poly Gopnik & Russian Cop 3D character models + animation
  world/
    map_base.gd                      # Base map class: geometry helpers, spawns, pickups, AStar3D nav
    map_courtyard.gd                 # Dvor map geometry, spawns, & waypoint graph
    map_apartments.gd                # Khrushchevka map geometry, spawns, & waypoint graph
    pickup_item.gd                   # Random weapon/consumable spawner & swap prompt
    tracer_effect.gd                 # Bullet tracers, hit sparks, and cigarette smoke puffs
  ui/
    main_menu.gd                     # Title & match configuration screen
    hud.gd                           # In-game retro FPS HUD, killfeed, Tab scoreboard, match-end screen
    pause_menu.gd                    # ESC pause menu (sensitivity, PS2 filter toggle, restart)
```

### How to Expand the Game
- **Add a new weapon**:
  1. Add an enum value to `GameConfig.WeaponId` in `scripts/core/game_config.gd`.
  2. Register a `WeaponData` entry in `GameState._register_weapons()` and add its ID to `PICKUP_WEAPON_POOL`.
  3. Add its 3D low-poly geometry branch in `WeaponViewmodel.build_weapon_mesh()`.
- **Add a new map**:
  1. Create a subclass of `MapBase` in `scripts/world/` implementing `_build_environment()`, `_build_map_geometry()`, and `_define_spawns_and_nav()`.
  2. Wrap it in a `.tscn` under `scenes/maps/` and register it in `GameState._register_maps()`.
- **Swap procedural meshes/audio for imported Blender `.glb` / `.wav` assets**:
  - Replace the mesh generation inside `WeaponViewmodel.build_weapon_mesh()` and `CharacterVisuals.build()` or load `.wav` files in `AudioSynth._build_all_sounds()` without touching any gameplay scripts.
- **Add Networking / Multiplayer**:
  - `Combatant` is cleanly decoupled from `PlayerController` and `BotController`, and `MatchManager` already routes all combatant spawns, damage, kills, and round transitions centrally.
