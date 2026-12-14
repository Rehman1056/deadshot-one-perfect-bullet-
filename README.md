# DEADSHOT — ONE PERFECT BULLET

A low-poly 3D tactical one-button sniper game built in **Godot 4.7.2** (GDScript, GL Compatibility / WebGL2 renderer) for **Slapjam #3**.

## Game Overview & Concept

**One Button. One Breath. One Perfect Bullet.**

Step into the role of sniper **Vesper** across 5 escalating operations in a mobile-portrait `720×1080` (`480×720` desktop window override) 3D tactical range. Designed around a pure one-button control scheme (touch, mouse, or `SPACE`), the game pairs hold-to-zoom breathing stabilization with deterministic step-raycast ballistics, crosswind drift, gravity drop, and slow-motion bullet-cam / whip-zoom impact cinematics.

## Features & Mechanics

- **One-Button Aim & Fire System (`SniperController.gd`)**:
  - **Hold to Zoom:** Smoothly zooms from `55°` overwatch FOV to `18°` scoped FOV while dampening Lissajous breathing sway into the `1.2s–2.8s` golden sweet spot (holding past `2.8s` introduces lung fatigue tremor).
  - **Drag to Aim:** Touch drag or mouse motion steers yaw and pitch within mission sight limits.
  - **Quick Tap (`< 0.18s`):** Cancels scope cleanly without firing.
  - **Release (`>= 0.18s`):** Fires a round with recoil and bolt-cycle animation.
- **Ballistics & Dual Impact Camera (`BulletSimulation.gd`)**:
  - Deterministic step-raycast 7.62mm tracer rounds (and AT-4 rocket warheads in Mission 05) with `9.8` gravity drop, wind drift (`WIND_FACTOR = 0.55`), and `ImmediateMesh` vapor trail.
  - Supports **Fast Whip-Zoom Cut** (default for mobile/WebGL2) or **Full 3D Bullet-Follow Camera** (toggleable in Settings).
- **5 Procedurally Constructed 3D Operations (`MissionData.gd`, `MissionSceneBase.gd`, `LowPolyBuilder.gd`)**:
  1. **M-01 · COLD ZERO (Alpine — 140m, 2 Ammo, +2.0 m/s wind):** Eliminate the crimson-vested Command Target beside the radio mast.
  2. **M-02 · RED TIE PROTOCOL (Desert — 185m, 3 Ammo, -5.0 m/s wind):** Identify and eliminate the Courier (red tie & silver briefcase) while avoiding fuel mechanics. Unlocks `M24-Valkyrie`.
  3. **M-03 · MISTWATCH (Forest — 210m, 4 Ammo, +4.0 m/s wind):** Time your shot as the Recon Specialist crosses between wooden cover panels.
  4. **M-04 · DARK CIRCUIT (Thermal Night — 240m, 5 Ammo, -7.0 m/s wind):** Track the Saboteur's heat signature through a GLSL FLIR thermal scope (`thermal_scope.gdshader`) under sweeping searchlights. Unlocks `CSR-99 Phantom`.
  5. **M-05 · IRON CONVOY (Desert Sunset — 385m, 5 Ammo, -11.0 m/s wind, 60s timer):** Fire the `AT-4 PHANTOM LAUNCHER` at the center VIP armored truck before the convoy escapes.
- **Weapon Progression & Persistent Save (`SaveManager.gd`)**:
  - Progress, high scores, star ratings (1–3 stars), first-shot clears (`Ghost Protocol`), and settings persist to `user://deadshot_save.cfg`.
- **Audio & Shaders (`AudioManager.gd`, `assets/`)**:
  - Pooled WAV SFX + looping environment ambience (`ambience_alpine`, `desert`, `forest`, `night`, `summit`), WebGL/Safari first-pointer audio unlock, slow-mo `AudioEffectPitchShift`, and custom `thermal_scope.gdshader` + `ui_glass.gdshader`.

## Technologies Used

