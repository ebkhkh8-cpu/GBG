# GBG

A physics-driven 3D sandbox prototype built with Godot 4.4+ and GDScript.

## Prototype scope
- Procedural test arena and map metadata loader.
- Rigid-body ragdoll prototype with bounded joint drives and state transitions.
- RCV4 sandbox tool: grab, toss, freeze, delete, spawn.
- Data-driven arcade equipment catalog (23 fictionalized entries).
- Stylized impact particles and bounded surface marks.

This repository is a gameplay prototype, not a finished GoreBox/GB27 clone. Character art, animation, audio, authored levels, and platform-specific QA remain production tasks. Combat values are abstract arcade tuning values; no real-world weapon simulation is intended.

## Run
1. Install Godot 4.4 or newer (Forward+ renderer recommended for desktop).
2. Import `project.godot` in Godot Project Manager.
3. Open `scenes/main.tscn` and press F6/F5.

## Controls (prototype)
- WASD: move; mouse: look
- E: cycle RCV4 mode
- Left mouse: use current RCV4 mode
- 1–3: quick spawn presets

## Architecture
See `docs/ARCHITECTURE.md` for the vertical-slice notes and roadmap.
