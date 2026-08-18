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
defaults for prototyping, not final balance — flagged in Open Questions.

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

### 2.1 Trust score & tiers

Each townsfolk NPC has a private `trust: int` (0–100) toward the player,
starting at 0 for anyone not yet met.

| Tier | Trust range | Unlocks |
|---|---|---|
| Stranger | 0–19 | Talk Normal only |
| Acquaintance | 20–44 | + Give Food/Item, Small Talk favors |
| Friend | 45–69 | + Preach (low risk) |
| Confidant | 70–89 | + Preach (deeper), Invite to Camp becomes available |
| Devoted | 90–100 | Fully convertible — see §2.4 |

Trust only moves through **actions** below; it does not passively grow from
proximity or time.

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

**Action definitions:**
- **Talk Normal** — free, no cooldown, always available, small flat trust
  gain (diminishing per NPC per day to prevent grinding).
- **Give Food / Item** — consumes a resource the player is carrying; solid
  trust gain, no risk.
- **Preach** — the only action that can build large trust *or* backfire. Its
  outcome is a check (§2.3), not a guaranteed gain.
- **Invite to Camp** — only offered once trust ≥ 90; starts the conversion
  timer (§2.4) rather than instantly converting.

### 2.3 Preach mechanic & backfire

Preaching is the accelerant: it's the fastest way to raise trust toward
conversion, but each attempt carries a rejection risk that rises with a
per-NPC **preach fatigue** counter (increments every preach attempt,
independent of outcome) and falls slowly over time if the player leaves the
NPC alone.

- **Receptive outcome** (trust is high relative to fatigue): large trust
  gain, fatigue ticks up.
- **Rejected outcome** (fatigue outpaced trust — i.e. preached too much too
  early): NPC becomes **Locked Out**.

**Locked Out** NPC:
- Refuses all further interaction from the player permanently (or for a
  long cooldown — TBD, see Open Questions).
- Immediately **spreads word**: nearby/associated NPCs (e.g. same
  household, workplace, friend group — needs a relationship graph, even a
  minimal one) get a trust *ceiling* imposed and/or a flat trust penalty,
  representing "so-and-so warned me about you."
- Adds to the **Town Suspicion** meter (§2.5).

This creates the core risk/reward: preaching early to snowball trust fast is
tempting but dangerous, especially against NPCs the player hasn't warmed up
with Talk/Give first.

### 2.4 Conversion (becoming controllable)

Conversion is **not instant** on invite — it's the "takes a while to get
brainwashed" requirement from the pitch.

1. Invite to Camp succeeds (trust ≥ 90) → NPC enters **Converting** state
   with a timer (default: a few in-game days).
2. During Converting, the NPC still appears/behaves as a normal townsfolk
   (not yet orderable) but is flagged so the player can track progress.
3. On timer completion → NPC becomes **Converted**: now selectable for the
   existing order system (Build Camp / Steal / Work Job from
   `scripts/Townsfolk.gd`'s `Order` enum) exactly like the current
   prototype's mind-control flow.
4. Converted NPCs no longer need trust-gated interactions — they're fully
   under control, same as the current build.

*(Open question: can a Converting NPC be interrupted/lost — e.g. if town
suspicion spikes during the window? See Open Questions.)*

### 2.5 Town Suspicion (heat) meter

A single global meter (0–100) representing how "the town" feels about the
player.

**Increases from:**
- A Locked Out NPC spreading word (largest single source).
- Being witnessed doing something risky (sloppy dumpster diving, a
  Converted NPC's Steal order failing/being seen — stealing currently has no
  fail state in the prototype and would need one for this to matter).

**Effects at thresholds** (defaults, tune later):
- 0–39 (Calm): no effect.
- 40–69 (Wary): NPC trust gain from all actions reduced (town is on guard);
  Talk Normal less effective.
- 70–89 (Alarmed): new NPCs start with a trust ceiling; existing
  Acquaintance+ NPCs may randomly refuse Preach.
- 90–100 (Cops Called): **Game Over** — lose condition triggers.

**Decay:** suspicion should very slowly decay over time if the player stops
causing incidents, so a single early mistake isn't a permanent death
sentence — exact rate TBD.

### 2.6 Loss condition

At Suspicion = 100 ("enough of them decide you're creepy"), the police are
called → game ends. This is the only lose condition scoped so far; combat/
chase/escape is explicitly out of scope for this pass.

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
  `preach_fatigue: float`, `locked_out: bool`, `conversion_state` (`None /
  Converting / Converted`), `conversion_timer: float`.

---

## 4. Open Questions

- Exact numeric tuning (trust deltas, fatigue decay rate, suspicion decay
  rate, conversion timer length) — needs playtesting, not guessing.
- Does a Locked Out NPC ever recover, or is it permanent for that NPC?
- Minimal relationship graph for "spreads word to who" — random nearby NPCs,
  a defined household/friend list, or just "everyone in town gets a flat
  penalty" for simplicity in v1?
- Can Suspicion spiking during a Converting NPC's timer cancel/interrupt the
  conversion?
- Does Stealing need its own witness/fail chance now that Suspicion exists,
  or does Suspicion only come from the Preach/Locked-Out path for v1?
- Any positive way to lower Suspicion actively (vs. only passive decay)?
