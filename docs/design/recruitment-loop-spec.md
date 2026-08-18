# Recruitment Loop — Feature & User-Flow Spec

## Context

The player character hitchhikes into a small, generic desert town outside Los
Angeles with nothing. They must survive on their own first (shelter, food),
then start working townsfolk through a trust-based social decision tree —
talking to them, doing them favors, and preaching — until enough trust is
built to invite them back to camp. Once "converted," a townsfolk NPC becomes
controllable and can be ordered to dumpster dive, steal, or work a job for
the player's benefit (this control/order layer already exists in the
prototype — see `scripts/Townsfolk.gd`).

This is a sneaky, social-manipulation heist loop, not a combat game. The
core tension is: preaching too hard, too early, without enough trust burns
the relationship — and burned NPCs talk, which raises town-wide suspicion
and can end the game if it goes too far.

This spec covers two loops that plug into each other:
1. **Player survival loop** (self-sufficiency before you have any followers)
2. **Trust/recruitment loop** (the decision tree that turns a stranger into
   a controllable townsfolk, and the failure path if it goes wrong)

Numeric values below (trust thresholds, suspicion gain, timers) are starting
defaults for prototyping, not final balance — see Tuning Notes (§4).

---

## 1. Player Survival Loop

Before recruiting anyone, the player has their own needs. This loop should
be simple and mostly just create pressure to go interact with the town.

**Needs (decay over time):**
- **Hunger** — drained by time; refilled by dumpster diving or food found/given.
- **Shelter** — not a decaying meter, more a state: `Homeless → Rough Camp →
  Built Camp`. Determines whether the player has a base to invite NPCs back
  to at all, and may reduce a rest/fatigue penalty once built.

**Player actions:**
- **Dumpster Dive** (at marked dumpster/trash spots in town) — random small
  food yield, some risk of being seen (minor suspicion) if done carelessly
  near witnesses.
- **Build/Improve Shelter** — requires materials (scavenged or stolen later),
  progresses `Homeless → Rough Camp → Built Camp`.
- **Rest** — recovers fatigue at camp.

Once a camp exists, this loop mostly hands off to converted townsfolk (they
dumpster dive/steal on the player's behalf), so player survival matters most
in the early game.

---

## 2. Trust & Recruitment Loop

### 2.0 Town population & demographics

The town is a **finite, closed population** — not infinite/respawning
NPCs. For the first prototype, seed values are fixed at **40 townsfolk
across 15 buildings**; the generation system should be built
procedural/data-driven from the start so these numbers become tunable
parameters rather than hardcoded content later.

**Per-NPC attributes (generated):**
- `house_id` — the building they're assigned to (homeless/street kids have
  none — see below).
- `age` — one of `Child` (0–12), `Teen` (13–17), `Adult` (18–64), `Elder`
  (65+). Homeless/street kids are drawn from `Child`/`Teen`/young `Adult`;
  guarded and moderate housed NPCs are drawn from `Adult`/`Elder`.
- `relationship_status` — one of `Single`, `Dating`, `Married`, `Divorced`,
  `Widowed`. Drives household pairing (a `Married`/`Dating` pair shares a
  `house_id`) and is who gets told first if this NPC is Locked Out (§2.3).
- `category` — see demographic split below.
- `baseline_trust` — the trust value they start at when the player first
  meets them (§2.1).
- `need_factor` — 0–100, how desperate/receptive they are; higher need
  makes Give Food/kindness actions land harder and makes them generally
  easier to recruit.

**Demographic split:**

| Category | % of population | Baseline trust | Need factor |
|---|---|---|---|
| Homeless / street kids | 8% | 90–100% | 90–100% |
| Housed adults — guarded | 80% of housed adults (≈73.6% of total) | 0–25% | 0–25% |
| Housed adults — moderate | remaining 20% of housed adults (≈18.4% of total) | 25–55% | 25–55% |

