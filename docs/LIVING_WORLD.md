# GBG Living World System

## NPC behaviour
- NPCBrain is a lightweight CharacterBody3D state machine: IDLE → ALERT → FLEE → HIDE → RECOVER.
- A nearby threat source triggers an alert; the NPC chooses a point away from it, moves there, waits, then returns home.
- The prototype uses direct steering and is intended for a small graybox test. For authored maps, replace steering with NavigationAgent3D and baked navigation regions.
- NPCs are generic sandbox actors; no real-world tactical behaviour is modelled.

## Character condition
- CharacterCondition exposes abstract NORMAL, UNSTEADY, STUNNED, DOWNED, CRAWL and RECOVERING states.
- Mobility is a gameplay scalar for animation/speed blending, not an anatomical injury model.
- Feedback should remain non-graphic: brief color flash, simple status icon, dust/impact particles and short camera/audio cues.

## Performance
- Keep NPC counts low until profiling; update distant NPC decisions less often.
- Use shared materials and meshes; avoid per-frame allocations.
- Use NavigationServer pathfinding only after navigation regions are baked.
- Cap particles and impact marks; pool repeated effects.
- Test NPC recovery when the threat disappears or is removed.

## Current limitations
The NPC prototype has no authored cover objects, perception occlusion, animation controller or baked navigation mesh. Flee destinations are simple steering targets and may need NavigationAgent3D on complex maps.
