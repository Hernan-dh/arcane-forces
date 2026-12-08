# Reusing combat

- Instance `combatant.tscn` as a child of a physics body. Set its team, maximum health, and optional protection effect after a hit. Put the body on a layer included by the attacking ability. Listen to `health_changed`, `hit_received`, or `defeated` for presentation and respawn behavior.
- Call `receive_damage()` with a source team and impact origin. A neutral source can damage any team. Call `heal()` to restore a living target, or `reset()` to restore full health and remove temporary effects on respawn.
- Instance `frost_bolt.tscn` or make a scene with `projectile.gd` as its root. Add it to the world before calling `launch()`. Damage, collision layers, speed, lifetime, and the effect on hit are inspector properties.
- Attach `area_damage.gd` to a Node3D and call `strike()` in a physics step. Its target and cover masks determine which bodies are hit and which surfaces block the effect.
- Create a resource using `status_effect.gd` to define a duration, movement multiplier, or damage protection. Applying the same key refreshes its timer. Different movement modifiers multiply, and hosts can read the combined multiplier from their combatant's effects component.

The sanctum uses these components for spell damage, healing, crowd control, and the ward that briefly protects the mage after a hit.

The mage's `ManaPool` controls capacity, regeneration rate, and the delay after spending mana. Spell costs, cast times, cooldowns, and payloads are defined in [spell resources](../spells/README.md). The HUD uses the same availability check as casting.

Enemy scenes live in `scenes/enemies/`. Instance one directly under `Combat` in the main scene to join the encounter. Each enemy uses the shared movement and combatant components, with its own attack script and inspector settings.
