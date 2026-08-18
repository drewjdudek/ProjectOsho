# ProjectOsho

## What this is
First commercial game project. Target price: **$19.99**.

## Status
Project just starting.

## Decisions log
- 2026-08-18: Project kicked off. Price point set at $19.99.
- 2026-08-18: Engine chosen: Godot 4 (GDScript). Reason: native gamepad + mouse/keyboard input, real isometric 3D camera support, and an actual (if smaller) console porting path for Xbox later — unlike a browser engine (e.g. Babylon.js), which would need a full rewrite to ship on console.
- 2026-08-18: Core mechanic scoped as a command/order system, not literal character-swap possession: the player stays in control of their own character and issues orders (build camp, steal, work a job) to a targeted/selected townsfolk NPC, who executes them autonomously. Townsfolk selection works via mouse raycast (pointer) or nearest-in-range (gamepad, no mouse available).

## Open questions
- Platform target(s) not yet chosen (Xbox is the aspiration; PC first for prototyping)
- Genre/scope not yet defined beyond core loop: player commands townsfolk to build a camp, steal, and work jobs for income

## Working agreements
- Keep this file updated with major decisions as we make them.
- Use dated entries in the decisions log rather than editing history away.
