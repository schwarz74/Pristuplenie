# Pristuplenie (Преступление)

A fast-paced, PS2-style 3D First-Person Shooter set in Russia, built in **Godot 4** and **GDScript** with **Solo (vs AI Bots)** and **LAN Multiplayer** support.

---

## Features

- **PS2-Style Aesthetics & Minecraft-Inspired Title Screen**
  - Minecraft-style Main Menu with centered button stack (center-mid to center-bottom), pulsing splash text, and a live PS2-shaded background picture of two Gopniks (one holding an AK-47, one Slav-squatting with Vodka) in front of a Soviet Khrushchevka building.
  - Dedicated **Video Settings** screen with PS2 Graphics Filter toggle, Resolution dropdown (`640x480` through `2560x1440`), and Display Mode selector (**Windowed**, **Borderless Windowed**, **Fullscreen**).
  - Procedural low-resolution `TEXTURE_FILTER_NEAREST` Soviet textures (`TextureFactory`) and full-screen PS2 post-process shader (`assets/shaders/ps2_postprocess.gdshader`) with 640×360 downsampling, 4×4 Bayer dithering, color quantization, and subtle CRT scanlines.
  - Procedural 22 kHz retro WAV sound effects (`AudioSynth`) for all firearms, melee swings/hits, pickups, smoking cigarettes, and chugging vodka.
  - Procedural Soviet background music & per-map ambient soundscapes (`MusicPlayer`) with smooth crossfading: post-Soviet coldwave synth on the Main Menu, autumn courtyard wind & distant accordion on **Dvor**, 50 Hz fluorescent hum & radio pulses on **Khrushchevka**, taiga wind & string drones on **Les**, and cavernous terminal HVAC & Soviet PA chimes on **Aeroport**.
  - Rebindable keyboard & mouse controls (persisted automatically to `user://pristuplenie_settings.cfg`) with dynamic HUD prompts.
- **LAN Multiplayer (`NetworkManager`)**
  - Host or join local-network matches over **ENet** (`UDP port 7777`) with automatic **UDP LAN server discovery** (`port 7778`) plus Direct IP connect.
  - Server-authoritative hitscan, pickups, scoring, and round transitions; empty slots up to Max Players can optionally be filled by Host-controlled AI bots.
- **Two Game Modes**
  1. **Free For All**: All Gopniks fight everyone; kills give points; respawn timer on death (default 10s); most points at timer end wins.
  2. **Team Deathmatch (Elimination Rounds)**: **Russian Cops vs. Gopniks**. No respawning during a round; eliminating the entire enemy team wins the round; timer expiration ends the round as a **draw**.
- **Weapons, Pickups & Gameplay Settings**
  - **Starters**: Gopniks spawn with a **Butterfly Knife**; Cops spawn with a **Police Baton (PR-73)**.
  - **Random Map Pickups**: Carry at most **one** firearm at a time (M9 Beretta, AK-47, Sawed-Off Shotgun, Mosin-Nagant) and at most **one** healing item at a time — either **Cigarettes** (`+25 HP` in 1.5s) OR **Vodka** (full heal in 4.5s while slowed & vulnerable), both used with a single rebindable key (`C` by default; press `E` to swap).
  - **Main Menu Gameplay Settings Tab** (pre-match only, synced from Host to LAN clients): Customize weapon & consumable respawn delays, initial pickup spawn density (decreased to 70% / 28s–34s by default), ammo multiplier, starting health, player count, bot fill, and FFA/TDM timers.
