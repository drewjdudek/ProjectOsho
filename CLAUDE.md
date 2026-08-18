# ProjectOsho

## What this is
First commercial game project. Target price: **$19.99**.

## Status
Project just starting.

## Decisions log
- 2026-08-18: Project kicked off. Price point set at $19.99.
- 2026-08-18: Engine chosen: Godot 4 (GDScript). Reason: native gamepad + mouse/keyboard input, real isometric 3D camera support, and an actual (if smaller) console porting path for Xbox later — unlike a browser engine (e.g. Babylon.js), which would need a full rewrite to ship on console.
- 2026-08-18: Core mechanic scoped as a command/order system, not literal character-swap possession: the player stays in control of their own character and issues orders (build camp, steal, work a job) to a targeted/selected townsfolk NPC, who executes them autonomously. Townsfolk selection works via mouse raycast (pointer) or nearest-in-range (gamepad, no mouse available).
- 2026-08-18: Built the first playable vertical slice of the recruitment loop from `docs/design/recruitment-loop-spec.md`: procedural pixel-face sprites for townsfolk (god icon for the player), a campfire camp next to a procedurally generated 40-person/15-building town, two dumpsters with collectible apples feeding a simple food inventory, a trust-gated action menu (Talk/Give/Preach/Invite), a live stats side panel, true possession of Converted cult members (with auto-return-to-camp on release), locked-out/cult-member head icons, and steal-triggered jail (an individual member risk, distinct from the global Suspicion/cops-called loss condition). All visuals and NPCs are constructed procedurally in code rather than hand-authored scenes, since population/building counts are meant to be tunable per the spec.

## Open questions
- Platform target(s) not yet chosen (Xbox is the aspiration; PC first for prototyping)
- Genre/scope not yet defined beyond core loop: player commands townsfolk to build a camp, steal, and work jobs for income

## Working agreements
- Keep this file updated with major decisions as we make them.
- Use dated entries in the decisions log rather than editing history away.
