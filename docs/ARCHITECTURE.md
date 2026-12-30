# GBG architecture and delivery plan

## Vertical slice included
- main.tscn starts the prototype and wires input, a test camera, light, HUD, map manager and RCV4.
- GoreDoll builds a six-body physics puppet with hinge limits, bounded velocity and a recovery drive.
- RCV4 implements five sandbox modes and three spawn presets.
- WeaponManager reads the 23-entry equipment catalog from JSON.
- BloodFX provides stylized impact marks with a hard object cap.
- MapManager loads map metadata and creates a graybox floor.

## Input
- E: next RCV4 mode
- Q: next spawn preset while in Spawn mode
- Left mouse: activate mode
- Right mouse: release grabbed body
- Esc: quit

## Production architecture
1. Keep simulation and presentation separate. GoreDoll owns body state; animation, VFX and audio subscribe to state/effect signals.
2. Keep all equipment balance data in JSON. Add schema validation and a fallback catalog before shipping.
3. Give each map a scene path, spawn transforms, lighting profile, navigation data and streaming budget.
4. Use object pools for particles and surface marks. Recycle oldest marks and remove them when their owning map unloads.
5. Keep physics at a fixed tick. Tune solver iterations per project after profiling, not by guessing.

## Roadmap
### P0 — Playable graybox
- [x] Godot project and scene bootstrap
- [x] RCV4 interaction loop and spawn presets
- [x] 23-entry data-driven equipment catalog
- [x] Physics puppet prototype and bounded impact response
- [x] Map metadata and stylized mark cap

### P1 — Gameplay completion
- Add first-person movement, mouse-look and interaction prompts.
- Add equipment pickup/inventory, reload state, cooldowns and category-specific arcade effects.
- Add limb hit routing, damage feedback, stun/down/recover state signals and animation blending.
- Add a map-selection screen and per-map lighting profiles.

### P2 — Visual/audio pass
- Replace primitive meshes with original GBG character and prop assets.
- Add shadow-quality presets, color grading, decals, particles, camera shake and slow-motion controls.
- Add accessibility options, key rebinding and HUD scaling.

### P3 — Stability and release
- Add automated scene-load and JSON validation tests.
- Profile on target desktop and Android devices.
- Add save settings, crash logs, build pipelines, licenses and attribution.
- Run QA for physics edge cases, controller support and low-memory devices.

## Physics optimization checklist
- [ ] Fixed physics tick; avoid changing physics transforms from _process.
- [ ] Use a small number of active bodies; sleep distant/idle puppets.
- [ ] Clamp linear/angular velocity and external impulses.
- [ ] Tune solver iterations and joint softness using repeatable stress scenes.
- [ ] Use simple primitive collision shapes for puppet limbs.
- [ ] Avoid dense stacks of mutually constrained bodies.
- [ ] Set collision layers/masks explicitly and disable unnecessary contacts.
- [ ] Test high-mass ratios and simultaneous impacts.
- [ ] Keep recovery drive torque bounded and disable it while stunned/downed.

## Decal/VFX optimization checklist
- [ ] Hard cap surface marks per map and globally.
- [ ] Pool impact particles and reuse materials.
- [ ] Merge or atlas mark materials to reduce draw calls.
- [ ] Fade/remove distant marks and clear marks on map unload.
- [ ] Limit particle lifetime and per-impact emission count.
- [ ] Use low-cost transparent materials; avoid large overlapping transparent quads.
- [ ] Expose mark count, lifetime and particle density in graphics settings.

## Current limitations
This is a code-first prototype scaffold. It has not been run through the Godot editor or a platform build in this environment. It does not yet include finished character models, authored map scenes, player locomotion, a complete inventory/fire loop, save settings or release builds. The equipment values are fictional arcade tuning data, not real-world weapon specifications.