- **Four Maps**
  1. **Dvor (`map_courtyard.tscn`)** *(Small)*: Inner Soviet courtyard packed with layered cover — playground structures, carpet-beating racks, parked Lada cars, Soviet vans, corrugated metal garages (*rakushki*), brick substations, concrete pipe stacks, and panel apartment blocks.
  2. **Khrushchevka (`map_apartments.tscn`)** *(Small CQB)*: One-story Soviet apartment building with 4 interconnected apartments featuring adjoining pass-through rooms (*prokhodnyye*) around a central corridor.
  3. **Les (`map_forest.tscn`)** *(Medium)*: Misty Russian birch & pine forest enclosed by a Soviet perimeter fence, featuring an abandoned hunting cabin (*izbushka*), walkable ranger watchtower, wrecked forestry truck, timber log piles, boulders, and a campfire clearing.
  4. **Aeroport (`map_airport.tscn`)** *(Large — 2× Scale)*: Huge 84m×56m Soviet airport terminal featuring Check-In Desks & Departure Board, Security Screening lanes, Baggage Claim carousels, Central Duty-Free/Bufet atrium, Passport Control booths, VIP Lounge & Café, Customs/Security offices, 4 Boarding Gates, and a panoramic tarmac view with a parked airliner.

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
| Swap Carried Firearm or Healing Item | `E` |
| Use Held Healing Item (Cigarettes / Vodka) | `C` |
| Scoreboard | `Tab` (hold) |
| Pause / Local Settings | `Esc` |

---

## Project Architecture

```text
assets/
  shaders/ps2_postprocess.gdshader   # PS2 low-res + Bayer dithering + CRT overlay
scenes/
  main_menu.tscn                     # Entry scene (3D backdrop + tabs + LAN + Gameplay Settings)
  match.tscn                         # Active match host (MatchManager + Map + HUD)
  maps/
    map_courtyard.tscn               # Map 1: Dvor (Soviet Courtyard)
    map_apartments.tscn              # Map 2: Khrushchevka (Soviet Apartments)
    map_forest.tscn                  # Map 3: Les (Russian Forest)
    map_airport.tscn                 # Map 4: Aeroport (Large Soviet Airport Terminal)
scripts/
  core/
    game_config.gd                   # Shared enums, constants, physics layers, default tuning
    game_state.gd                    # Autoload: match & gameplay settings, weapon/map registries, InputMap
    texture_factory.gd               # Autoload: procedural PS2 textures & material cache
    audio_synth.gd                   # Autoload: procedural retro SFX generator
    music_player.gd                  # Autoload: procedural Soviet Main Menu music & per-map ambient tracks
    network_manager.gd               # Autoload: ENet LAN Host/Join, UDP discovery, Lobby RPCs
    match_manager.gd                 # Core FFA & TDM match loop + LAN authoritative snapshot sync
  data/
    weapon_data.gd                   # WeaponData Resource schema
    consumable_data.gd               # ConsumableData Resource schema
  combat/
    combatant.gd                     # Shared CharacterBody3D base (HP, weapons, consumables, hitscan/melee)
    player_controller.gd             # Human FPS camera, input, viewmodel hooks, LAN client bridge
    remote_combatant.gd              # Interpolated LAN remote player / client-side bot proxy
    bot_controller.gd                # AI state machine (patrol, loot, combat, heal) using AStar3D
    weapon_viewmodel.gd              # First-person viewmodel & static low-poly mesh builders
    character_visuals.gd             # Low-poly Gopnik & Russian Cop 3D character models + animation
  world/
    map_base.gd                      # Base map class: geometry helpers, spawns, indexed pickups, AStar3D nav
    map_courtyard.gd                 # Dvor map geometry, dense cover, spawns, & waypoints
    map_apartments.gd                # Khrushchevka map geometry, spawns, & waypoints
    map_forest.gd                    # Les forest map geometry, spawns, & waypoints
    map_airport.gd                   # Aeroport 2x-size terminal geometry, spawns, & waypoints
    pickup_item.gd                   # Random weapon/consumable spawner (density & respawn driven by GameState)
    tracer_effect.gd                 # Bullet tracers, hit sparks, and cigarette smoke puffs
  ui/
    main_menu.gd                     # Redesigned 3D-backdrop Main Menu, LAN Lobby, & Gameplay Settings tab
    hud.gd                           # In-game retro FPS HUD, killfeed, Tab scoreboard, match-end screen
    pause_menu.gd                    # ESC pause menu (sensitivity, PS2 filter toggle, restart/leave)
```