- **Engine:** Godot Engine **4.7** (`4.7.2`, `config_version=5`, `GL Compatibility` / WebGL2)
- **Language:** GDScript & GLSL (`gdshader`)
- **Export Target:** Single-threaded HTML5/Web (`export_presets.cfg`, `variant/thread_support=false`)

## Project Structure

```text
gunshot/
├── .gitignore
├── README.md
├── README_ITCH_EXPORT.md        # itch.io HTML5 export & submission notes
├── export_presets.cfg           # Godot Web export preset (single-threaded HTML5)
├── icon.svg                     # Application icon
├── icon.svg.import
├── project.godot                # Godot 4.7 project configuration & autoloads
├── assets/
│   ├── audio/                   # Synthesized WAV SFX & looping ambience + .import files
│   └── shaders/                 # thermal_scope.gdshader & ui_glass.gdshader
├── autoload/
│   ├── AudioManager.gd          # Pooled audio, ambience, slow-mo pitch shift
│   ├── GameManager.gd           # Global GameState machine, scoring, time_scale
│   └── SaveManager.gd           # ConfigFile persistence (user://deadshot_save.cfg)
├── docs/
│   └── superpowers/plans/       # Development phase design/polish plans
├── itch_submission/
│   ├── cover_630x500.png
│   └── screenshots/             # itch.io store screenshots (01..05)
├── scenes/
│   └── main/
│       └── Main.tscn            # Main entry scene
├── screenshots/                 # Gameplay & UI comparison screenshots
└── scripts/
    ├── BulletSimulation.gd      # Ballistics, vapor trail, bullet-cam
    ├── LowPolyBuilder.gd        # Procedural low-poly 3D models & materials
    ├── Main.gd                  # Root controller, UI screens & input routing
    ├── MissionData.gd           # Mission & weapon catalog (M-01 to M-05)
    ├── MissionSceneBase.gd      # Procedural 3D mission dioramas
    ├── ScopeOverlay.gd          # Reticle, windage, breath & stability HUD
    ├── SniperController.gd      # Hold-to-zoom, drag-to-aim, release-to-fire rig
    ├── TacticalUI.gd            # Custom CanvasItem tactical UI components
    └── TargetUnit.gd            # Target/civilian hitboxes, patrol & beacons
```

## Requirements

- **Godot Engine 4.7** (tested with Godot 4.7.2, GL Compatibility renderer)

## How to Open & Run in Godot

1. Launch **Godot 4.7** (`4.7.2`).
2. Click **Import** and select `project.godot` inside this folder.
3. Wait for Godot to import WAV/SVG assets into `.godot/`.
4. Press **Play (`F5`)** to run `res://scenes/main/Main.tscn` in the `480×720` preview window (`720×1080` stretch viewport).

*(See `README_ITCH_EXPORT.md` for HTML5 / WebGL2 export settings.)*

## Controls & Gameplay Instructions

- **Hold (Touch / Left Mouse / `SPACE`):** Zoom into scope and steady breathing.
- **Drag (Touch / Mouse while holding):** Aim reticle; account for crosswind (`m/s`) and bullet drop at range.
- **Quick Tap (`< 0.18s`):** Cancel zoom without firing.
- **Release (`>= 0.18s`):** Fire shot.
- **Pause (`ESC` or UI Pause button):** Pause during gameplay.

## Screenshots

Gameplay and store screenshots are located in:
- `screenshots/` (`01_menu.png` through `04_mission_action.png` and `screenshots/ui_compare/`)
- `itch_submission/` (`cover_630x500.png` and `itch_submission/screenshots/`)

## Future Improvements

- Add touch-button alternative or keyboard aiming fine-adjustment for desktop accessibility.
- Extract UI styles and mission definitions into Godot `.tres` resource files for easier editor tweaking.
- Add endless/custom wind range mode after clearing Operation 05.

## Author

- **Abdul Rehman** (`Rehman1056`) — Slapjam #3 entry (`DEADSHOT — ONE PERFECT BULLET`)
