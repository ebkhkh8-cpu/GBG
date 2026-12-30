# GBG Living World System

## NPC behaviour
- NPCBrain uses IDLE, ALERT, FLEE, HIDE and RECOVER states.
- NavigationAgent3D follows a simple authored test-yard navigation polygon.
- NPCs select a nearby cover marker, move there, pause, then return to their starting positions.
- hear_noise(position, radius) lets gameplay systems notify NPCs of a sound stimulus.
- Procedural mannequin animation provides a simple walk/run cycle and alert motion.

## Cover and navigation
- CoverManager creates four graybox cover props and their associated group markers.
- The prototype navigation polygon covers the central test yard. Complex maps should use baked navigation meshes and navigation obstacles.
- NPCs are generic sandbox actors; this is not a real-world tactical simulation.

## Character condition
- CharacterCondition exposes abstract NORMAL, UNSTEADY, STUNNED, DOWNED, CRAWL and RECOVERING states.
- Mobility is a gameplay scalar for animation/speed blending, not an anatomical injury model.
- Feedback remains non-graphic: color flashes, status icons, dust particles and brief audio cues.

## Performance
- Share meshes/materials between NPCs in production.
- Reduce decision frequency for distant NPCs and cap active navigation agents.
- Pool particles and impact marks; cap their lifetime and density.
- Profile physics and navigation on target hardware.

## Current limitations
The demo uses a flat navigation polygon and simple cover markers. It has no occlusion-aware perception, animation rig, voice acting or full sound-event manager. Sound stimuli are exposed through a method and can be wired to the audio/event system.
