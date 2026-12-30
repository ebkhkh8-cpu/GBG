# GBG vehicle sandbox

## Vehicles
- Zhiguli: procedural low-poly sedan with body panels, windows, bumpers, lights, wheels and an animated driver-side door.
- Pitbike: procedural dirt bike with frame, seat, fork/handlebar, wheels and headlamp.
- Both use arcade CharacterBody3D movement, throttle/brake/steer controls, wheel rotation and visible drift lean.
- apply_visual_damage() applies capped stylized body deformation and paint darkening. It is not a realistic crash or structural-failure simulation.

## Controls
- R: enter a nearby unlocked vehicle.
- W/S: accelerate/brake.
- A/D: steer.
- G: open/close car door.
- F: exit vehicle.
- RCV4 controls remain E/Q and mouse buttons.

## NPC interaction
- Fleeing NPCs can search for nearby vehicles.
- An unlocked vehicle accepts the NPC and begins a simple escape drive.
- A locked vehicle triggers repeated handle attempts; after several attempts the handle disappears as a visual prop, while the door remains locked.
- The NPC remains in a frightened waiting state beside the vehicle.

## Prototype limits
Vehicle meshes are generated from primitive geometry and are stylized graybox assets, not production-quality detailed models. Driving has arcade steering rather than suspension, tire friction or wheel-collider simulation. Door animation is currently implemented on the sedan; the pitbike has no doors. No Godot editor/build validation has been run yet.