At 40 total population: ≈3 homeless/street kids, ≈30 guarded housed adults,
≈7 moderate housed adults. Homeless/street kids have no `house_id` and no
`relationship_status` pairing (they're on their own). Housed adults are
distributed across the 15 buildings (households of 1–4, built by pairing up
`Married`/`Dating` NPCs into shared houses first, then filling remaining
houses with `Single`/`Widowed`/`Divorced` NPCs solo or as roommates).

`house_id` and `relationship_status` double as the **relationship graph**
for the Locked Out "spreads word" mechanic (§2.3) — when an NPC locks the
player out, the people who hear about it first are their housemates and
their partner (if any), rather than a random town-wide broadcast.

### 2.1 Trust score & tiers

Each townsfolk NPC has a private `trust: int` (0–100) toward the player.
On first meeting, `trust` is initialized to that NPC's `baseline_trust`
(§2.0) — not 0. A homeless NPC you've never spoken to may already be near
Devoted; a guarded housed adult starts near Stranger.

**How trust moves after that:**
- **Gains are permanent.** Trust earned from kindness (Talk, Give Food,
  successful Preach) never decays — it's a ratchet upward.
- **Losses recover toward baseline over time.** A setback (e.g. a rejected
  Preach attempt that wasn't severe enough to trigger a permanent Lock Out —
  see §2.3) drops `trust` below its current level, but it drifts back up
  `+3`/in-game day toward `baseline_trust` over time if the player leaves
  them alone ("time lets them forget you"). It never drifts below
  `baseline_trust`, and it never erodes gains that are still above
  `baseline_trust`.
- Humans can always still be won over with enough kindness and time — there
  is no hard floor that makes an NPC permanently unrecruitable *except*
  Locked Out (§2.3), which is the one truly permanent state.

| Tier | Trust range | Unlocks |
|---|---|---|
| Stranger | 0–19 | Talk Normal only |
| Acquaintance | 20–44 | + Give Food/Item, Small Talk favors |
| Friend | 45–69 | + Preach (low risk) |
| Confidant | 70–89 | + Preach (deeper), Invite to Camp becomes available |
| Devoted | 90–100 | Fully convertible — see §2.4 |

Trust only moves through **actions** and the recovery drift above; it does
not passively grow from proximity or time.

### 2.2 Decision tree (per selected townsfolk)

Reuses the existing targeting/selection system (mouse raycast or
nearest-in-range on gamepad, already in `scripts/Player.gd`). Selecting an
NPC opens an action menu; available options are gated by current trust tier.

```mermaid
flowchart TD
    Select["Select Townsfolk"] --> Menu{"Action Menu\n(options gated by trust tier)"}

    Menu --> Talk["Talk Normal\n(always available)"]
    Menu --> Give["Give Food / Item\n(Acquaintance+)"]
    Menu --> Preach["Preach\n(Friend+)"]
    Menu --> Invite["Invite to Camp\n(Confidant+)"]

    Talk --> TrustUp1["+ small trust"]
    Give --> TrustUp2["+ medium trust\n(consumes item)"]

    Preach --> Check{"Preach Check:\ntrust vs. preach fatigue"}
    Check -->|"Receptive"| TrustUp3["+ large trust\n+ progress toward\nBrainwashed state"]
    Check -->|"Rejected"| LockOut["NPC Locked Out\n(see 2.3)"]

    Invite --> InviteCheck{"Trust >= 90?"}
    InviteCheck -->|Yes| Convert["Begin Conversion Timer\n(see 2.4)"]
    InviteCheck -->|No| InviteDecline["Declines\n(no penalty)"]
```

**Action definitions & default numbers:**
- **Talk Normal** — free, no cooldown, always available. `+2` trust, scaled
  up by `need_factor` (higher-need NPCs warm up faster from small talk).
  First use per NPC per in-game day only — repeats that day give `+0`, to
  stop grinding.
- **Give Food / Item** — consumes a resource the player is carrying. `+8`
  trust, also scaled by `need_factor`.
- **Preach** — the only action that can build large trust *or* backfire. Its
  outcome is a check (§2.3), not a guaranteed gain. Receptive: `+20` trust.
  Rejected: `-15` trust and a fatigue increment (see §2.3).
- **Invite to Camp** — only offered once trust ≥ 90; starts the conversion
  timer (§2.4) rather than instantly converting.

### 2.3 Preach mechanic & backfire

Preaching is the accelerant: it's the fastest way to raise trust toward
conversion, but each attempt carries a rejection risk that rises with a
per-NPC **preach fatigue** counter (0–100; `+25` per preach attempt,
independent of outcome; decays `-5`/in-game day if the player leaves the
NPC alone).

- **Receptive outcome**: triggered when `trust >= fatigue`. `+20` trust
  (§2.2), fatigue still ticks up `+25`.
- **Rejected outcome**: triggered when `trust < fatigue`. `-15` trust; if
  this rejection brings `fatigue` to its max (100), the NPC becomes
  **Locked Out** instead of just losing trust — three rejections in a row
  with no recovery time between them is enough to max fatigue out and burn
  the relationship for good.

**Locked Out** NPC:
- **Permanent.** Once an NPC "realizes you're not special," that's it —
  this is the one trust state that time and kindness cannot undo. They
  refuse all further interaction from the player, forever.
- Immediately **spreads word** to their housemates (`house_id`) and partner
  (`relationship_status`) first (§2.0) — those NPCs get a trust *ceiling*
  imposed and/or a flat trust penalty, representing "so-and-so warned me
  about you." (Wider town-level spread beyond that immediate circle is
  covered by the Suspicion meter below, not by directly touching every
  NPC's trust.)
- Adds to the **Town Suspicion** meter (§2.5).

This creates the core risk/reward: preaching early to snowball trust fast is
tempting but dangerous, especially against NPCs the player hasn't warmed up
with Talk/Give first. And because Locked Out is permanent in a **finite
population** (§2.0), burning a relationship doesn't just cost that one NPC —
it permanently shrinks the pool of people the player can ever recruit for
the rest of the playthrough.

### 2.4 Conversion (becoming controllable)

Conversion is **not instant** on invite — it's the "takes a while to get
brainwashed" requirement from the pitch.

1. Invite to Camp succeeds (trust ≥ 90) → NPC enters **Converting** state
   with a 3 in-game day timer.
2. During Converting, the NPC still appears/behaves as a normal townsfolk
   (not yet orderable) but is flagged so the player can track progress.
3. If Town Suspicion (§2.5) is Alarmed (70+) at any point during Converting,
   the timer **pauses** (doesn't reset or cancel) until Suspicion drops back
   below 70 — a spooked town makes an NPC hesitate to fully commit, but
   doesn't undo progress already made.
4. On timer completion → NPC becomes **Converted**: now selectable for the
   existing order system (Build Camp / Steal / Work Job from
   `scripts/Townsfolk.gd`'s `Order` enum) exactly like the current
   prototype's mind-control flow.
5. Converted NPCs no longer need trust-gated interactions — they're fully
   under control, same as the current build.

### 2.5 Town Suspicion (heat) meter

A single global meter (0–100) representing how "the town" feels about the
player.

**Increases from:**
- A Locked Out NPC spreading word: `+15` (largest single source).
- Sloppy Dumpster Diving witnessed: `+2`.
- A Converted NPC's **Steal** order: each Steal attempt now rolls a witness
  chance (`10%` base, `+1%` per point of current Suspicion above 40, so it
  gets riskier as the town gets more alert). On a witness, the Steal still
  pays out, but adds `+8` Suspicion instead of nothing. This gives Steal a
  real cost that Build Camp/Work Job don't have, matching its "risky" theme.

**Effects at thresholds:**
- 0–39 (Calm): no effect.
- 40–69 (Wary): all trust gains from player actions reduced `25%` (town is
  on guard); Steal witness chance starts climbing (see above).
- 70–89 (Alarmed): new NPCs start with a trust *ceiling* of 50 regardless of
  `baseline_trust`; Converting NPCs pause (§2.4); existing Acquaintance+
  NPCs have a `15%` chance per Preach attempt to auto-Reject regardless of
  the normal trust/fatigue check.
- 90–100 (Cops Called): **Game Over** — lose condition triggers.

**Decay:** `-1`/in-game day passively if no incidents occur, so a single
early mistake isn't a permanent death sentence.

**Active mitigation — Lay Low:** a player action (available anytime, no
cost besides time) that spends one full in-game day doing nothing risky, in
exchange for `-5` Suspicion instead of the passive `-1` — a deliberate
"cool off" button for when the player has pushed their luck.

### 2.6 Loss condition

At Suspicion = 100 ("enough of them decide you're creepy"), the police are
called → game ends. This is the only lose condition scoped so far; combat/
chase/escape is explicitly out of scope for this pass.

### 2.7 Recruitable pool UI

Because the population is finite (§2.0) and Locked Out is permanent, the
game should surface **"X / 40 townsfolk still recruitable"** somewhere in
the always-on UI (next to the Gold counter from the existing prototype's
`GoldLabel.gd`), counting everyone not currently Locked Out. It's a quiet
pressure gauge — the player should be able to see, at a glance, whether a
bad run is genuinely running the town out of people.

---

## 3. How this plugs into the existing prototype

- Targeting/selection (`Player.gd`) stays as-is — it's the entry point into
  the action menu described in §2.2.
- The `Townsfolk.gd` `Order` enum (`BUILD_CAMP`, `STEAL`, `WORK_JOB`) becomes
  reachable only *after* an NPC reaches Converted (§2.4) — currently it's
  reachable from any selected NPC with no gating, which this spec replaces.
- `GameState.gd` needs new global state: `suspicion: int` alongside the
  existing `gold: int`.
- Each `Townsfolk` instance needs new per-NPC state: `trust: int`,
  `baseline_trust: int`, `need_factor: int`, `house_id`, `age`,
  `relationship_status`, `category`, `preach_fatigue: float`,
  `locked_out: bool` (permanent once true), `conversion_state` (`None /
  Converting / Converted`), `conversion_timer: float`.
- A **town/population generator** is a new system: seeds 40 NPCs across 15
  buildings for the prototype (§2.0), assigning category, house, age,
  relationship status, and baseline trust/need per NPC. Should be
  data-driven/procedural from the start even though v1 uses fixed counts.

---

## 4. Tuning Notes

All numeric values throughout this spec (trust deltas, fatigue rates,
Suspicion thresholds/costs, conversion timer length, demographic bands) are
now filled in with concrete starting defaults rather than left as gaps, so
implementation isn't blocked on further design decisions. Treat every
number here as a named constant to expose for easy tuning (e.g. in
`GameState.gd` or a dedicated `BalanceConfig.gd`), not a hardcoded literal —
actual balance will need playtesting to confirm, but that's expected
iteration, not an open design question.
