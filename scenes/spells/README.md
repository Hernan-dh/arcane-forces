# Adding spells

Create a resource using `spell_definition.gd`. Give it a unique ID, school, description, mana cost, wind-up, cooldown, and a list of effects. Add it to the `AbilityLoadout` library under `Combat`. The spellbook groups available spells by school. Add its ID to `default_slots` only if it should begin equipped.

- **Targeted** locks the combatant under the pointer and rechecks range and cover on release.
- **Directional** locks the aim heading. Enable `aim_at_cursor_point` to use the depth of the surface under the pointer, or the launch plane when aiming into open air. The projectile scene controls speed, lifetime, collision, and impact effects.
- **Area** can follow the caster or lock onto a ground surface under the pointer.
- **Self** passes the caster as the target, as Mend does.
- **Channeled** is a timing option for any aim mode. Set a positive channel duration and tick interval. The channel pays the spell cost at release and on each subsequent tick before the duration ends.

Standard effects launch projectiles, apply direct damage or healing, or strike an area. To add a payload, derive a resource from `spell_effect.gd` and implement `apply(cast)`. It receives the resolved source, target, center, direction, radius, projectile parent, and visual parent.

Projectile effects default to `staff_crystal`. Set their `attachment` to another marker ID to change the launch point. The mage also exposes `free_hand`, `staff_grip`, and `chest`. Register new markers on the rig's `CastingAttachments` node. An empty or missing ID uses the actor's hit center.

Custom effects can use `cast.attachment(id)` to get a marker for a glow, particle emitter, or other visual that follows the rig. Use `cast.direction_from(marker.global_position)` to aim a moving effect from that marker at the resolved aim point.

Spells pay mana when their payload fires. A blocked or interrupted wind-up is free. Normal spells start cooldown when they fire. A channel starts cooldown when it ends after firing at least once. Channel keys must be held, and the caster can interrupt a wind-up or channel when hit.

Open the spellbook with `B`. Select a spell and assign it to `1`, `Space`, `Q`, `F`, or `C` using the slot buttons. Moving an equipped spell swaps it with the destination spell. The × button clears a slot, and loadout changes are saved locally. Channeled spells use the hold key of their current slot.

Arcane Shot is the fixed basic attack on left click. It fires immediately, uses no mana, and shares the spell system's cooldown and impact handling.
