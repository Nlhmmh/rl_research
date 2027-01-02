# Chapter I — Himavanta Forest: Complete Level Design Record

## Expanded terrain preview · Phase 4.3.3

The [route atlas](CHAPTER_1_EXPANSION_PLAN.md#route-atlas) and
[raised tops](CHAPTER_1_EXPANSION_PLAN.md#raised-tops-and-joins) now describe
the separate debug layout `forest_story_expanded_v1`. All 24,953 px, 34 gaps,
five flush joins and 27 raised surfaces retain the planned dimensions.
No jump strength or collision coordinates changed.

| Approach | High route | Return |
|---|---|---|
| C4 / C5 | E1 tree and E2 root | Same bank |
| C9 ruins | E3–E6 over two intact bridge pieces | C10 camp |
| T12 tree | E7–E13 via the −30 crest | T15 |
| T19 | E14 carved stone | T19 |
| D22 dry falls | E15–E19 over the mineral channel | D24 above the y555 basin |
| D29 ravine | E20–E24 above the lower trail | D31 |
| J37 temple | B1–B3 | J37 floor |

Only the ground and marked upper rims catch descending feet. Pillars,
vines, channels, background steps and the canopy are decorative. The nine
save anchors use the [planned positions](CHAPTER_1_EXPANSION_PLAN.md#saves-and-story-order).
They grant no seals or retries. No enemies, traps, dialogue or duel run in
this preview. See [manual starts](README.md#explore-the-expanded-forest--phase-433).

## Original story and classic reference

> **Scope.** This document describes Chapter I exactly as implemented in the
> current working tree: the human **story layout** (`forest_story`, Human
> Play) in full detail, plus the separate **classic layout**
> (`forest_classic`, Watch AI / Python training) for contrast. It is a
> record of observed implementation, not a design proposal. Where a value
> is calculated from constants rather than measured in a running game, it
> is identified as *derived*. Where a figure is an estimate, it is
> identified as an *estimate*. Features that are planned but not present
> in code are labelled **Planned** and are never described as implemented.
>
> **Audited sources (code is the source of truth).**
> `godot-game/scripts/environment.gd`, `forest_hazards.gd`,
> `forest_patrol.gd`, `arcane_bolt.gd`, `story_forest.gd`,
> `checkpoint.gd`, `tay_encounter.gd`, `songbird.gd`, `awakening.gd`,
> `stone_guardian.gd`, `relic_discovery.gd`, `sacred_altar.gd`,
> `relic_acquisition.gd`, `opening_story.gd`, `ending_story.gd`,
> `story_player.gd`, `chapter_intro.gd`, `trial_banner.gd`,
> `dialogue.gd`, `field_guide.gd`, `main.gd`, `forest.gd`,
> `forest_actor.gd`, `hazard_view.gd`, `enemy_view.gd`,
> `impact_feedback_controller.gd`, `bolt_view.gd`, `forest_prop.gd`,
> `controls.gd`, `touch_pad.gd`, `camera_controller.gd`,
> `parallax_controller.gd`, `terrain/terrain_renderer.gd`,
> `forest_atmosphere.gd`, `forest_ambience.gd`, `fx_config.gd`,
> `hero_fx.gd`, `stone_fx.gd`, `foreground.gd`, `audio_mix.gd`,
> `fantasy.gd`, `locales.gd`, `policy.gd`, `catalog.gd`,
> `godot-game/default_bus_layout.tres`, `godot-game/AUDIO.md`,
> `godot-game/project.godot`, `godot-game/scenes/*.tscn`,
> `godot-game/tools/bridge.gd`, `godot-game/tests/game.gd`, and the
> Python package in `ai-training/`. No gameplay code was changed for
> this document, and no long tests or training runs were performed;
> unverified behaviour is listed in [§17](#17-known-issues-and-technical-limitations)
> and [§18](#18-verification-status-and-unverified-areas).

## Table of contents

0. [Conventions](#0-conventions)
1. [Chapter overview](#1-chapter-overview)
2. [Complete level layout](#2-complete-level-layout)
3. [Trial design](#3-trial-design)
4. [Player mechanics](#4-player-mechanics)
5. [Combat system — Arcane Bolt](#5-combat-system--arcane-bolt)
6. [Enemies](#6-enemies)
7. [Traps and hazards](#7-traps-and-hazards)
8. [Checkpoints and progression](#8-checkpoints-and-progression)
9. [Story and cinematic sequences](#9-story-and-cinematic-sequences)
10. [Visual atmosphere](#10-visual-atmosphere)
11. [Audio design](#11-audio-design)
12. [UI/UX design](#12-uiux-design)
13. [Reinforcement learning integration](#13-reinforcement-learning-integration)
14. [Technical architecture](#14-technical-architecture)
15. [Current implementation status](#15-current-implementation-status)
16. [Where to change what](#16-where-to-change-what)
17. [Known issues and technical limitations](#17-known-issues-and-technical-limitations)
18. [Verification status and unverified areas](#18-verification-status-and-unverified-areas)

## 0. Conventions

- Coordinates are **world pixels** in simulator space. The origin is the
  top-left of the *simulator* world, and **y grows downward**. A platform
  entry `[left, right, feetY]` means the walkable surface spans
  `x ∈ [left, right]` **inclusive** at height `feetY`, where `feetY` is
  the player's feet point, not the top of any sprite.
- Platforms are numbered **P01…P17** (1-based, left to right) and also by
  the **0-based code index** (`ground[i]` in `environment.gd`), because
  hazards, patrols and props are keyed by the 0-based index.
- All simulation durations are **fixed ticks at 60 Hz** (`DT = 1/60`),
  regardless of frame rate or presentation speed. Presentation
  animations (dialogue, cinematics, camera) run in real seconds and
  never feed back into simulation.

## 1. Chapter overview

### 1.1 Title, narrative and objectives

**Chapter I — Himavanta Forest** (subtitle: *The Awakening*) is the
opening chapter of *Zawgyi: Quest for the Philosopher's Stone*. Zawgyi, a
Burmese alchemist, follows an ancient manuscript into Himavanta Forest to
find the legendary Philosopher's Stone. The songbird **Tay Yi**, guardian
of the forest, meets him at the entrance, teaches him the **Arcane Bolt**,
and introduces three trials — **Courage**, **Trust** and
**Determination** — each completed by activating a shrine checkpoint.
After the third shrine, Tay Yi bids him farewell, the **Ancient Stone
Guardian** tests his purpose in dialogue, and Zawgyi reaches the sacred
clearing, where the three trial seals release the **Heart of the Forest**,
the first of three sacred relics. An ending cinematic points to
Chapter II — The Sacred River, which does not yet exist as content
("Chapter II — Sacred River: Coming Soon" on the result panel; there is
no navigation to it).

The player's objective is simply to travel from the forest entrance at
the left edge to the sanctuary altar at the right edge, surviving gaps,
thorns, crumbling ledges, falling boulders and eight enemy patrols, and
to witness each story beat. There is no score, collectible count or
optional objective in Human Play; the only player-visible progression
record is the journey-progress percentage and the three trial/shrine
activations.

### 1.2 Story structure

1. **Opening cinematic** — four illustrated shots with narration
   captions (§9.1), played before the forest exists.
2. **Chapter intro card** — chapter title card with a hero walk-in to
   spawn (§9.2).
3. **Opening meeting** — Tay Yi unlocks Arcane Bolt (§9.3).
4. **Three trials**, each introduced by Tay Yi and completed at a shrine
   (§3, §8).
5. **Farewell and Guardian** — final Tay Yi visit, then the Stone
   Guardian dialogue (§9.4, §9.5).
6. **Relic discovery** — seals, Heart flight, relic panel, wisdom
   dialogue (§9.6).
7. **Ending cinematic and result panel** (§9.7).

### 1.3 Dimensions, time and difficulty progression

- **World size:** 11028 × 540 px (right edge = end of P17,
  `STORY_GOAL + 440` in `environment.gd:41`). The simulator `HEIGHT`
  constant is 540 everywhere.
- **Pure-movement floor (derived, printed by the route test):**
  continuous forward movement reaches the simulator goal `x=10588` in
  about 3504 steps, i.e. **58.4 seconds** at 3 px/tick. The integration
  test prints this number but does not assert it (§18). Dialogue,
  cinematics, retries and cautious play determine actual chapter time.
- **Estimated first-run completion time (estimate, not measured):** of
  the order of **6–12 minutes**, including reading all dialogue at
  reading pace, the 26 s opening, the 18 s ending, and a normal number
  of shrine retries. This figure comes from summing beat durations
  (dialogue lines at the 34 characters/second reveal rate plus advance
  pauses) and is not a tested value.
- **Difficulty progression is instructional.** Entrance teaches movement
  and jumping with no hazards. Courage introduces one hazard family at a
  time (thorn, Spirit, Naga) before the first shrine. Trust introduces
  fragile ledges and the optional lookout, then combines fragile ground
  with Spirits. Determination combines boulders, Nagas, Spirits and
  fragile exits, and ends with the widest gap (128 px). The sanctuary
  contains no hazards or enemies at all. Section-by-section reasoning
  is in §3.

### 1.4 `forest_story` versus `forest_classic`

| Aspect | Story (`forest_story`, Human Play) | Classic (`forest_classic`, Watch AI / training) |
|---|---|---|
| World size | **11028 × 540** | **1550 × 540** |
| Spawn (feet) | **(80, 420)** | **(80, 420)** |
| Platforms | 17, heights 345–420 (§2) | 4, all at y=420 (§2.5) |
| Gaps | 16, widths 55–128 px | 3, widths 65/65/75 px |
| Hazards | 2 thorn bushes, 4 fragile ledges, 2 boulders (§7) | None (`hazards == null`) |
| Enemies | 8 patrols (§6) | None |
| Combat | Arcane Bolt after unlock (§5) | No attack anywhere |
| Shrines, dialogue, cinematics | Yes (§8, §9) | None |
| Timer | **Untimed** (`timed = false`) | 1200-step AI timeout |
| Simulator goal | x=10588 (human completion fires earlier, §9.6) | x=1470 |
| HUD progress endpoint | x=10348 (clearing trigger) | x=1470 |
| Motion profile | `forest_story-human-v2` (§4) | Instant velocity, grounded-only jump |
| Policies | Never fed to classic policies | 8-feature contract (§13) |

Both layouts share one deterministic simulator (`environment.gd`); the
constructor selects the layout. `Sim.new()` defaults to classic;
`main.gd` uses `Sim.new(Sim.STORY, Sim.HUMAN_V2)` for Human Play, and
the optional Python combat bridge uses `Sim.new(Sim.STORY)` with the
default (non-human) motion profile (§13.3).

## 2. Complete level layout

### 2.1 Coordinate system and simulation rules

The player is a point at the feet for terrain purposes: landing occurs
only while falling (`vy ≥ 0`) when the feet cross a surface from above
(`old_y ≤ surfY ≤ new_y`) with `x` inside a segment (inclusive), or when
crossing the optional P11 lookout line (§2.4). Fragile segments may
refuse support (§7.2). Hazard and enemy contact instead use a swept
body rectangle (§7, §6.1). Horizontal position is clamped to
`[0, world_width]`. Falling below `y > 590` (540 + 50) is death by
`"Fall"`. Termination priority in the simulator is: grounded goal →
fall/hazard → timeout.

### 2.2 Platform table (story)

Defined as `STORY_GROUND` in `environment.gd`. Terrain art refers to
§10.4. Gap widths and elevation changes are derived from the constants.

| # | Code idx | x range (inclusive) | Feet Y | Width | Gap before (width; elevation) | Art | Notes |
|---:|---:|---|---:|---:|---|---|---|
| P01 | 0 | 0–560 | 420 | 560 | — | 01 | Spawn; safe casting practice |
| P02 | 1 | 615–1000 | 405 | 385 | 55 (420→405, up 15) | 03 | Second practice stretch |
| P03 | 2 | 1068–1620 | 420 | 552 | 68 (405→420, down 15) | 04 | Courage arch/trigger at 1357 |
| P04 | 3 | 1692–2110 | 395 | 418 | 72 (420→395, up 25) | 02 | Small thorn bush at 1900 |
| P05 | 4 | 2188–2550 | 420 | 362 | 78 (395→420, down 25) | 01 | Low Spirit patrol |
| P06 | 5 | 2634–3047 | 390 | 413 | 84 (420→390, up 30) | 03 | Naga patrol |
| P07 | 6 | 3139–3719 | 410 | 580 | 92 (390→410, down 20) | 04 | Shrine 1 at 3319; high Spirit |
| P08 | 7 | 3797–4160 | 366 | 363 | 78 (410→366, up 44) | 02 | First fragile exit (4040–4160) |
| P09 | 8 | 4250–4500 | 394 | 250 | 90 (366→394, down 28) | 03 | Walk-under Spirit |
| P10 | 9 | 4590–5012 | 360 | 422 | 90 (394→360, up 34) | 01 | High Spirit; fragile exit 4892–5012 |
| P11 | 10 | 5106–5418 | 345 | 312 | 94 (360→345, up 15) | 02 | Optional lookout; wide thorn at 5308 |
| P12 | 11 | 5525–6100 | 377 | 575 | 107 (345→377, down 32) | 04 | Shrine 2 at 5705; boulder zone after it |
| P13 | 12 | 6210–6530 | 412 | 320 | 110 (377→412, down 35) | 03 | Naga on solid ground |
| P14 | 13 | 6618–6998 | 370 | 380 | 88 (412→370, up 42) | 02 | Boulder, then fragile exit 6878–6998 |
| P15 | 14 | 7100–7330 | 408 | 230 | 102 (370→408, down 38) | 01 | High Spirit above recovery ground |
| P16 | 15 | 7414–7720 | 360 | 306 | 84 (408→360, up 48) | 03 | Naga, then fragile takeoff 7600–7720 |
| P17 | 16 | 7848–11028 | 405 | 3180 | 128 (360→405, down 45) | 04* | Shrine 3 at 8028; sanctuary; no hazards |

\* P17 is a composite artwork (§10.4); its collision is one continuous
segment. Gaps span 55–128 px. A full-hold jump rises 87.75 px and
returns to takeoff height after 53 ticks (159 px at full speed), so
every mandatory gap is crossable with margin; the route test uses
takeoffs 18–20 px before each lip and requires at least 18 px of
landing margin (`tests/game.gd`).

### 2.3 Layout diagram

The diagram is schematic (horizontal axis compressed; vertical heights
exaggerated). Numbers are world x in pixels.

```text
SPAWN                                                                                              SANCTUARY → ALTAR
x=80                                                                                               x=10806
 │                                                                                                  │
 ▼                                                                                                  ▼
════╦═════╦═══════╦══════╦═════╦══════╦═════════╦═══════╦════╦════════╦═══════╦═════════╦═══════╦════╦══════╦═══════════════════════════════
P01      P02      P03      P04·thorn  P05       P06       P07·SHRINE1        P08·fragile P09     P10·fragile  P11·lookout+thorn P12·SHRINE2    P13       P14·boulder+fragile P15      P16·fragile           P17·SHRINE3
420      405      420      395       420       390       410               366        394     360           345              377               412     370                 408      360                  405
 └─2 gaps─┘└──── Trial of Courage (4 gaps) ────┘└────────────── Trial of Trust (5 gaps) ──────────────┘└────── Trial of Determination (5 gaps) ──────┘└── Heart of the Forest (0 gaps) ──┘
Tay 0 @80            Tay 1 @1357                                                                 Tay 2 @3344 (after S1)                Tay 3 @5715 (after S2)                      Tay 4 @8728 (after S3) → Guardian @9848 → Clearing @10348 → Altar @10806.24
```

Reading order (player's path): P01 spawn → Tay 0 unlock → two practice
gaps → arch/Tay 1 at 1357 → thorn (P04) → low Spirit (P05) → Naga (P06)
→ Shrine 1 (P07, 3319) → Tay 2 → high Spirit (P07) → fragile (P08) →
walk-under Spirit (P09) → high Spirit + fragile (P10) → wide thorn with
optional branch lookout (P11) → Shrine 2 (P12, 5705) → Tay 3 → boulder
(P12) → Naga (P13) → boulder + fragile (P14) → high Spirit (P15) →
Naga + fragile (P16) → 128 px gap → Shrine 3 (P17, 8028) → Tay 4
farewell (8728) → Guardian trigger 9628, actor 9848 → clearing 10348 →
ceremony stand 10694.24, altar 10806.24.

### 2.4 The P11 lookout (optional elevated route)

P11 carries the level's only alternative route. `LOOKOUT =
Rect2(5234, 265, 88, 0)` (`environment.gd:22`) is a one-way landing
line at y=265 over x 5234–5322, i.e. 80 px above the P11 surface (345).
The ancient-tree sprite (`assets/platforms/forest/elevated/
platform-elevated-ancient-tree.png`, 1024×1024 at scale 0.25, origin
(5109, 102.5)) aligns its main branch with this line; only the branch
supports downward landings — roots, trunk and canopy are scenery. Jump
near x≈5150 to land on the branch, then walk/hop off its end (x=5322)
past the wide thorn at 5308; the direct route simply jumps the bush
from the ground (route test takeoff ≈5228). The lookout is presentation
and landing geometry only: it earns no gap credit (the 16 mandatory gap
credits are separate), and it is verified by a dedicated check in
`tests/game.gd`.

### 2.5 Classic layout (contrast)

`forest_classic`: world 1550×540, spawn (80, 420), goal x=1470, four
flat platforms at y=420 — `[0,280]`, `[345,650]`, `[715,1050]`,
`[1125,1550]` — gaps 65 (280–345), 65 (650–715) and 75 (1050–1125). No
hazards, enemies, shrines or bolt. Watch AI stops on goal, fall or step
1200. Its 8-feature observation (§13.2) cannot represent story terrain
heights, fragile support or patrols, which is why story play is never
fed to classic policies.

### 2.6 Safe zones and rest platforms

Section boundaries are narrative beats, not terrain breaks (§3). The
shared "rest" platforms P07, P12 and P17 each carry a shrine and the
next section's opening beat (Tay 2, Tay 3, Tay 4 respectively); the
entrance platforms P01–P03 and the sanctuary stretch of P17 (8028–11028)
contain no hazards or enemies. There is no healing system: death is
always a shrine respawn (§8.2).

## 3. Trial design

Section boundaries are **story beat x-positions**, several of which cut
through the middle of a platform. Waves of difficulty, gating and
scripted beats are coordinated by `main.gd._dispatch_story()` (§9.8);
atmosphere and music boundaries use the same x positions (§10.5, §11.3).

| Section | x range | Gaps inside | Boundary event |
|---|---|---|---|
| Forest Entrance | 0–1357 | 2 (before P02, P03) | Tay 1 trigger at 1357 on P03 |
| Trial of Courage | 1357–3319 | 4 (before P04–P07) | Ends at Shrine 1 (3319, 410) on P07 |
| Trial of Trust | 3319–5705 | 5 (before P08–P12) | Ends at Shrine 2 (5705, 377) on P12 |
| Trial of Determination | 5705–8028 | 5 (before P13–P17) | Ends at Shrine 3 (8028, 405) on P17 |
| Heart of the Forest | 8028–11028 | 0 (rest of P17) | Farewell 8728 → Guardian 9628/9848 → Clearing 10348 → Altar 10806.24 |

### 3.1 Forest Entrance (x 0–1357, P01–P03)

- **Purpose:** teach movement, jumping and (after Tay 0) casting in a
  hazard-free space. The two gaps (55 px up, 68 px down) are the
  shortest in the level.
- **Content:** spawn (80, 420); Tay 0 dialogue on P01 unlocks Arcane
  Bolt; field-guide hints for movement, casting and jumping (§12.4);
  lantern/mushroom/fallen-tree props; the Courage archway prop at 1357
  is also the Tay 1 trigger point.
- **Progression condition:** reach x ≥ 1357 grounded on P03, which
  freezes play for Tay 1 and shows the Trial I banner.
- **Player experience:** safe experimentation. Death is still possible
  by falling in a gap, at the cost of returning to spawn.

### 3.2 Trial of Courage (x 1357–3319, P03–P07)

- **Purpose:** introduce each hazard/enemy family separately, at low
  density, over solid ground. Theme text: "Beyond the Fear".
- **Content in teaching order:** small thorn bush on P04 (1900;
  jump it — the field guide's first enemy lesson is not used here);
  low Spirit on P05 (patrol 2330–2430 at ground level: jump over it or
  shoot it); Naga on P06 (2780–2910: hold-ground blocker, jump over or
  shoot three times); Shrine 1 at (3319, 410) on P07 completes the
  trial. Gaps grow 72 → 78 → 84 → 92 px.
- **Atmosphere/music:** strong golden sunlight profile; Trial of
  Courage score begins at x=1357 (§10.5, §11.3).
- **Progression condition:** grounded activation of Shrine 1
  (x ≥ 3299), which also fires the completion banner with the
  Trial I result text.
- **Player experience:** one new idea at a time, each on forgiving
  solid ground with a shrine immediately after.

### 3.3 Trial of Trust (x 3319–5705, P07–P12)

- **Purpose:** teach timing and faith in unstable ground, and the
  first route choice. Theme text: "The Uncertain Path".
- **Content in teaching order:** high Spirit on P07 (3540–3610,
  baseline 305 — walk *under* it; the field guide's enemy lesson
  watches this patrol); first fragile ledge at the exit of P08
  (72-tick warning teaches "keep moving"); walk-under Spirit on P09
  (4350–4400) combined with entry to P10; high Spirit on P10
  (4710–4850) guarding the approach to the second fragile ledge
  (48-tick warning); wide thorn on P11 (5308) with the optional branch
  lookout (§2.4) as the alternative route; Shrine 2 at (5705, 377).
  Gaps 78–107 px.
- **Atmosphere/music:** turquoise haze profile at full strength;
  Trial of Trust score from x=3319.
- **Progression condition:** Shrine 2 activation (x ≥ 5685).
- **Player experience:** the ground itself becomes temporary; the
  lookout rewards observation before the wide thorn.

### 3.4 Trial of Determination (x 5705–8028, P12–P17)

- **Purpose:** combine every system under time pressure, separated by
  recoverable solid ground. Theme text: "The Will to Rise".
- **Content in teaching order:** first falling boulder on P12 (centre
  5950, shortly after Shrine 2 — a lone timed hazard with room to wait
  it out); Naga on P13 (6330–6410); boulder (6770) followed 108 px
  later by the fragile exit of P14, so the player must clear the impact
  zone and immediately cross crumbling ground; high Spirit on P15
  (7190–7235) over the short recovery platform; Naga on P16
  (7526–7582) immediately before the final fragile takeoff (7600–7720);
  then the widest gap of the level (128 px, dropping 45 px) into P17;
  Shrine 3 at (8028, 405). Gaps 88–128 px.
- **Atmosphere/music:** deepest canopy shade, strongest wind and leaf
  drift; Trial of Determination score from x=5705.
- **Progression condition:** Shrine 3 activation (x ≥ 8008), which
  also satisfies `FINAL_CHECKPOINT` in the simulator.
- **Player experience:** rhythm sections of combat, waiting, and timed
  crossings, each ending on solid ground; deaths return to the nearest
  shrine with all completed encounters preserved.

### 3.5 Sacred Sanctuary / Heart of the Forest (x 8028–11028, rest of P17)

- **Purpose:** resolution. No gaps, hazards or enemies; pacing is set
  entirely by story beats at walking speed: farewell at 8728 (4 s from
  Shrine 3), Guardian trigger at 9628 (5 s further; actor at 9848),
  clearing/discovery at 10348 (4 s further), ceremony stand at
  10694.24 beside the altar at 10806.24.
- **Content:** props and lanterns along a quiet approach; the composite
  sanctuary artwork (§10.4); Guardian encounter, discovery ceremony,
  relic panel, wisdom dialogue, ending cinematic (§9).
- **Atmosphere/music:** quiet wind, golden shafts and emerald accents;
  Sacred Sanctuary score from x=8028.
- **Progression condition:** grounded entry into the clearing at
  x ≥ 10348 after the Guardian is `COMPLETED` starts the discovery
  automatically.

## 4. Player mechanics

All values are from `environment.gd` (identical constants for both
layouts unless a profile difference is stated). Units are simulator
pixels and seconds; speeds below are also given per-tick at 60 Hz.

### 4.1 Movement

| Constant | Value |
|---|---|
| Cruise speed | **180 px/s = 3 px/tick**, identical walking and airborne |
| Classic / combat-v1 acceleration | Instantaneous (`vx` set directly from the action) |
| Human V2 acceleration | `vx` moves toward target by **60 px/s per tick** (reaches full speed in 3 ticks from rest) |
| Human V2 deceleration | **90 px/s per tick** toward 0 (stops in 2 ticks) |
| Human V2 reversal | Previous direction is discarded first (`vx = 0`), then accelerates at 60 px/s per tick, so a reversal starts at 60 px/s in the new direction |
| Gravity | **900 px/s²** (+15 px/s per tick), applied only when not jumping this tick |
| x clamp | `[0, world_width]` |

### 4.2 Jumping (Human V2 profile: `forest_story-human-v2`)

Human Play selects `Sim.new(Sim.STORY, Sim.HUMAN_V2)` (`main.gd`).
Classic and combat-v1 instead jump only from grounded, with
instantaneous horizontal velocity.

| Mechanic | Exact behaviour |
|---|---|
| Takeoff velocity | `vy = −390 px/s` |
| Full-hold arc (derived) | Apex **87.75 px** above takeoff; back at takeoff height after **53 ticks** = **159 px** of horizontal travel at full speed |
| Coyote time | **7 ticks** after leaving support (set whenever grounded at motion start; consumed by takeoff) |
| Jump buffering | A fresh press (key down while not held) is remembered for **9 ticks including the press tick**; takeoff consumes both buffer and coyote |
| Variable height (release cut) | If jump is released while `vy < −180`, upward speed is capped at **−180 px/s before gravity** (observed −165 after that tick's gravity). Holding through ascent gives the full arc. Release-and-press-again is required for each jump |
| Attack buffering | One cast press is queued while cooldown ≤ 6 ticks and fires when cooldown reaches ≤ 1 (6-tick buffer) |
| Input clearing | Pause, encounters, death and retries call `clear_inputs()` (buffer, attack buffer, held state and coyote all zeroed) |

The jump penalty in the reward function (−0.5) is charged only when the
step *began grounded*; a coyote takeoff that begins airborne is not
charged (code inspection, `environment.gd:215-216`).

### 4.3 Collision behaviour

- Terrain landing is a point-feet test (§2.1); there are no walls,
  ceilings or side collisions. The lookout (§2.4) is checked before
  ground segments and only ever lands the player downward onto y=265.
- Hazard contact uses a **20 × 62 px body** (half-extents 10 × 62)
  above the feet point, swept (old and new rects merged) across each
  tick (§7). Enemy contact uses the same swept body against each
  patrol's collision bounds (§6.1).
- Bolt collision is separate (§5.2).

### 4.4 Animation states (presentation)

Hero sprite frames are built in code in `forest.gd` from
`assets/characters/zawgyi/spritesheet.png` (1774×887) unless stated.

| Animation | Source | Spec |
|---|---|---|
| Idle | spritesheet | 2 frames @ 2 fps |
| Walk | spritesheet | 4 frames @ ~7.14 fps (0.14 s/frame); footstep sounds on frames 1 and 3 in story |
| Rise / fall | spritesheet | 1 frame each @ 6 fps; `flip_h = vx < 0` |
| Cast | `spritesheet/zawgyi-cast.png` | 6 frames @ 20 fps (Human) / 16 fps (combat profile timing), no loop; added by `bolt_view.gd` in story |
| Win | `zawgyi_victory.png` | 8 frames @ 6 fps, no loop — **classic only**; story Goal plays idle instead |
| Lose | `assets/.../defeat_nimation.png` (sic) | 8 frames @ 8 fps, no loop; used for contact deaths (§8.2) |
| Fall death | `fall_death.png` (6 cells 387×444) | Intro 2f @10 → loop 4f @10, 0.9 s total (§12.7) |

Normal hero scale is 82/444 of the source cell height, offset (0, −196).
Enemy, guardian and songbird animation sets are in §6.4 and §9.3.

### 4.5 Death and respawn (summary; detail in §8.2)

Any `"Fall"` termination (gap, hazard or enemy contact) in Human Play
clears input, restores the hero **stationary** at the last activated
shrine (or entrance spawn), resets hazards/enemies/bolt shots, and
preserves shrine activations, finished Tay visits, the bolt unlock,
journey/death counters and gap credits. The camera relocates under a
fade/veil. There is no lives counter and no timer pressure.

### 4.6 Inputs

Runtime InputMap actions are created in `controls.gd` (the project
defines no `[input]` section):

| Action | Keyboard | Controller | Touch |
|---|---|---|---|
| Move | A/D or ←/→ | D-pad ←/→ | Left/right pads |
| Jump ("leap") | W, ↑, Space | South face button (Xbox A / PlayStation Cross) | Leap pad (126 px) |
| Attack | F (fresh press only) | West face button (Xbox X / PlayStation Square) | Staff pad (102 px, visible after unlock) |
| Pause | P or Esc | Start | Pause button |
| Restart | R | — | Pause menu button |

Hold a direction while jumping for diagonal jumps. Touch pads are
102 px (left/right/attack) and 126 px (leap), scaled to fit the safe
area; the hit rect is diameter + 12 px (§12.2). In story/dialogue,
button **A/Cross advances** and **B/Circle skips**; Start pauses or
resumes human play. Focus loss suspends, clears held/touch input and
auto-pauses (§12.6).

### 4.7 Haptics and audiovisual feedback

Impact feedback is centralised in `impact_feedback_controller.gd`.
Contact events use a 70–90 ms visual hold, then recoil and the defeat
clip; only the *view* moves (airborne hits continue downward during
defeat). Vibration (`Input.vibrate_handheld`) durations: Spirit 60 ms,
Naga 75 ms, thorn 60 ms, boulder direct hit 100 ms, boulder landed-miss
85 ms, gap 40 ms, fragile-collapse warning 20 ms, successful jump
35 ms, accepted cast 35 ms, movement-pad press 28 ms, checkpoint double
pulse (18 ms, second pulse +85 ms). Reduced motion suppresses shake,
rotation and flying debris and keeps restrained colour/sound/haptics.
Gaps and collapsing slabs skip the hold and recoil. Dedicated spirit,
bite, thorn and boulder hit recordings do not exist; the controller
reuses the opening of the magic-sparkle clip for spirits and pitched
landing transients for physical hits before the Fall cue (§11.5).

## 5. Combat system — Arcane Bolt

### 5.1 Unlock and input

Arcane Bolt is unlocked by completing **Tay Yi visit 0** (the opening
meeting, §9.3); debug runs and the combat-v1 bridge start with it
unlocked. Checkpoint retries preserve the unlock. Input is a
fresh-press `attack` action: **F** key, controller west button, or the
staff touch pad. In Human Play a press in the final 6 ticks of cooldown
is buffered (§4.2); combat-v1 discards presses during cooldown.

### 5.2 Projectile model (`arcane_bolt.gd`, tick-exact)

- Activation captures current facing (updated from nonzero `vx`).
  Release timing: **9 ticks after activation in Human Play** (cast
  sheet at 20 fps), **12 ticks in combat-v1** (16 fps); in both profiles
  the bolt leaves on cast frame 4 (index 3).
- Spawn point: feet − (0, 46), in the captured facing direction, with
  an immediate **40 px sweep** toward the staff tip in the same tick.
- Travel: **7.5 px/tick (450 px/s)** horizontally. The range counter
  caps post-sweep travel at **410 px**; because the initial sweep is not
  counted, the geometric endpoint can reach **450 px from the spawn
  point** (410 px beyond the staff-tip muzzle) before grown hitboxes.
- Cooldown: **36 ticks (0.6 s) from activation**. The touch pad ring
  shows the cooldown fraction.
- Collision: terrain rects grown by **12 px** and enemy bounds grown by
  **16 px** stop the bolt; a hit consumes it. A point-blank shot cannot
  skip a target because the initial sweep is tested.
- Damage: **1 HP per hit**. Spirits have **2 HP**, Nagas **3 HP**
  (§6). At 0 HP the enemy's contact is disabled before that tick's
  player-collision check. Flash, recoil, fade and particles are
  presentation-only (`bolt_view.gd`).
- Ground and aerial combat are identical mechanically: the bolt is
  always horizontal at feet−46, and the player may move and jump while
  casting (a jump+cast action exists in combat-v1, IDs 9–11). High
  Spirits are intended to be hit with a simultaneous jump and cast
  (README).
- **No reward** is awarded for attacking, hitting or defeating an
  enemy, in any mode. Killing a patrol only removes its contact threat
  until the next respawn/reset.

### 5.3 Presentation and audio

Nature/projectile/impact sprite strips live in
`assets/effects/arcane-bolt/`; the cast sheet uses measured frame
bounds and foot anchors in `bolt_view.gd`. Story audio uses the
dedicated recordings `assets/audio/sfx/combat/arcane-bolt-cast.wav`
(cast, −4 dB, pitch ±4%) and `arcane-bolt-impact.wav` (impact, −9 dB),
plus `assets/audio/sfx/enemies/enemy-defeat.wav`; the older classic WAV
assignments in `forest.tscn` (`assets/audio/effects/BoltCast.wav` etc.)
remain in the shared scene but are superseded in story (§11.4).

### 5.4 Limitations

- Targets are patrol enemies **only**: the Guardian and environmental
  hazards can never be damaged, and the bolt cannot interact with
  shrines, props or the altar.
- One bolt at a time in practice (36-tick cooldown vs. time-to-range);
  the simulator nevertheless tracks up to two live shot slots in the
  combat observation (§13.3).
- There is no aim control: direction is facing only, always horizontal.

## 6. Enemies

Eight patrols are defined in `scripts/forest_patrol.gd` (`ROUTES`, in
fixed route order, which is also the sensor/observation order). The
entrance and the clearing have no enemies. Every patrol spawns at its
left limit in `IDLE` for the first **48 ticks**, facing right, with home
= left edge. All patrols reset to spawn (position, HP, state, cooldown)
on every respawn and refill HP; only the bolt *unlock* survives.

### 6.1 Bodies, placement and stats

Collision bodies: **Spirit 19×24 px centred** on its anchor (body
centre); **Naga 34×32 px** with its anchor at the feet. Reference sprite
heights (presentation only, independent of collision): Spirit 44 px,
Naga 43 px, Guardian 108 px.

| # | Type | Platform (code idx) | Patrol centre x range | Anchor baseline y | HP | Patrol speed | Detect range (horiz.) |
|---:|---|---|---|---|---:|---:|---:|
| 1 | Spirit | P05 (4) | 2330–2430 | 390 | 2 | 72 px/s | 186 px |
| 2 | Naga | P06 (5) | 2780–2910 | 390 | 3 | 54 px/s | 156 px |
| 3 | Spirit | P07 (6) | 3540–3610 | 305 | 2 | 72 px/s | 186 px |
| 4 | Spirit | P09 (8) | 4350–4400 | 291 | 2 | 72 px/s | 186 px |
| 5 | Spirit | P10 (9) | 4710–4850 | 261 | 2 | 72 px/s | 186 px |
| 6 | Naga | P13 (12) | 6330–6410 | 412 | 3 | 54 px/s | 156 px |
| 7 | Spirit | P15 (14) | 7190–7235 | 308 | 2 | 72 px/s | 186 px |
| 8 | Naga | P16 (15) | 7526–7582 | 360 | 3 | 54 px/s | 156 px |

Route rows are `[platform_idx, left, right, height_above_surface]`;
Spirit baselines are `surface − height` (body centre), Naga baselines
are the surface itself (feet anchor). Contact with any live enemy is
`"Fall"` through the same swept-body retry path as hazards (§8.2).

### 6.2 Behaviour state machine (exact)

State IDs: `0 IDLE, 1 PATROL, 2 DETECT, 3 INVESTIGATE, 4 THREATEN,
5 RECOVER, 6 RETURN`.

- **Detection** (from `IDLE`/`PATROL`): player within the horizontal
  range in the table **and** `|feet.y − 31 − baseline| ≤ 120` vertically
  (player centre within 120 px of the route baseline). Spirits
  additionally require the player's feet to be over their own platform
  segment. While tracking, both ranges extend by an **18 px exit
  margin** (hysteresis). Facing flips toward the player beyond a 5 px
  dead zone. The threat cue repeats every **150 ticks (2.5 s)** with a
  2-second audio cooldown per type (§11.5).
- **DETECT:** Spirit 30 ticks / Naga 45 ticks, in place (Naga rises;
  its raise progress is tracked). Detection interrupts idle or patrol
  and records the interrupted patrol x as `home`.
- **INVESTIGATE (Spirit only):** if the player is more than 68 px away
  horizontally, approach at 72 × 0.6 = **43.2 px/s** toward
  `clamp(feet.x − sign·68, home ± 96)`, further clamped to the patrol
  bounds. If the clamped goal is not in the player's direction, the
  Spirit stays and threatens in place instead.
- **THREATEN:** Naga holds position and tracks facing; Spirit holds at
  its 68 px standoff.
- **RECOVER (on losing the player):** Spirit 90 ticks, then `RETURN`;
  Naga 60 ticks hold + 30 ticks lowering (90 total, raise rewinds).
- **RETURN (Spirit):** moves home at 43.2 px/s, then resumes `PATROL`.
  Naga goes `RECOVER → PATROL` directly.
- **PATROL:** nominal speed from the table, easing to 35% within the
  last 9 px of each limit (smoothstep, no stall); heading flips at each
  limit. **IDLE** is only the initial 48 ticks.
- **Spirit bob:** `y = baseline + 6·sin(2π·(tick mod 150)/150)` —
  ±6 px, 2.5 s period, always applied to flying spirits.
- Re-detection during recover/return re-interrupts into `DETECT`.

### 6.3 Per-instance design notes

- **#1 Low Spirit (P05)** flies at ground-centre height 390 over a 420
  surface: jump over it or shoot it (2 hits). First combat lesson.
- **#2 Naga (P06)** is a ground blocker that never advances: jump over
  its 32 px body or shoot three times while it threatens.
- **#3 High Spirit (P07)** baseline 305 over a 410 surface: its bob
  dips to ~299, still ~105 px above the player's feet (head at ~348);
  the intended solution is to walk under it.
- **#4 Walk-under Spirit (P09)** similar (291 over 394), placed
  immediately before P10's fragile exit area.
- **#5 High Spirit (P10)** baseline 261 over 360: also walk-under;
  guards the approach to the fragile ledge. (Jump-casting is possible
  if the player prefers to fight.)
- **#6 Naga (P13)** on solid ground after the first boulder: combat
  while the boulder cycle resets.
- **#7 High Spirit (P15)** over the shortest platform (230 px): timing
  the landing is the challenge.
- **#8 Naga (P16)** stands 18–194 px before the fragile takeoff span:
  shoot it or jump it, then immediately cross crumbling ground.

### 6.4 Animation, effects and sounds

`forest_actor.gd` builds shared `SpriteFrames` from the original
1493×640 sheets; fly/slither use two rows of four frames, other clips
one row. Spirit: idle 6f@6, fly 8f@10, alert 4f@8 (no loop). Naga:
idle 6f@6, slither 8f@10, alert 6f@8 (no loop). `enemy_view.gd` maps
poses to states (PATROL/INVESTIGATE/RETURN → move clip, DETECT → alert
clip), holds a crest-lift frame for 9 ticks, reverses the Naga clip to
lower, leans the Spirit in flight, and applies hit-flash knockback and
a 2–22-tick death fade. The `threat.gdshader` material (enemy sprites
only) animates eye glow, rim heat (0.22 base + 0.15·pace + 0.62·alert
+ wave) and bolt-flash whitening. Audio: dedicated alert recordings
`assets/audio/sfx/enemies/forest-spirit-alert.wav` and `naga-alert.wav`
(shared single voice per type, first 0.32 s of the sparkle clip is no
longer used for threats), and `enemy-defeat.wav` on kill. Dedicated
threat idles, hiss and recovery animations are missing (§15).

### 6.5 Diagnostic sensors (not policy input)

`Sim.observe_enemies_v1()` returns 12 values per patrol in ROUTES
order: flying flag, relative x/y (px from player feet), facing sign,
velocity x/y (px/s), mini-state, ticks remaining, relative collision
top-left x/y, width/height. `observe_enemies_v2()` keeps the same order
with detailed state IDs (0–6) and appends interrupted-patrol home x,
heading, bob tick (mod 150), warning cooldown and raise age. Neither
sensor feeds classic policies; combat-v1 uses a reduced subset (§13.3).

## 7. Traps and hazards

Created only for `forest_story` (`forest_hazards.gd`); classic has
`hazards == null`. The player hazard body is **20 × 62 px** above the
feet point, swept across each tick. Any contact sets `"Fall"` → shrine
respawn (§8.2). Entrance, shrine areas and the final clearing have no
traps. All distances below are world pixels; durations in ticks at
60 Hz.

### 7.1 Thorn bushes — 2 bushes

`BUSHES` = `[platform_idx, centre_x, visible_width]`. The visible
sprite is ≈60×32 px (small) / ≈94×32 px (wide; source crops 852×456 and
1130×383), but **collision is smaller**: an inset spike *crown* rect
plus a low *fringe* rect; touching either kills. The route jumps about
80 px before each bush.

| # | Platform | Centre x | Surface Y | Visible w | Crown rect | Fringe rect |
|---:|---|---:|---:|---:|---|---|
| 1 | P04 (idx 3) | 1900 | 395 | 60 | x 1883–1917, y 368–395 | x 1875.5–1924.5, y 380–395 |
| 2 | P11 (idx 10) | 5308 | 345 | 94 | x 5276–5340, y 319–345 | x 5267.5–5348.5, y 330–345 |

Presentation: `hazard_view.gd` draws thorns from `assets/traps/forest/`
with the `thorn_sway.gdshader` (tip-weighted sway following story steps
so motion stops during pause; red tip highlights). Intended solution:
jump over (or use the P11 lookout for bush 2); the bolt cannot destroy
thorns. There is no distinct thorn-hit recording; the impact
controller's pitched landing transient + Fall cue covers it (§11.5).

### 7.2 Fragile (crumbling) ledges — 4 ledges

`LEDGES = [7, 9, 13, 15]` (P08, P10, P14, P16). Each replaces the
**last 120 px** of that platform's surface at the same elevation; the
approach before the span is ordinary solid ground, and the terrain
sprite is truncated at the span (§10.4).

| Platform | Fragile span (x) | Surface Y | Centre x |
|---|---|---|---:|
| P08 (idx 7) | 4040–4160 | 366 | 4100 |
| P10 (idx 9) | 4892–5012 | 360 | 4952 |
| P14 (idx 13) | 6878–6998 | 370 | 6938 |
| P16 (idx 15) | 7600–7720 | 360 | 7660 |

Phase timeline, all started by the first downward surface-crossing
onto the span (`supports()`), and **never paused by leaving**:

1. `STABLE` — solid. First landing/walk-on enters `WARNING` (that same
   crossing still lands; walking on the lip counts).
2. `WARNING` — **72 ticks (1.2 s) on P08; 48 ticks (0.8 s)** on the
   later slabs. Running covers 144 px in 48 ticks, leaving ≈14 ticks
   spare at the tested takeoff (~80 px before the span end).
3. `COLLAPSING` — `ceil(6 frames × 60/12 fps) =` **30 ticks**, support
   ends as the six-frame break begins (12 fps).
4. `INACTIVE` — **240 ticks (4 s)**, a gap where the ledge was.
5. `REGENERATING` — fades in over **18 ticks**, becoming `STABLE` only
   once the fade elapsed **and** the 120×34 px rect extending *downward*
   from the surface (y-down) is clear of the swept body.

Presentation: six equal destruction cells plus four independent debris
cells in `hazard_view.gd` (tune `CHUNK_COUNT` and spread there); a
warning voice (crumbling-warning, §11.5) fires on visible entry with a
≥120-tick cooldown. Intended solution: keep running, jump before it
collapses; if caught, drop to a shrine respawn — the ledge has always
regenerated by the time the player returns.

### 7.3 Falling boulders — 2 boulders

| Boulder | Platform | Centre x | Surface Y | Trigger zone | Notes |
|---|---|---|---|---|---|
| 1 | P12 (idx 11) | 5950 | 377 | x 5860–6040 (±90) | After Shrine 2, isolated |
| 2 | P14 (idx 13) | 6770 | 370 | x 6680–6860 (±90) | 108 px before fragile span |

Both have radius **29 px** and require `feet.y ≤ surface + 4` (no upper
vertical bound — jumping high above the centre still triggers).

1. `WAITING` — parked with centre at `surface − 331`. A fresh
   false→true zone entry starts `WARNING`.
2. `WARNING` — **72 ticks (1.2 s)** rumbling in place; the rumble voice
   reuses the skid clip at pitch 0.48 (§11.5).
3. `FALLING` — accelerates at **1100 px/s²** (`drop = ½·1100·t²`), max
   drop **302 px** (≈45 ticks, ≈0.75 s); swept-circle vs swept-body
   contact through the fall, including the tick the drop completes.
   Ends with centre at `surface − 29`. Contact is only tested in
   `FALLING`, not during `IMPACT`.
4. `IMPACT` — **18 ticks**, then fades.
5. `COOLDOWN` — **300 ticks (5 s)**, back to `WAITING` needing a fresh
   entry.

Presentation: the impact shadow uses the collision radius throughout
warning and fall; a missed rock calls `rock_landed` in the impact
controller (shake, sound, 85 ms vibration), while a direct hit uses the
rock contact profile (100 ms). Reduced motion suppresses shake,
rotation and flying debris. Dedicated stone recordings are absent;
trap audio is in §11.5 (`crumbling-warning.wav`,
`platform-collapse.wav`, `boulder-impact.wav`).

### 7.4 Reset rules

Shrine retry (respawn) and full reset clear **all** hazard phases and
trigger history: ledges to `STABLE`, boulders to `WAITING` (parked,
trigger clear), patrols to spawn, bolt shots and cooldown cleared
(unlock kept). No hazard state persists across a fall.

## 8. Checkpoints and progression

### 8.1 Shrines — 3 shrines

`story_forest.gd` owns a fresh set of three `scenes/checkpoint.tscn`
instances per human run, placed at `platform_left + 180` on platforms
idx 6, 11, 16. Sprite height 164 px, base fraction 1203/1248, mint glow
centred 62 px above the origin (radius 30, teal `7ef2db` → `cdff83` on
activation), **no collision**.

| # | Platform | Shrine centre (x, y) | Activation trigger | Trial completed |
|---|---|---|---|---|
| 1 | P07 (idx 6) | **(3319, 410)** | grounded, `x ≥ 3299` and not yet reached | Trial of Courage |
| 2 | P12 (idx 11) | **(5705, 377)** | grounded, `x ≥ 5685` | Trial of Trust |
| 3 | P17 (idx 16) | **(8028, 405)** | grounded, `x ≥ 8008` (= `FINAL_CHECKPOINT`) | Trial of Determination |

Activation is one-time per run, in order (only the next unreached shrine
is checked); jumping over the trigger still activates on landing
(grounded check). Effects: crystal light pulse, expanding ring (0.68 s),
emerald/gold motes (14-mote burst), a 0.24+0.55 s glow pulse —
suppressed under reduced motion, `animate=false` (debug presets) or
headless. The audio mix plays checkpoint-activate and trial-complete
together (§11.5), one localized banner combines the trial result with
"Checkpoint Activated" (§9.8), and the impact controller supplies the
existing double haptic pulse unless motion is reduced.

### 8.2 Respawn and state restoration

| Event | Effect |
|---|---|
| Fall (gap, thorn, fragile collapse, enemy, boulder) | Input cleared; hero restored **stationary** at the last activated shrine centre (or entrance spawn (80,420)); camera relocates under a veil (gap falls: 0.9 s fall cinematic §12.7; contact falls: 0.07–0.09 s hold + 0.105 s, then 1.0 s lose clip under a 0.2 s veil; reduced-motion contact falls keep only a 0.15 s cue; gap retries are immediate under reduced motion). Steps, furthest-x, gap credits, shrine activations, finished Tay visits, bolt unlock, journey/death counters **survive**. Hazards reset fully (§7.4) |
| Checkpoint retry | Same scene/run: no chapter intro, no Tay replay for finished visits |
| Full restart (R / pause / result "Replay Chapter") | Whole run rebuilt via `play(false)`: chapter intro + opening Tay meeting replay, shrines inactive, bolt **re-locked**, counters zeroed |

Trial completion conditions are exactly the shrine activations above;
Tay visits are gated additionally on shrine progress (§9.4 table).

### 8.3 Campaign persistence

Written to `user://settings.cfg`, section `[game]`, only by
non-debug human runs with trials enabled:

- `opening_seen` — set when the opening story finishes or is skipped.
  **Currently written but never read**: the menu ignores it, so the
  opening plays on every Play Game launch (§9.1).
- `game/relic_forest_heart` — set once at 80% of the relic acquisition
  flight, or on any discovery finish/skip (§9.6).
- `game/chapter_1_complete` — set at discovery finish (dialogue
  complete/skip or ceremony skip), *before* the ending cinematic plays.

Replay preserves both relic/chapter flags. **No checkpoint file is
written** — shrine progress exists only for the current run. Settings,
language, audio levels and accessibility toggles are in §12.6.

### 8.4 Debug and AI-mode restrictions

Debug actions are gated by `OS.is_debug_build()` (menu and pause-menu
Debug Tools entries, plus a triple check in `play()`), and debug and AI
(Watch) sessions are excluded from campaign writes in `main.gd`
(`_save_relic`/`_finish_discovery` conditions). Debug runs pre-unlock
the bolt, disable the field guide, show a `DEBUG` HUD label, skip the
chapter intro and Tay 0, and emit `relic_discovery_finished` without
writing flags. Watch AI and headless runs never run shrines, dialogue or
discovery at all. Debug destinations (shrine 1–3, Courage, Trust,
Determination, Sanctuary, Tay, Guardian, Relic, Result, Ending) are
documented in §14.5.

## 9. Story and cinematic sequences

### 9.1 Opening cinematic

Played **before the forest scene exists**, on every Play Game launch
and on Settings → Replay Story (the menu ignores `opening_seen`, §8.3).
Four shots (`opening_story.gd`), total **26 s**, driven by
`story_player.gd`. Advance input (Space/Enter/Right/A/tap/click) is
accepted only after 0.55 s and after the crossfade, then takes effect
0.22 s later; Esc/B or the Skip button ends via a 0.45 s curtain.
Reduced motion freezes zoom/pan at t=0.5 and skips light effects.
Finish or skip saves `opening_seen` and enters Human Play. The music
loop dips during playback; the entrance score track plays at −9 dB
(§11.3).

| # | Image (`assets/cinematics/chapter-01/`) | Caption (EN) | Burmese (my) | Seconds | Motion / effect |
|---|---|---|---|---:|---|
| 1 | `intro-01-alchemist-study.jpeg` | Long ago, beyond the lands known to mankind, a legendary stone lay hidden. | ရှေးရှေးတုန်းက လူတို့ မရောက်ဖူးသေးတဲ့ အရပ်တစ်ပါးမှာ ဒဏ္ဍာရီလာ ဓာတ်လုံးတစ်လုံး ပုန်းကွယ်နေခဲ့တယ်။ | 6.0 | fade 0.85, zoom 1.0→1.065, candle light @ (0.515, 0.565) |
| 2 | `intro-02-ancient-manuscript.jpeg` | An ancient manuscript revealed a forgotten path through forests, rivers and mountains. | ရှေးဟောင်းပေစာတစ်စောင်မှာ တောတောင်တွေနဲ့ မြစ်ချောင်းတွေကို ဖြတ်သန်းသွားတဲ့ မေ့လျော့ပျောက်ကွယ်နေသော လမ်းကြောင်းတစ်ခုကို ဖော်ပြထားတယ်။ | 7.0 | fade 1.0, zoom 1.08, pan (0.032,−0.032), gold |
| 3 | `intro-03-discovery.jpeg` | Guided by ancient wisdom, Zawgyi resolved to uncover the secrets of the Philosopher's Stone. | ရှေးပညာရှင်တို့ရဲ့ လမ်းညွှန်ချက်အတိုင်း ဇော်ဂျီဟာ ဓာတ်လုံးရဲ့ လျှို့ဝှက်ချက်တွေကို ဖော်ထုတ်ဖို့ သန္နိဋ္ဌာန်ချလိုက်တယ်။ | 7.0 | fade 1.0, zoom 1.0→1.085, magic + sparkle sound |
| 4 | `intro-04-departure.jpeg` | And so, beneath the morning sun, his extraordinary journey began. | ဒီလိုနဲ့ မနက်ခင်း နေရောင်ခြည်အောက်မှာ ဇော်ဂျီရဲ့ ထူးခြားဆန်းကြယ်တဲ့ ခရီးစဉ် စတင်ခဲ့တယ်။ | 6.0 | fade 1.0, zoom 1.08→1.0, sun |

### 9.2 Chapter intro card and hero walk-in

After the opening, a normal (non-reduced, non-debug, non-headless)
human load shows the **Chapter I intro card** (4.2 s): numeral `I` /
`၁`, texts **CHAPTER I** (အခန်း ၁) · **Himavanta Forest** (ဟိမဝန္တာတော) ·
**The Awakening** (နိုးထခြင်း) · hint **Skip Story** (ဇာတ်လမ်းကို ကျော်မည်).
Timeline (`chapter_intro.gd`): dim/bars/vignette 0–0.65 s, emblem from
0.2 s, title 0.6 s, divider 0.9 s, subtitle 1.15 s, `entrance` emitted
linearly **1.6–3.65 s** (hero walks in from the left edge to spawn
(80, 420), braking over the final fifth, with footsteps), fade-out
3.65–4.2 s. Chip particles: 26 seeded points. Any non-echo key, touch
press, left-click or joy A/B skips (`entrance(1.0)` + 0.28 s fade); the
host swallows the held skip press until release so it cannot move or
jump. Music dips −7 dB during the intro and restores after; no
simulation steps run while it is up. **Reduced motion and debug runs
skip the card entirely**: the hero is placed at spawn instantly and
Tay 0 begins in reduced mode. (The reduced-motion static-card path
inside `chapter_intro.gd` is unreachable from `main.gd` — see §17.)

### 9.3 Tay Yi visits

`tay_encounter.gd` (`VISITS`): the bird flies in on a curved **1.55 s**
cubic-bézier path (camera pan ≤18 px over 0.65 s, hero head-tilt
−0.08 rad), lands, then dialogue opens. Perch = hero feet x + offset.
Under reduced motion the bird fades in perched over 0.25 s (no flight,
no camera move) and lines show instantly. Departure (non-skipped,
non-reduced): takeoff delay 0.15+0.35 s, then a 1.1 s fly through
`perch+(12,−33) → (68,−110) → (128,−35) → (216,−122)`, fading from
0.74 s, camera restored, `finished` ≈1.6 s after dialogue end.
Skipped/reduced departure is a 0.18 s fade. All visits: bird faces left
at the perch (`flip_h`), departs facing right. Songbird clips
(`songbird.gd`, `scenes/songbird.tscn`, no physics nodes): fly 8f@12,
land 6f@10 once, idle 6f@4, talk 6f@8, takeoff 6f@12 once; the trail
emits only in `fly`.

| Visit | Trigger (grounded) | Perch | Approach | Lines | On finish |
|---|---|---|---|---|---|
| 0 — Opening meeting | Automatic after chapter intro; hero at spawn (80,420) — **not dispatched**, chained from intro finish | hero+94 → (174,420) | from right, rise 188 | `lines(0)`, 6 lines | **Arcane Bolt unlocked**; guide reveal (100 ticks), staff-awaken FX, unlock sound |
| 1 — Courage intro | `x ≥ 1357` (absolute, on P03) | hero+88 | from right, rise 164 | `lines(1)`, 2 lines | Banner `TRIAL I — COURAGE`, EpisodeStart sound |
| 2 — Trust intro | Shrine 1 reached **and** `x ≥ 3344` (P07) | hero+91 | from right, rise 152 (+0.38 s facing pause) | `lines(2)`, 2 lines | Banner `TRIAL II — TRUST` |
| 3 — Determination intro | Shrine 2 reached **and** `x ≥ 5715` (P12) | hero+88 | from **left**, rise 204 | `lines(3)`, 3 lines | Banner `TRIAL III — DETERMINATION` |
| 4 — Farewell | Shrine 3 reached **and** `x ≥ 8728` (= `FAREWELL`, P17) | hero+106 | from right, rise 174 | `lines(4)`, 3 lines | No banner; Guardian now eligible |

Visit 0 is never dispatched by `_visit_due()`; it chains from the
intro (or reduced-motion instant placement). Debug runs skip visits 0
entirely (§14.5). Dialogue mechanics are in §9.8.

**Stage 0 — opening meeting** (Tay Yi ×4, Zawgyi ×2):

1. **Tay Yi:** "A traveller? It has been many years since someone
   followed this forgotten path." — ခရီးသည်တစ်ယောက်ပါလား။ လူတွေ မေ့လျော့နေတဲ့ ဒီလမ်းလေးပေါ် ဘယ်သူမှ မလျှောက်လာတာ နှစ်ပေါင်းများစွာ ကြာပြီကွဲ့။
2. **Zawgyi:** "You can speak? Who are you?" — မင်းက စကားပြောတတ်တာလား။ မင်း ဘယ်သူလဲ။
3. **Tay Yi:** "I am Tay Yi, a guardian of this ancient forest. What
   brings you here?" — ငါက ဒီရှေးဟောင်းတောကြီးကို စောင့်ရှောက်သူ တေးရီပါ။ မင်း ဒီကို ဘာကိစ္စနဲ့ ရောက်လာတာလဲ။
4. **Zawgyi:** "I seek the legendary Philosopher's Stone." — ဒဏ္ဍာရီထဲက ဓာတ်လုံးကို ကျွန်တော် လိုက်ရှာနေတာပါ။
5. **Tay Yi:** "Then your journey begins here. But the forest reveals
   its secrets only to those with courage and wisdom." — ဒါဆို မင်းရဲ့ခရီးက ဒီမှာ စပြီပေါ့။ ဒါပေမဲ့ သတ္တိနဲ့ ဉာဏ်ပညာ နှစ်မျိုးလုံး ရှိသူကိုပဲ ဒီတောကြီးက သူ့လျှို့ဝှက်ချက်တွေ ပြောပြတာကွဲ့။
6. **Tay Yi:** "Follow me, young alchemist." — ငါ့နောက် လိုက်ခဲ့ပါ၊ ဇော်ဂျီလေးရေ။

**Stage 1 — Trial I intro:**

1. **Tay Yi:** "Courage is not the absence of fear, young alchemist. It
   is the will to move forward despite it." — ဇော်ဂျီလေးရေ၊ သတ္တိဆိုတာ မကြောက်တာကို ဆိုလိုတာ မဟုတ်ဘူး။ ကြောက်နေရင်းနဲ့ပဲ ရှေ့ဆက်ဖို့ စိတ်ပိုင်းဖြတ်တာကွဲ့။
2. **Zawgyi:** "Then I shall take the first step." — ဒါဆို ကျွန်တော် ပထမခြေလှမ်းကို လှမ်းလိုက်ပါ့မယ်။

**Stage 2 — Trial II intro:**

1. **Tay Yi:** "Not every path will remain beneath your feet. Trust your
   instincts, and the forest will guide you." — ခြေချလိုက်တိုင်း လမ်းက ခိုင်မြဲနေမှာ မဟုတ်ဘူး။ ကိုယ့်အတွင်းစိတ်ကို ယုံပါ။ တောက မင်းကို လမ်းပြလိမ့်မယ်။
2. **Zawgyi:** "I must learn to trust the path before me." — ရှေ့ကလမ်းကို ယုံကြည်တတ်အောင် ကျွန်တော် သင်ယူရမယ်။

**Stage 3 — Trial III intro:**

1. **Tay Yi:** "The greatest journeys are not completed by strength
   alone, but by the determination to rise after every fall." — ကြီးမြတ်တဲ့ ခရီးတွေကို ခွန်အားတစ်ခုတည်းနဲ့ အဆုံးမသတ်နိုင်ဘူး။ လဲကျတိုင်း ပြန်ထမယ့် ဇွဲလုံ့လလည်း လိုတယ်ကွဲ့။
2. **Zawgyi:** "No matter how many times I fall, I will continue." — ဘယ်နှခါပဲ လဲကျလဲ ကျွန်တော် ရှေ့ဆက်မယ်။
3. **Tay Yi:** "Then the forest shall witness your resolve." — ဒါဆို မင်းရဲ့သန္နိဋ္ဌာန်ကို ဒီတောကြီးက သက်သေခံပေးလိမ့်မယ်။

**Stage 4 — farewell (x=8728):**

1. **Tay Yi:** "You have faced fear, trusted the uncertain path and
   risen after every fall." — မင်း အကြောက်တရားကို ရင်ဆိုင်ခဲ့ပြီ။ မရေရာတဲ့လမ်းကို ယုံကြည်ခဲ့သလို လဲကျတိုင်းလည်း ပြန်ထခဲ့တယ်။
2. **Tay Yi:** "Beyond this path awaits the ancient guardian. The Heart
   of the Forest is near." — ဒီလမ်းအလွန်မှာ ရှေးဟောင်းကျောက်ရုပ်စောင့်က စောင့်နေတယ်။ တောရဲ့နှလုံးသားနဲ့ နီးလာပြီကွဲ့။
3. **Zawgyi:** "Thank you, Tay Yi. I could not have found this path
   without your guidance." — ကျေးဇူးပါ၊ တေးရီ။ မင်းသာ လမ်းမပြခဲ့ရင် ဒီလမ်းကို ကျွန်တော် ရှာတွေ့မှာ မဟုတ်ဘူး။

### 9.4 Stone Guardian encounter

- **Actor position (9848, 405)** on P17 (`GUARDIAN_ENTRY + approach` =
  9628 + 220), sprite height 108 px, starts dormant, tinted grey
  `88877d`. It is a presentation actor from
  `scenes/stone_guardian.tscn`; it has **no HP, takes no damage, and
  cannot be fought** (§5.4).
- **Trigger:** grounded `x ≥ 9628` after Tay 4 (Tay has dispatch
  priority, so a jump over both triggers the farewell on landing),
  once per run (`DORMANT → AWAKENING → IDLE → DIALOGUE → COMPLETED`;
  stays idle until a full restart).
- **Sequence:** camera freezes; hero idles facing right; camera pans
  (0.55 s, motion enabled only) to a clamped, left-shifted midpoint
  between hero and guardian. The **8-frame awakening clip @8 fps (1.0 s)**
  plays with modulate grey→white, camera rumble (offset `1.4·sin(2π·6t)·
  sin(πt)`) and 7 stone chips, the dedicated
  `assets/audio/sfx/progression/guardian-awaken.wav` at gain ×0.45
  (§11.5). Then `idle`, a 0.32 s pause, and dialogue. Under reduced
  motion the pan/rumble/chips are omitted; clip, sound and dialogue
  still play. On completion/skip the camera returns (0.45 s; 0.15 s
  reduced) and control resumes.

Dialogue (6 lines; Guardian talks only on its own lines):

1. **Ancient Stone Guardian:** "Who dares disturb the silence of this
   ancient forest?" — ဒီရှေးဟောင်းတောကြီးရဲ့ တိတ်ဆိတ်ငြိမ်သက်မှုကို ဘယ်သူ နှောင့်ယှက်ဝံ့တာလဲ။
2. **Zawgyi:** "I am an alchemist seeking the Philosopher's Stone." — ကျွန်တော် ဓာတ်လုံးကို ရှာဖွေနေတဲ့ ဇော်ဂျီတစ်ယောက်ပါ။
3. **Ancient Stone Guardian:** "Many have sought its power. Few have
   understood its purpose." — ဓာတ်လုံးရဲ့ အစွမ်းကို လိုချင်သူ များလှတယ်။ ဘာအတွက် သုံးရမယ်ဆိုတာ နားလည်သူတော့ ရှားတယ်။
4. **Zawgyi:** "I seek wisdom, not power." — ကျွန်တော် ရှာဖွေနေတာ အစွမ်းတန်ခိုး မဟုတ်ပါဘူး။ ဉာဏ်ပညာပါ။
5. **Ancient Stone Guardian:** "You have shown courage, trust and
   determination." — မင်းမှာ သတ္တိ၊ ယုံကြည်မှုနဲ့ ဇွဲလုံ့လ ရှိကြောင်း ပြသခဲ့ပြီ။
6. **Ancient Stone Guardian:** "Proceed, young alchemist. The Heart of
   the Forest awaits you." — ရှေ့ဆက်သွားပါ၊ ဇော်ဂျီလေး။ တောရဲ့နှလုံးသားက မင်းကို စောင့်ကြိုနေတယ်။

### 9.5 Sacred clearing distances

On P17 at full speed (180 px/s) the beat spacing is: Shrine 3 activation
**8008** → farewell **8728** (720 px = 4 s) → Guardian trigger **9628**
(900 px = 5 s) → clearing **10348** (720 px = 4 s). HUD journey progress
ends at 10348. The simulator goal at **x=10588** (`STORY_GOAL =
CLEARING + 240`) is *not* what ends a human run — grounded dispatch at
10348 fires first; the goal condition remains for deterministic route
checks (§18).

### 9.6 Relic discovery ceremony

**Trigger:** grounded `x ≥ 10348` (`CLEARING`) with Guardian
`COMPLETED`. Simulation freezes; `relic_discovery.gd` (extends
`sacred_altar.gd`) plays the ceremony. Altar geometry is derived from
the sanctuary painting via `sacred_altar.gd` (terrain anchor
(739, 171) source px): seals at source x 700/739/778, y 223; the Heart
rises 80 world px from (739, 130); Tay Yi's foot pivot sits at
(835, 150). The 1493×640 sheet uses eight rounded cells, y 212–459,
at 6 fps.

| Beat | Timing | Detail |
|---|---|---|
| Hero walk-in | 2.0 s | Hero walks from wherever he froze to the ceremony spot **(10694.24, 405)** (altar + (−112, 0)); camera moves to framing point **(10764.24, 333)** (anchor + (−42, −72)); discovery zoom ×1.04 (skipped under reduced motion) |
| Three seals | 1.0 s each, trial order | Source (700/739/778, 223) → world **(10789.86, 426.84)**, **(10806.24, 426.84)**, **(10822.62, 426.84)**; stone hum pitch 0.85 → 0.99 → 1.13, volume rising |
| Heart reveal | `reveal_seconds` = 3.0 s | Heart (`assets/.../heart-of-forest-float.png`, 8 cells @6 fps, scale 0.23) rises **80 px** from socket **(10806.24, 387.78)** to peak **(10806.24, 307.78)**; sparkle sound; reduced motion freezes bob/animation but rise still occurs |
| Acquisition flight | `flight_seconds` = 2.0 s (linear) | Heart flies (arc +30 px; +6 px reduced) to ceremony + (23, −42). At **80%** the relic **registers** (`relic_forest_heart` saved) + pickup sound + pulse + double haptic |
| Relic panel | Modal, waits for Continue | **SACRED RELIC ACQUIRED** · **Heart of the Forest** · "The wisdom of nature resides within you." · slots **Forest** / **River** / **Mountain** (first lit with aura, other two darkened with lock glyphs — no status suffix text) · **1 of 3 Sacred Relics Discovered** · button **Continue**. During the panel the dialogue UI (including the skip button) is hidden; Continue/Esc/Enter/Space all advance |
| Wisdom dialogue | 5 lines (below) | Tay Yi perched fixed at altar (10846.56, 396.18); hero idle facing right; skip button now reads "Skip Dialogue" |
| Ending cinematic | Only via Continue (or debug) | 3 shots (§9.7), then chapter result |

Burmese panel strings: အထွတ်အမြတ် ရတနာ ရရှိပြီ · တောရဲ့နှလုံးသား ·
သဘာဝတရားရဲ့ ဉာဏ်ပညာဟာ သင့်ရင်ထဲမှာ ကိန်းအောင်းနေပြီ။ ·
တော / မြစ် / တောင် · အထွတ်အမြတ် ရတနာ ၃ ပါးအနက် ၁ ပါးကို တွေ့ရှိပြီ ·
button ဆက်ရန်.

**Skip behaviour (three distinct cases):**

1. Skip *before* Continue (Skip Story during the ceremony): straight to
   the chapter result — no ending cinematic, no wisdom dialogue — but
   the relic still registers (§8.3).
2. Skip of the wisdom dialogue *after* Continue: the ending cinematic
   still plays.
3. The relic modal itself cannot be skipped: the dialogue panel and its
   skip button are hidden, and Esc/Enter/Space trigger Continue.

**Wisdom dialogue (after Continue):**

1. **Tay Yi:** "The Heart of the Forest has chosen you, young
   alchemist." — ဇော်ဂျီလေးရေ၊ တောရဲ့နှလုံးသားက မင်းကို ရွေးချယ်လိုက်ပြီကွဲ့။
2. **Zawgyi:** "I can feel its warmth. What is this power?" — သူ့ရဲ့ အနွေးဓာတ်ကို ကျွန်တော် ခံစားရတယ်။ ဒါ ဘာအစွမ်းလဲဟင်။
3. **Tay Yi:** "It is not power, but the wisdom you have earned through
   your journey." — ဒါ အစွမ်းမဟုတ်ဘူးကွဲ့။ မင်းရဲ့ ခရီးတစ်လျှောက် ရရှိခဲ့တဲ့ အသိပညာပဲ။
4. **Tay Yi:** "Two sacred relics remain. Your next destination lies
   beyond the forest, where the Sacred River flows." — အထွတ်အမြတ် ရတနာနှစ်ပါး ကျန်သေးတယ်။ မင်း ဆက်သွားရမှာက ဒီတောအလွန်မှာ မြင့်မြတ်တဲ့မြစ် စီးဆင်းရာအရပ်ပဲကွဲ့။
5. **Zawgyi:** "Then my journey has only just begun." — ဒါဆို ကျွန်တော့်ခရီးက အခုမှ စတာပဲ။

### 9.7 Ending cinematic and chapter result

The ending (`ending_story.gd`, **18 s total**, fresh overlay over the
frozen run; sanctuary music fades out over 0.45 s on exit):

| # | Image (`assets/cinematics/chapter-01/ending/`) | Caption (EN) | Burmese | Seconds |
|---|---|---|---|---:|
| 1 | `forest-ending-01-blessing.jpg` | The forest had entrusted Zawgyi with its ancient wisdom. | တောအုပ်ကြီးက သူ့ရဲ့ ရှေးဟောင်းဉာဏ်ပညာကို ဇော်ဂျီထံ အပ်နှံခဲ့တယ်။ | 5 |
| 2 | `forest-ending-02-departure.jpg` | With the first sacred relic in his possession, he journeyed beyond the familiar forest. | ပထမဆုံး အထွတ်အမြတ်ရတနာကို ရရှိပြီးနောက် ဇော်ဂျီဟာ ရင်းနှီးနေကျ တောအုပ်အလွန်ကို ခရီးဆက်ခဲ့တယ်။ | 6 |
| 3 | `forest-ending-03-sacred-river.jpg` | Beyond the mountains, the Sacred River awaited, guarding secrets lost to time. + title **Chapter II — The Sacred River** (fades in 3.4–5.3 s) | တောင်တန်းတွေအလွန်မှာ မြင့်မြတ်တဲ့မြစ်က ခေတ်အဆက်ဆက် ပျောက်ကွယ်ခဲ့တဲ့ လျှို့ဝှက်ချက်တွေကို စောင့်ရှောက်ရင်း ဇော်ဂျီကို စောင့်ကြိုနေခဲ့တယ်။ + အခန်း ၂ — မြင့်မြတ်သောမြစ် | 7 |

**Chapter result panel:** CHAPTER I · Himavanta Forest · CHAPTER
COMPLETED · Heart of the Forest Acquired · **Journey time** (`mm:ss`
from chapter ticks at 60 Hz across retries, including the chapter
intro, dialogue and discovery; excluding opening/ending stories,
pause, suspension and the stopped fall presentation) · **Deaths** ·
**Trials completed** (n/3) · "Chapter II — Sacred River: Coming Soon" ·
buttons **Replay Chapter** (full restart, §8.2) / **Main Menu**.
Burmese: အခန်း အောင်မြင်စွာ ပြီးဆုံးပြီ · တောရဲ့နှလုံးသားကို ရရှိပြီ ·
ခရီးကြာချိန် · သေဆုံးအကြိမ်ရေ · ကျော်ဖြတ်ခဲ့သော စမ်းသပ်မှုများ ·
အခန်း ၂ — မြင့်မြတ်သောမြစ် မကြာမီ လာမည်. Statistics stagger in
(time, deaths, trials, then relic count); a debug run adds a
"Debug run statistics" label and shows only the current session's
counters.

### 9.8 Dialogue system, dispatch order and trial banners

`main.gd._dispatch_story()` runs each tick (before stepping and again
after render) and **freezes the simulation** whenever a story beat is
active or due, in priority order:

1. **Tay Yi visits** (0–4) — checked first; a due visit wins over the
   Guardian even if the player jumped past both. If a trial banner is
   still playing, physics stays frozen until it exits (the Guardian
   branch instead frees the banner immediately).
2. **Stone Guardian** (§9.4).
3. **Relic discovery** (§9.6).

All require the player **grounded**. Pause hides and freezes the
banner; the single skip button reads "Skip Story" during approaches
and ceremonies and "Skip Dialogue" once speech starts (and is hidden
entirely during the relic modal, §9.6). `_begin_*` clears inputs/pads,
hides the HUD and dips music; the triggering press is held until
release so it cannot leak into movement on resume. Camera freezing
ownership differs per beat (§14.2).

`dialogue.gd` mechanics: panel fade/rise 0.24 s (rise suppressed under
reduced motion); typewriter at **34 shaped-break characters/second**
(instant under reduced motion); one 150–200 ms voice blip per
0.25–0.36 s at −14 dB on the Dialogue bus during reveal (never under
reduced motion, never headless); advance = Space/Enter/KP-Enter/Right/
joy-A/tap/click — first press completes the line, second advances
(0.16 s cooldown); Esc/joy-B/skip-rect closes as skipped (0.09 s fade;
normal close 0.16 s). Speaker colours: hero gold, Tay Yi `#95f3cf`,
Guardian `#ffd3ad`; portrait cross-fade 0.16 s. `close()` is a no-op
while the skip button is hidden (the relic modal guard). Panel height
reserves 162 px (EN) / 177 px (my).

**Trial banners** (`trial_banner.gd`): float-in (0.18 s fade + 0.22 s
slide), 0.25 s delay, divider reveal 0.42 s, hold **1.85 s
(introduction) / 1.55 s (completed)**, fade 0.35 s — total ≈2.87 s /
2.57 s. Courage uses sunlight gold, Trust turquoise, Determination warm
copper. Completed trials include the translated "Checkpoint Activated"
line and (motion enabled, tier > 0) an 8-particle divider burst.

| Stage | Intro title | Intro subtitle | Completion text |
|---|---|---|---|
| I | TRIAL I — COURAGE (စမ်းသပ်မှု ၁ — သတ္တိ) | Beyond the Fear (အကြောက်တရားကို ကျော်လွန်၍) | Trial of Courage Completed (သတ္တိစမ်းသပ်မှုကို ကျော်ဖြတ်နိုင်ပြီ) |
| II | TRIAL II — TRUST (စမ်းသပ်မှု ၂ — ယုံကြည်မှု) | The Uncertain Path (မရေရာသော လမ်းခရီး) | Trial of Trust Completed (ယုံကြည်မှုစမ်းသပ်ချက်ကို ကျော်ဖြတ်နိုင်ပြီ) |
| III | TRIAL III — DETERMINATION (စမ်းသပ်မှု ၃ — ဇွဲလုံ့လ) | The Will to Rise (ပြန်ထမည့် စိတ်ဓာတ်) | Trial of Determination Completed (ဇွဲလုံ့လစမ်းသပ်မှုကို ကျော်ဖြတ်နိုင်ပြီ) |

## 10. Visual atmosphere

Everything in this section is **presentation-only**: it reads simulator
snapshots, keeps its own seeded RNGs and bounded counts, is gated by
the effects-quality tier and reduced motion, and never modifies
simulation, collision, rewards or the policy contract.

### 10.1 Camera (`camera_controller.gd`, `ResponsiveCamera`)

`forest.gd` feeds targets via `set_follow_target(feet, vx, grounded,
speed, snap)`; the camera smooths in its own `_process` (position
11/s, look-ahead 4.5/s, zoom 9/s exponentials; Δ scaled by playback
speed). Zoom derives directly from the effective viewport
(`canvas_items` + `expand` ⇒ no double scaling). Hero height is 82
world px; the hero-height ratio is aspect/touch dependent (aspect
<0.9 → 0.25; touch ≥2.3→0.25, ≤1.45→0.24, else 0.275; desktop
≤1.45→0.24 else 0.22). Visible height = `clamp(82/ratio, 460/aspect,
540)`; minimum visible width 460 px. Look-ahead is 6.5% of visible
width while moving (never under reduced motion); dead zones X 0.8%, Y
0.5 px; ground anchor at 78% screen height, holding through jumps and
tracking drops beyond 24 px (unless reduced). Victory zoom ×1.12 over
0.9 s exists for **classic Goal only**; the relic discovery uses
×1.04. Snaps occur on episode start/reset, human respawn and intro
activation. Camera *freeze* stops follow logic only — explicit tweens
(dialogue pans, discovery framing) still move the camera (§9.8).

### 10.2 Parallax (`parallax_controller.gd`, `scenes/forest.tscn`)

Six backdrop sheets live on two non-following `CanvasLayer`s
(`DistantBackground` −2, `MidgroundBackground` −1) and are positioned
in code each frame — not by engine parallax scrolling. Travel is
`Vector3(horizontal, vertical, zoom-influence)`, applied after the
camera; each sheet is scaled to `Sim.HEIGHT / texture_height`, and in
story play ForestNear and MountainsTemple repeat in the same direction
with `forest_join.gdshader` blending 150 px and 380 px respectively at
the joins. Only `FoliageFrame` (Parallax2D 1.15, z30) and the
`foreground.gd` ferns (Parallax2D 1.12, z20, tint `#274A3C`,
α0.4–0.6, hidden under reduced motion) use engine parallax.

| Layer | x | y | zoom influence | Asset (`assets/backgrounds/`) |
|---|---:|---:|---:|---|
| `DistantBackground/Sky` | 0.05 | 0.00 | 0.00 | `sky.png` (+ flock groups, cloud wisps) |
| `DistantBackground/MountainsFar` | 0.15 | 0.00 | 0.00 | `mountains-far.png` (+ `FlockLayer`) |
| `DistantBackground/MountainsTemple` | 0.30 | 0.05 | 0.00 | `mountains-temple.png` (join 380 px) |
| `MidgroundBackground/CanopyMist` | 0.50 | 0.10 | 0.10 | `canopy-mist.png` (+ haze banks) |
| `MidgroundBackground/CanopyTeal` | 0.65 | 0.15 | 0.20 | `canopy-teal.png` (+ haze banks) |
| `MidgroundBackground/ForestNear` | 0.78 | 0.30 | 0.40 | `forest-near.png` (join 150 px, `WaterfallLayer`) |

**Parenting rule:** layer-bound effects must be parented into the layer
sheet — flocks under `DistantBackground/MountainsFar/FlockLayer`,
waterfalls under `MidgroundBackground/ForestNear/WaterfallLayer` (full
CanvasLayer paths, no fallback).

### 10.3 Terrain construction

`terrain/terrain_renderer.gd` builds one complete-platform sprite per
segment, uniformly scaled so its measured walkable surface lands
exactly on `[left, right] × feetY` (z_index 2, linear-with-mipmaps
filter). `apply_quality()` is a deliberate no-op.

| Art | File (`assets/terrain/platforms/`) | Source size | Surface L–R px | Surface Y px |
|---|---|---|---|---:|
| platform-01 | `platform-01-forest-entrance.png` | 1050×960 | 18–1033 | 209 |
| platform-02 | `platform-02-rocky-trail.png` | 1088×913 | 19–1069 | 147 |
| platform-03 | `platform-03-root-sanctuary.png` | 1130×864 | 10–1120 | 120 |
| platform-04 | `platform-04-alchemist-sanctuary.png` | 1275×768 | 7–1267 | 171 |

Story segment art order (`STORY_ART`, P01→P17):
**01, 03, 04, 02, 01, 03, 04, 02, 03, 01, 02, 04, 03, 02, 01, 03, 04**.
Fragile segments render only up to `right − 120` (the crumbling span is
drawn by `hazard_view.gd` from `assets/traps/forest/`). P11's lookout
tree (§2.4) sits under Platforms at depth 1, behind ground (2), hazards
(3) and the hero (4).

**Final segment (P17) special construction:** the primary platform-04
sprite is fitted to the first **720 px** only (original art density);
four approach pieces (art 01, 02, 03, 01) continue; then a mirrored
platform-04 section and the **sacred sanctuary** painting
(`assets/platforms/forest/platform-sacred-sanctuary.png`, 1276×768)
meet at **x = 10556.76**. Both use source columns [145, 1267) at scale
**0.42**, grass line y=171 → world y=405. The altar anchor is
**(10806.24, 405)**. This is visual only — P17 collision, encounter
distances and HUD progress are unchanged, and no policy migration was
needed (classic observations are unaffected). The sanctuary painting
has 97 transparent rows above the artwork; its altar spans roughly
y 98–294 source px (82 world px). Debug drawing: `ZAWGYI_TERRAIN_DEBUG=1`.

**Retired modules (do not re-enable):** `terrain/terrain_segment.gd`,
`terrain_theme.gd`, `terrain_decor.gd` (headers mark them
reference/recovery only; their assets now live under
`raw_assets/terrain/unused/`), and `platform_decor.gd`, which builds
decor then forces `visible=false` — its grass/moss/vine assets ship
but render nothing (§17).

### 10.4 Scenery props (27, non-colliding)

`story_forest.gd` `PROPS`: `[platform_idx, offset_from_left, texture,
full_canvas_height_px, mirrored]`, placed at
`(platform_left + offset, surfaceY)` and scaled by alpha-base fraction,
plus a soft shadow. Props have **no collision or simulation input**.
Glow: stone lanterns gold (`ffd076`, r36, flicker 5.2, no motes),
mushrooms mint (`63ffe1`, r26, 3 motes), arch/ruins warm (`ffdf93`
α0.3, r66, 6 motes); fallen logs and guardian statues have no glow.
Import limits: 192 px mushrooms, 320 lanterns, 512 other props.

| Platform | World x (y = surface) | Prop | Height | Mirrored |
|---|---|---|---:|---|
| P01 | 338 (420) | stone lantern | 82 | no |
| P01 | 430 (420) | mushrooms | 34 | no |
| P02 | 800 (405) | fallen tree | 118 | no |
| P02 | 935 (405) | mushrooms | 42 | yes |
| P03 | 1357 (420) | ancient archway (= Courage gate / visit-1 trigger) | 192 | no |
| P03 | 1442 (420) | stone lantern | 74 | yes |
| P04 | 1792 (395) | ruined pillars | 127 | no |
| P05 | 2260 (420) | fallen tree | 102 | yes |
| P06 | 2868 (390) | ruined pillars | 156 | yes |
| P07 | 3545 (410) | mushrooms | 44 | yes |
| P08 | 3941 (366) | guardian statue | 125 | no |
| P09 | 4482 (394) | mushrooms | 39 | no |
| P10 | 4778 (360) | ruined pillars | 132 | no |
| P12 | 5835 (377) | guardian statue | 146 | yes |
| P13 | 6295 (412) | stone lantern | 85 | no |
| P14 | 6694 (370) | ancient archway | 210 | yes |
| P15 | 7172 (408) | guardian statue | 138 | no |
| P16 | 7482 (360) | stone lantern | 95 | yes |
| P17 | 8113 (405) | stone lantern | 76 | no |
| P17 | 8326 (405) | fallen tree | 103 | yes |
| P17 | 8438 (405) | mushrooms | 30 | no |
| P17 | 8685 (405) | stone lantern | 65 | yes |
| P17 | 9138 (405) | ruined pillars | 112 | no |
| P17 | 9228 (405) | stone lantern | 81 | yes |
| P17 | 9378 (405) | ancient archway | 204 | yes |
| P17 | 9778 (405) | ruined pillars | 149 | yes |
| P17 | 10018 (405) | stone lantern | 94 | no |

Prop textures: `assets/forest/prop-*.png` and
`assets/interactive/checkpoints/checkpoint-shrine.png`.

### 10.5 Atmosphere profiles per trial (`forest_atmosphere.gd`)

The story atmosphere layer **replaces** the legacy butterflies,
fireflies, mist, sun-rays and waterfall particles in rendered story
scenes (it never runs in the simulator or headless bridge). Birds,
clouds, petals and leaves still come from `forest_ambience.gd`; classic
and headless scenes retain the original ambience. A profile is a
`Vector4(wind, sunlight, shade, haze)`; boundaries blend sequentially
over **440 px** (`smoothstep(start−220, start+220, x)`) at
`STARTS = [0, 1357, 3319, 5705, 8028]` — the same x positions as the
music boundaries (§11.3).

| Section | Start x | Wind | Sunlight | Shade | Haze | Character |
|---|---:|---:|---:|---:|---:|---|
| Entrance | 0 | 0.55 | 1.00 | 0.18 | 0.05 | Warm daylight, gentle breeze, golden butterflies |
| Courage | 1357 | 0.94 | 1.15 | 0.33 | 0.00 | Strong golden highlights, livelier plants |
| Trust | 3319 | 0.46 | 0.48 | 0.52 | 1.00 | Turquoise haze, mystical butterflies, fireflies |
| Determination | 5705 | 1.30 | 0.72 | 1.00 | 0.28 | Deepest canopy shade, strongest leaf drift |
| Sanctuary | 8028 | 0.30 | 1.08 | 0.18 | 0.48 | Quiet wind, golden shafts, emerald accents |

Derived behaviour:

- **Wind:** shader value `p.x·(1+0.58·gust)`,
  `gust = smoothstep(0.71,1.0, sin(0.77t)·cos(0.24t))`, applied to the
  rooted-wind shader (foreground ferns + flower patches), the hanging
  foliage-join shader, and ambience leaf/petal gravity
  (`forest_wind.gdshader`). The wind *audio* level follows
  `profile(x).x·0.13` (§11.4).
- **Sunlight/shade:** `forest_light.gdshader` light shafts (352×480
  ColorRects every 560 px, y=−50) scale with sunlight; shade deepens
  the canopy.
- **Haze:** 12 mist sprites (6 per canopy layer) with the edge-faded
  haze shader, tinted `fff4cf → 69ffec` by `p.w`, alpha 0.135 at full
  Trust haze.
- **Waterfalls:** four shader ribbons (`forest_water.gdshader`, bend
  −0.44/−0.64/+0.46/+0.47) plus 8-frame splash puffs @6 fps on
  ForestNear and MountainsTemple, repeating with their parent artwork.
- **Insects:** six-cell butterfly sheets
  (`assets/creatures/butterflies/butterfly-golden.png` @12 fps,
  `butterfly-mystic.png` @10 fps) rest near flower patches and lift
  away from the hero; fireflies (`assets/effects/environment/
  firefly-glow.png` @3 fps) cluster at ruins, mushrooms, shrines
  (gold halo) and the altar (teal `72ffbe` halo beyond x=8028).
  Medium/High draw up to 5/10 butterflies and 10/20 fireflies (own
  seeded RNG, seed 74231, viewport-culled).
- **Quality gate:** the layer is active only when
  `¬reduced ∧ tier ≥ MEDIUM`; Low or reduced motion keeps static
  plants and sacred glows and disables the animation. Classic scenes
  instead use the legacy ambience (§10.6).

Dynamic lighting is baked into the paintings plus the shader shafts
above — there is no `Light2D` shadow system, and terrain paintings
remain static under the wind (only rooted patches, hanging foliage
and ferns sway). Waterfall alignment while scrolling still needs
visual review, especially at the two-step cascade (§18).

### 10.6 Classic ambience and particle FX

`forest_ambience.gd` (classic configuration, own RNG): 44 gold + 18
pale-green fireflies, 16 petals / 12 leaves, 4 mist bands
(y 300/372/452/508), 5 sun-ray holders @18°, 4 cloud wisps, 2
butterflies, and 2 distant flocks (§10.7). Classic waterfalls sit at
`FALLS=[(148,378),(1290,278)]` on `forest-near.png`, rooted under
`ForestNear/WaterfallLayer`, with 22 streak particles, a mist puff and
8 splash sparks; `forest.gd` `FALLS_X=[148, 1290]` drives classic
proximity audio (§11.4).

Particle budgets come from `fx_config.gd` tiers (LOW/MEDIUM/HIGH =
0/1/2, default Medium, seeded RNG `0x5EED+20261226`): ambient
particles [10, 26, 44], petals [4, 10, 16], mist layers [1, 3, 4],
sun-rays/wildlife/decor at ≥MEDIUM, hero particles [6, 12, 20],
particle scale [0.7, 1.0, 1.25], glow alpha [0.4, 0.7, 1.0], wind
strength 14. `hero_fx.gd` provides staff glow/sparks, run dust, burst,
magic burst, trail, a 0.7 s ring pulse and 0.16 s squash (budgets
scale with tier, ×0.4 reduced, ×1/speed); `stone_fx.gd` provides the
stone halo (120 px pulsing), orbiting sparks [6, 14, 22] and the
celebrate ring (0.5→3.2× over 0.9 s). Procedural textures are cached
by `fx_textures.gd` (soft disc/glow 64², spark 6², mist puff 256×64,
petal 10×7, frond sprig 96²).

### 10.7 Distant flock (ambient wildlife)

Two flocks under `DistantBackground/MountainsFar/FlockLayer`:
`AnimatedSprite2D` "fly" 6 fps over `assets/creatures/
flock-frame-0..3.png` (485×152), scales 0.16/0.12, drift 14–20 px/s
rightward with bobbing (y clamped 60–170, wraps). Gated by wildlife
tier ∧ ¬reduced (reduced pauses flapping). Tay Yi is a story character
(`scenes/songbird.tscn`), never ambient wildlife (§9.3).

## 11. Audio design

There is **no autoloaded AudioManager** and no `[audio]` section in
`project.godot`. The system has three layers: a bus layout resource, a
persistent mix node owned by `main.gd`, and scene-local players owned
by their scenes (`forest.tscn`, hazard view, impact controller,
dialogue, guardian, relic, story player). See `godot-game/AUDIO.md`
for the audio audit notes. All 46 files under `godot-game/assets/audio`
decode; none were edited for this document.

### 11.1 Bus layout and settings

`godot-game/default_bus_layout.tres`: `Master` (bus 0) with an
`AudioEffectLimiter` (ceiling **−1.0 dB**, threshold 0.0 dB), and five
buses sending to Master.

| Bus | Settings key (`user://settings.cfg` `[game]`) | Default | Notes |
|---|---|---|---|
| Master | `master` | 1.0 (linear) | Also muted when backgrounded |
| Music | `volume` | 1.0 | Also muted by the separate `music` bool (on by default) |
| Ambience | `ambience` | 1.0 | Multiplied by the duck factor (§11.2) |
| Sound Effects | `effects` | 1.0 | |
| Dialogue | `dialogue` | 1.0 | |
| UI | shares `effects` | 1.0 | Used by the slider-preview player and UI chimes |

Levels are applied **linearly** (`set_bus_volume_linear`, clamped
0–1) and take effect immediately; the audio settings panel has five
sliders (Master, Music, Ambience, Sound Effects, Dialogue) plus the
music on/off toggle. Moving a slider previews the stone-pickup clip on
that bus at −18 dB. There are no UI click sounds (button feedback is
visual only). Headless runs never enable the mixer
(`audio_mix.gd` `enabled=false`, `configure()` early-returns).

### 11.2 The mix node (`audio_mix.gd`)

`main.gd` instantiates `audio_mix.gd` once at the game root
(`main.gd:110`), calls `mix.setup($Music)` (non-headless only), which
reuses the `Music` player from `scenes/main.tscn`, puts it on the Music
bus, and creates **two spare music decks** and **two progression-cue
players** (Sound Effects bus). `configure(settings, background,
freeze)` applies bus levels, mutes Master when backgrounded and Music
when the toggle is off, and pauses decks; on **web** the mix waits for
the first input gesture before playing (`waiting_for_gesture`). The
mixer and the score survive forest respawns; leaving a scene frees its
local players.

- **Crossfade:** `CROSSFADE = 4.0 s`. Deck gains move linearly toward
  1/0 at `delta/4.0`; deck volume =
  `db_to_linear(trim) · gain · duck · ending` (see §11.3).
- **Ducking:** a single `duck` factor moves at 1.4/s toward **0.44**
  during dialogue/ceremonies/intros/endings
  (`mix.ducked = true`), toward **0.68** while a progression accent is
  sounding, else 1.0. Duck multiplies both music deck volume **and**
  the Ambience bus level. `_restore_music(fade=false)` snaps duck to
  1.0 (chapter end, intro cancel); `fade=true` releases at 1.4/s
  (conversation finish, intro finish).
- **Accents:** `accent(stream, db)` plays a one-shot on a free cue
  player and sets `emphasis` to the stream's full length (drives the
  0.68 duck). Used for checkpoint, trial-complete, ability-unlock and
  chapter-complete cues (default −8 dB; trial-complete −10 dB;
  chapter-complete −7 dB).
- **Ending fade:** `exit_seconds` (0.45 s for the ending cinematic)
  ramps an `ending` gain to 0; `clear_events()` then stops decks and
  cues so a finished cinematic cannot regain volume on the result
  screen.
- **Known quirk:** `_process` early-returns while paused or with no
  active deck, freezing duck/emphasis decay across a pause until the
  next `configure()` (§17).

### 11.3 Music — one track per section

`main.gd:102-112`: a menu loop plus a 5-track score. Human Play follows
the atmosphere boundaries (§10.5); Watch AI and the menu keep the menu
loop at −12 dB; the opening story plays the entrance track at −9 dB.

| Idx | Track (`assets/audio/music/`) | Starts (world x) | Trim | Tail silence |
|---|---|---|---:|---:|
| 0 | `music-forest-entrance.ogg` | 0 | −9 dB | 0.0 s |
| 1 | `music-trial-courage.mp3` | 1357 | −17 dB | 2.25 s |
| 2 | `music-trial-trust.mp3` | 3319 | −17 dB | 1.08 s |
| 3 | `music-trial-determination.mp3` | 5705 | −17 dB | 2.75 s |
| 4 | `music-sacred-sanctuary.mp3` | 8028 | −17 dB | 1.87 s |

`_update_score()` switches forward at the boundary and requires
**120 px of backtrack** beyond it before switching back (hysteresis;
note the atmosphere blend is 440 px, so audio and visuals can disagree
mid-transition — §17). Loop handling is manual and baked-tail aware:
when playback reaches `length − 4.0 − tail`, the same stream is
`track()`ed again on a spare deck so the crossfade overlaps the tail;
re-selecting a still-playing stream reactivates it (a crossfade can
reverse). The five tracks last 117–125 s. MP3 RMS measures ≈−12 dB vs
≈−20 dB for the entrance OGG (hence the different trims); some decoded
peaks exceed full scale, and Trust also starts with ≈1.17 s of silence
— overlap does not guarantee beat alignment or repair source
distortion (`AUDIO.md`). The menu loop is
`assets/audio/zawgyi_himavanta_background_loop.mp3` (−12 dB base;
runtime `loop=true` since its import is `loop=false`).

### 11.4 Environmental ambience loops

All loops use `PLAYBACK_TYPE_STREAM` on the Ambience bus. Story and
classic use different sources:

| Loop | Story | Classic |
|---|---|---|
| Birds / forest | `assets/audio/ambience/ambience-forest.ogg` (60 s) at **−15 dB** const | `assets/audio/effects/zawgyi_birds_loop.mp3` at −24 dB const |
| Wind | `assets/audio/ambience/ambience-wind.ogg` (30 s, new player), linear level → `profile(x).x·0.13` (max ≈0.169), smoothed `1−exp(−2.5Δ)` | — (none) |
| Waterfall | `assets/audio/ambience/ambience-waterfall.ogg` (20 s) on an `AudioStreamPlayer2D` (`max_distance=1200`) following the nearest projected splash; level `0.45·(1−smoothstep(0,420,d))` | `assets/audio/effects/zawgyi_waterfall_loop.mp3`, −30→−10 dB within 420 px of falls at x=148/1290 |
| Stone hum | `assets/audio/effects/zawgyi_stone_hum_loop.mp3`, −30→−12 dB within 260 px of the goal, plus a sanctuary ramp `0.45·smoothstep(5705,7848,x)` | Same proximity rule |

The three OGG ambience imports are `loop=true`; the classic MP3 loops
get runtime `stream.loop=true` (their imports say `loop=false`).
Proximity positions/volumes are smoothed exponentially; there is no
panning beyond the 2D waterfall player. In story mode the old
WaterfallLoop player is skipped entirely.

### 11.5 Gameplay, progression and dialogue sounds

Forest one-shots (in `forest.tscn`, 15 SFX players + 3 loop players;
bus Sound Effects for SFX, Ambience for loops) are gated by
`_can_play()` — silent headless, at Watch speed ≠1, and during the
intro (except walk-in footsteps at −12 dB). Volumes are 0 dB by
default except story swaps (BoltCast −4 dB, BoltImpact −9 dB);
Jump/Land/BoltCast/BoltImpact pitch varies by an unseeded ±4%.

| Trigger | Sound (asset) | Notes |
|---|---|---|
| Jump / land / skid / footsteps | `assets/audio/effects/zawgyi_jump/land/skid/footstep.mp3` | Skid on velocity sign flip; footsteps every 14 grounded ticks (classic) or walk frames 1/3 (story); landing burst+shake when previous vy>300 |
| Gap cleared | `zawgyi_gap_cleared.mp3` | On crossing a gap credit threshold |
| Falling whistle + fall | `zawgyi_falling_whistle.mp3` (≥10 airborne steps ∧ vy>20, once) + `zawgyi_fall.mp3` | Gap-death cinematic (§12.7) |
| Episode start / timeout | `zawgyi_episode_start.mp3` / `zawgyi_timeout.mp3` | First step; classic/combat timeout |
| Cast / impact / defeat | `assets/audio/sfx/combat/arcane-bolt-cast.wav`, `arcane-bolt-impact.wav`; `assets/audio/sfx/enemies/enemy-defeat.wav` | Story swaps replace the classic `assets/audio/effects/BoltCast/BoltImpact/EnemyDefeat.wav` |
| Enemy alert | `assets/audio/sfx/enemies/forest-spirit-alert.wav`, `naga-alert.wav` | One shared voice per type, 2 s cooldown; Naga stays silent during the Guardian scene |
| Trap warning / collapse / boulder | `assets/audio/sfx/traps/crumbling-warning.wav`, `platform-collapse.wav`, `boulder-impact.wav` | Warning voice at base −9 dB (caller passes 0), pitch .96–1.04, ≥120-tick cooldown, only when visible+audible. **Measured RMS ≈ −36 dB — unusually quiet; check on phone speakers** (`AUDIO.md`). Boulder rumble reuses the skid clip at pitch 0.48 |
| Player hit (contact death) | `assets/audio/sfx/player/player-hit.wav` before Fall cue | Spirit/bolt-hit material is synthesised from pitched transients (§4.7) |
| Checkpoint + trial complete | `assets/audio/sfx/progression/checkpoint-activate.wav` + `trial-complete.wav` played together via `accent()` (−8/−10 dB) | §8.1 |
| Ability unlock | `assets/audio/sfx/progression/ability-unlock.wav` | After Tay 0 (§9.3) |
| Guardian awakening | `assets/audio/sfx/progression/guardian-awaken.wav` | Gain ×0.45 (linear 0.45 on Sound Effects) |
| Relic reveal / acquired | `assets/audio/sfx/progression/relic-reveal.wav`, `relic-acquired.wav` | Sparkle/pickup cues at linear 0.65/0.58 in the ceremony; seal hum pitch 0.85/0.99/1.13 |
| Chapter complete | `assets/audio/sfx/progression/chapter-complete.wav` (−7 dB accent) | Result screen |
| Dialogue voices | `assets/audio/dialogue/dialogue-guardian.wav`, `dialogue-tay-yi.wav`, `dialogue-zawgyi.wav` | One 150–200 ms voice at a time on the Dialogue bus at −14 dB, pitch .96–1.04, every 0.25–0.36 s during reveal; instant reveal skips ticks |
| Stone pickup (classic Win) | `assets/audio/effects/zawgyi_stone_pickup.mp3` | The only Victory sound that actually plays — see the silent-players bug below |
| UI chime | `VictorySparkle` player reused via `_play_chime()` | **Silent** (no stream is ever assigned, §17) |

**Known bug (verified in code):** the `VictorySparkle` and
`VictoryFanfare` players in `forest.tscn` have **no stream assigned**
and no script assigns one, yet `forest.gd` plays them on the classic
Goal celebration (only Pickup sounds), during the fall-death fade, and
`main.gd._play_chime()` plays Sparkle at the intro 0.45 s mark and
after the walk-in (also permanently rebusing that node from Sound
Effects to UI for the episode). The assets exist
(`zawgyi_victory_magic_sparkle.mp3`, `zawgyi_victory_fanfare.mp3` —
fanfare is referenced nowhere) but are never loaded.

### 11.6 Audio lifecycle

`main.gd._audio()` runs on configure: decks are `stream_paused` while
frozen/backgrounded/waiting-for-gesture; cue players pause except the
result cue; every forest player's `stream_paused` follows the mix, and
forest processing is disabled when suspended or not running (terminal
presentation excepted). `_exit_tree()` stops music and all forest
audio. `_clear_screen()` stops/frees the forest on transitions, while
the persistent mix (and score) survives respawns — a respawn therefore
does not restart the current music track. Pause freezes duck decay
(§11.2 quirk).

**Bus-routing inconsistencies (documented, not fixed):** hazard
warning volume uses the caller's `db` parameter (always 0.0 from
`forest.gd`); the dialogue cue ignores the Dialogue bus; guardian/relic
hums sit on Sound Effects; the story-player cue has its own gain chain
(effects × 0.24, smoothed in/out). Bus sliders still work globally,
but per-bus intent is uneven, and the UI bus has effectively no
content (§17).

## 12. UI/UX design

UI is built in code over `scenes/main.tscn` with `fantasy.gd` helpers
(palette gold `#e8c987`, ivory `#f2e5cc`, muted `#bdb69d`, dark
`0c211bfa`, forest `17332aed`, edge `#b58c46`; `GAP=8`, `QUICK=0.11 s`,
`FADE=0.22 s`, `SAFE_MARGIN=(14,10)`). Buttons animate scale
(press 0.97, hover 1.01) over `QUICK`; panels fade/scale in (0.96→1).
All motion is instant under reduced motion. Low effects quality omits
banner/relic particles. The default font is the bundled Myanmar font;
`display_font()` selects Cinzel (Latin display) or Myanmar (Burmese) by
locale and weight, with zero letter-spacing for Burmese.

### 12.1 Gameplay HUD (Human Play)

- **Top-left banner:** level emblem (44 px breathing diamond, `"01"` at
  15pt optically centred) + `LEVEL 01` kicker (11pt) + `Himavanta
  Forest` (16pt, reduced from 19pt) + 150 px ornamental divider (reveal 0.55 s after
  0.08 s delay, shimmer 0.85 s) over a soft radial backdrop. The level
  name yields to the emblem when space is tight.
- **Top-centre:** `JOURNEY PROGRESS` label + `JourneyTrack` (width
  `clamp(hud.x·0.22, 168, 248)`) with milestone pulses at 25/50/75%,
  a luminous diamond marker, the stone destination glyph and a centred
  percent label. Progress ends at x=10348 (§9.5). Tween 0.25 s; idle
  breathe/shimmer are static under reduced motion.
- **Top-right:** Pause button; debug runs add a `DEBUG` tag.
- **Field-guide hint panel:** compact floating hint (auto-sized to text,
  max ~168 px content width, 7 px side / 4 px vertical padding, 4 px
  radius, no shadow, translucent forest-green with thin golden edge).
  Keyboard/controller: below the progress track with 14 px clearance.
  Touch: directly above the relevant pad with a small golden pointer.
  Entrance 230 ms fade + 4 px rise, exit 170 ms fade (golden confirmation
  pulse on success); reduced motion is instant. The HUD root ignores
  the mouse so Pause and pads stay reachable.
- Level-enter animation (fade + 8 px slide, 0.5 s) runs on Human entry,
  after the chapter intro, and on reduced-motion toggle in-game.

### 12.2 Mobile controls

`touch_pad.gd` draws custom discs (no StyleBox): left/right 102 px,
leap 126 px, attack 102 px (visible only after unlock, with a cooldown
ring), hit rect = diameter + 12 px, scaled by
`clamp(pads.h/540, 1, 1.35)` and safe width. Tracking is by
screen-touch index against pad rects; multi-touch works, dragging
between pads does not re-fire leap/attack, and released touches always
clear pads. Press animation 0.09 s scale→0.94, release 0.18 s; leap has
a 1.75 s breathe glow; fresh leap/attack presses emit a 0.42 s ripple
+ 4 particles (suppressed under reduced motion). Haptics: movement-pad
press 28 ms (classic fallback), successful jump 35 ms, accepted cast
35 ms (§4.7). Pads appear on touch devices and web; the full-screen
overlay is click-through (`MOUSE_FILTER_IGNORE`) so Pause stays
reachable. A rotate-device hint (native mobile only) shows in portrait:
full-screen dim with a phone icon oscillating ±90° (0.55 s tween loops,
static under reduced motion); on web, portrait handling lives in
`web/shell.html`.

### 12.3 Dialogue, banners, checkpoints, unlock and relic UI

- **Dialogue interface:** §9.8 (panel, typewriter, advance/skip,
  speaker colours, portraits; heights 162 px EN / 177 px my).
- **Checkpoint/trial:** one combined banner (§9.8) with the double
  haptic pulse; the shrine itself animates (§8.1).
- **Ability unlock:** after Tay 0 dialogue ends, a short staff-glow
  reveal (`field_guide.gd` UNLOCK hint, ≤100 ticks, cancelled at
  x ≥ 340 or on first cast) plus the unlock sound (§11.5).
- **Relic acquisition:** a full-viewport modal (§9.6) — dimmed
  background, safe-area-limited scrollable content, persistent
  footer with **Continue**; reduced motion suppresses zoom/shake/
  floating/motes/haptics. The three relic slots show Forest lit with
  aura and River/Mountain darkened with lock glyphs.
- **Chapter completion:** staggered statistics then relic count (§9.7).

### 12.4 Contextual tutorials (`field_guide.gd`)

The field guide reads human state after each step (only when trials are
enabled and the run is not debug/Watch AI/headless training; the bolt
need not be unlocked — MOVE/JUMP/HEIGHT are taught *before* the Tay Yi
unlock). Lessons retire only on success and survive respawns; only a
full chapter restart (`_reset_episode`) resets them. Intended order:
MOVE → JUMP → HEIGHT → Tay Yi visit 0 unlocks Arcane Bolt → UNLOCK
reveal → CAST → SHRINE/LEDGE/ENEMY. Arcane Bolt cannot fire before
that unlock (`arcane_bolt.gd` requires `unlocked`; debug/combat-bridge
overrides preserved). Only one hint shows at a time; last-device
switches are debounced ~0.3 s so hints do not flicker between
touch/keyboard/controller copy. Touch pads get the breathing golden
ring; it stops on successful input (confirmation pulse):

| Lesson | Retires when |
|---|---|
| MOVE | `vx ≠ 0` |
| JUMP | `vy < 0` (takeoff) |
| HEIGHT | 14 consecutive held-ascent ticks |
| CAST | a bolt is released |
| ENEMY | patrol #1 is dead or passed (`right + 24`) — only ever checks `enemies[0]` |
| LEDGE | the first fragile slab is passed |
| SHRINE | condition-based display (shrine 1 inactive ∧ within 300 px); no done-flag |
| UNLOCK | transient reveal after Tay 0 (above) |

The guide highlights the relevant touch pad / shows the matching key
hint for the last active input device (Touch: "Tap to cast"; Keyboard:
"Press F to cast"; Controller: the mapped button label, e.g. X/Square);
trial banners take priority and suppress display. Particle feedback
(`hero_fx.gd`, `forest_ambience.gd`, `fx_textures.gd`): run/landing dust
uses small soft earth-toned discs with damping and gradual fade (no
square sprites — `spark()` is now a soft disc); magic events use tiny
golden/emerald sparkles; counts and scales are reduced vs. before. This is the *only* in-game teaching for enemies and
fragile ground, so its coverage gaps (e.g. only patrol #1 for ENEMY)
are design-relevant (§17).

### 12.5 Pause, settings and menus

- **Pause:** P/Esc/Start or the HUD button (blocked during the chapter
  intro and when terminal; Esc during the intro skips it instead).
  Dialog shows Paused / Leave / Settings / Restart; focus-out
  auto-pauses and suspends audio. Opening pause first cancels a running
  intro and freezes the camera.
- **Settings:** language (English/Burmese), reduced motion, five audio
  sliders + music toggle (§11.1), effects quality (Low/Medium/High),
  and — from the menu — **Replay Story**. Settings persist in
  `user://settings.cfg` `[game]` (`language`, `reduced`, `music`,
  `master`, `volume`, `ambience`, `effects`, `dialogue`, `touch`,
  `speed`, `effects_quality`, plus campaign flags §8.3).
- **Menus:** landing screen with emblem aura, gold-sheen `ZAWGYI`
  title (Cinzel 53 / Myanmar 40), Play/Watch buttons appearing at
  0.55/0.65 s, utility buttons (≥56 physical px targets), illustrated
  menu forest backdrop with shader light overlay and motes
  (`menu_forest.gd`: fireflies 20, dust 16, leaves 4, embers 10), and
  per-button magic (files `menu.gd`, `menu_button.gd`, `menu_magic.gd`,
  `menu_type.gd`, `menu_gold.gdshader`, `menu_light.gdshader`;
  details in `PROJECT_CONTEXT.md` §9.5).
- **Modals:** dim `030e0b99`, ornamented frame, scrollable body +
  footer, enter scale 0.96→1; height fractions 0.85 (Policies) / 0.80
  (default) / 0.65–0.68 (Paused/Result). `_back()` is the dialog state
  machine.
- **Loading screen:** `loading.gd` (CanvasLayer 20) over the main
  scene — radial gradient, stone art, rotating halo, progress track;
  native threaded load, web shell tracking, safe-area aware (§14.1).
- **Accessibility:** reduced-motion toggle (pervasive: intro, dialogue,
  camera, haptics, particles, atmosphere), Burmese/English throughout
  via `TranslationServer` + `locales.gd` (139-entry dictionary in older
  docs; **256 unique keys** by current scan — §14.4), slider
  `accessibility_name`s, Tab focus traversal, ≥56 px menu targets,
  responsive layouts for desktop and compact widths.

### 12.6 Death and respawn transitions

- **Gap fall (0.9 s cinematic, `forest.gd`):** intro frames 01–02
  (0–0.2 s @10 fps), loop 03–06 (0.2–0.5 s, tilt to 8°, golden trail),
  fade (0.5–0.7 s, hero hidden), staging (0.7–0.9 s). Camera shake
  0–0.45 s in classic only (story uses an edge fade). Sounds:
  FallingWhistle + Fall at start. Skipped at playback speed ≠1 or
  under reduced motion (immediate retry). Assets:
  `raw_assets/zawgyi-fall-death-spritesheet.png` →
  `tools/process_fall_death_assets.py` →
  `assets/characters/zawgyi/fall_death.png`.
- **Contact death:** 0.07–0.09 s hold → recoil + 1.0 s lose clip under
  a 0.2 s veil; reduced motion keeps only a restrained 0.15 s cue.
- In Watch AI the result dialog is deferred until the fall presentation
  ends; `_reset_episode` cancels it.

### 12.7 Watch AI spectator UI (classic only)

Spectator dock (journey progress, steps, reward, current action,
Start/Pause, 1×/2×/4× speed cycle, Details), policy picker cards
(Compatible/Recommended captions, metric grids, malformed entries
disabled), and an inspector with Decision / History / Details tabs
(last observation and per-action values, recorded history plots,
run identity and recorded best/final evaluation). Dashboard refresh is
throttled (terminal or ≥12 steps since last); reward flashes on
change. Watch restart **keeps the selected policy**; changing policy
resets without the chapter intro. Details are in
`PROJECT_CONTEXT.md` §9.3; this UI never runs the story layout.

## 13. Reinforcement learning integration

### 13.1 Architecture

Python (`ai-training/`) owns all new training, evaluation coordination
and deployment export; Godot (`godot-game/`) owns Human Play, Watch AI
and the **only current simulator** (`scripts/environment.gd`). Python
never reproduces physics, rewards or encoding (AGENTS.md rule): it
drives one headless Godot process per agent through a JSON-lines
bridge. The game itself never imports Python, Node, databases or
network access; it loads JSON policies and plays greedily
(`policy.gd`, read-only).

```text
ai-training (train.py / learning.py / dqn.py)
   │  Bridge: one headless Godot process per agent
   │  JSON lines [slot, action]  ⇄  tools/bridge.gd
   ▼
godot-game/tools/bridge.gd ── two independent Sim instances
   slot 0 = training env      slot 1 = fresh greedy evaluation env
   │
   ▼  export (validated) → godot-game/policies/*.json → Watch AI inference
```

Two bridge modes exist:

- **Classic (default):** `Bridge()` — two classic simulators,
  contract `explicit-1` / `himavanta-01` / observation `v2` / reward
  `v2` / mapping `v1`, 6 actions, 8 features, 1200-step limit.
- **Combat-v1 (opt-in):** `Bridge(combat_v1=True)` — both slots run
  `Sim.new(Sim.STORY)` (default profile, bolt pre-unlocked, no
  cinematics), contract simulation `story-combat-v3`, level
  `forest_story`, observation/mapping `combat-v1`, reward still `v2`,
  12 actions, 67 features, 6000-step limit. Goal, fall (including
  hazard/enemy contact) or timeout ends an episode.

### 13.2 Classic observation, actions and rewards

Actions (IDs 0–5): Idle, Left, Right, Jump, Jump left, Jump right
(direction = `id % 3`, jump = `id ≥ 3`). The 8 observation features
(§6 of `PROJECT_CONTEXT.md`):

| # | Feature | Computation |
|---:|---|---|
| 0 | `x` | x / world_width |
| 1 | `gapDistance` | distance to next gap edge / 300, clamped [−1,1] |
| 2 | `gapWidth` | next gap width / 100 |
| 3 | `height` | (420 − y) / 220, clamped (always the 420 baseline) |
| 4 | `vx` | vx / 180 |
| 5 | `vy` | vy / 450, clamped |
| 6 | `grounded` | 1 or 0 |
| 7 | `goalDistance` | max(0, (goal − x) / world_width) |

Reward v2 (summed each step, simulator-computed): time cost −0.01;
signed displacement 0.05 × Δx; new grounded forward progress
+0.02 × Δnew (furthest-x high-water mark, cannot be farmed); jump
takeoff −0.5 (grounded-start steps only, §4.2); safely passing a gap
+4 once per gap per episode; goal +100; fall/timeout −40. These are
task-specific shaping rewards, not a proven policy-invariant scheme.

Q-learning state key (`Sim.key(obs)`): `near:<d/10>` when |gap distance|
≤120 px, else `far:<d/50>`; then width bucket (×3, 0–3), height bucket
((h+1)×4, 0–8), vertical-velocity bucket ((vy+1)×4, 0–8), grounded
(0/1). The full environment state also includes steps, rewarded gaps
and furthest progress — all absent from the observation — and binning
merges distinct situations, so the observation is **not guaranteed
Markov**; identical observations can have different futures. Higher
reward alone does not prove better gameplay; goal completion and step
efficiency must be checked separately.

### 13.3 Combat-v1 observation and actions (simulation only)

12 actions: the classic 6 plus Bolt, Bolt left, Bolt right, Jump bolt,
Jump bolt left, Jump bolt right (IDs 6–11 request a cast with the same
movement; requests during cooldown are discarded). The 67-value
observation (`environment.gd:295-309`):

- Indices 0–7: the 8 base features (normalised by story
  `world_width`; height still uses the 420 baseline).
- Indices 8–10: `facing`, cast `direction`, `cooldownTicks` (raw ticks
  0–36).
- Indices 11–58: 8 patrols in ROUTES order, each `dx, dy, hp, vx, vy,
  state` — raw pixels / px/s and detailed state ID 0–6 (relative to
  player feet; Spirit `at` is centre, Naga `at` is feet anchor).
- Indices 59–66: 2 bolt slots, oldest first, each `dx, dy, direction,
  remaining` (remaining = RANGE − distance), zero-padded when empty.

Reward is the unchanged v2 function: **no bonus for attacking, hitting
or defeating an enemy**. Snapshot `key` is `null` in combat mode. The
bridge provides partial observations: it omits dynamic hazard timers,
ledge phases/heights, thorn bounds and boulder state (§13.6).

### 13.4 Learners and training lifecycle (classic)

Two seeded, independent learners (`ai-training/learning.py`,
`dqn.py`): tabular **Q-learning** (α=0.1, γ=0.95, ε 1.0→0.05 ×0.997/
episode, immediate TD updates) and a hand-written NumPy **DQN**
(8→64 ReLU→64 ReLU→6 linear, input-major; replay 20000, batch 32,
update every 4 steps, target sync every 250 updates, Adam lr 0.001,
γ=0.99, ε ×0.995/episode; selected-action MSE gradient only). Neither
is Double DQN or policy-gradient, and neither guarantees stable
improvement.

`train.py` lifecycle: evaluate greedily (fresh slot-1 episode, first-
index ties, learner untouched) every 100 completed episodes by default
and at budget; **Best** starts at the first success and improves only
on a strictly faster success; stop after 5 consecutive
non-improvements *after* a success, or at budget. Final is saved at
automatic end; Manual only on `--manual-at` request. Warm starts
(`--load`) reload only table/weights — RNG sequence, ε, replay and
Adam moments all reset. Multi-agent runs (1/2/4/8) are independent
learners with private environments — not cooperative MARL. Full CLI
and output details: `PROJECT_CONTEXT.md` §12.

### 13.5 Existing trained policies

Only two tracked policy files exist (`godot-game/policies/`), both
converted legacy "best" policies on the **classic** contract. No combat
policy exists.

| File | Algorithm / kind | Training head | Greedy evaluation |
|---|---|---|---|
| `policies/q.json` (95,766 B) | q-learning / best, `Legacy AI-1 · run-b9772609…` | episodes 3400, seeds/steps null; **723 keys** × 6 | success, **500 steps**, reward 195.5 |
| `policies/dqn.json` (109,252 B) | dqn / best, `Legacy AI-1 · run-a4691274…`, `8x64:relu,64x64:relu,64x6:linear,input-major` | episodes 1000, steps 760893, seed null | success, **466 steps**, reward ≈190.18 |

Deployment contract (schema 1): files >16 MiB rejected; the embedded
contract must equal `Sim.CONTRACT` field-by-field (`"Incompatible
version"` otherwise); ordered features, six action IDs, Q-key format
and input-major 8–64–64–6 weights are validated by `policy.gd`.
Watch AI scans `res://policies` then `user://policies`; Random is the
baseline entry; imports are stored SHA-256-named under
`user://policies/`. No replay/optimizer state is ever exported.

### 13.6 Current gaps before story/combat RL training

The following are **verified code facts**, listed because the next RL
phase (after UI/UX polish, §15) must address them:

1. **Combat-v1 is simulation-only in shipped tooling.** `train.py`,
   `evaluate.py` and `export_policy.py` hard-code classic `Bridge()`;
   there is no `--combat` flag. Godot disables `load`/`infer` in combat
   mode, so greedy parity verification and export do not run for
   combat. The generic NumPy DQN dimensions are reusable only via a
   custom harness.
2. **No tabular path for combat:** snapshot `key=null` and no combat
   discretisation exists; Q-learning would need a new state key over
   67 features or a function approximator.
3. **Deployment stack is classic-hardcoded:** `policy.gd` validates
   exactly dims [8,64,64,6], 6-vector Q rows and the classic key regex;
   `learning.py` `parameters()` hard-codes the `8x64…` NETWORK string;
   Watch AI and the catalog use classic `Sim.new()` + 8 observations.
   A combat contract fails with "Incompatible version".
4. **Story observation v1 is only a proposal (inactive).** A future
   `forest_story` observation should add relative surface heights,
   thorn bounds, support flags, ledge phases/time remaining, and
   boulder offsets/velocities/phases/trigger occupancy/timers in fixed
   placement order. Today the 8 base features do not encode the next
   elevation: identical v2 inputs can mean a safe ledge or one about
   to collapse. The richer `observe_enemies_v2()` fields exist but feed
   no policy.
5. **Scale inconsistency:** base features are ~[−1,1] while enemy/bolt
   `dx, dy`, velocities, HP and raw cooldown ticks are unnormalised —
   a normalisation decision is owed before DQN training.
6. **Human profile is not in Python:** the bridge constructs only
   default-profile sims (instantaneous velocity, grounded-only jump,
   12-tick cast). Human Play's acceleration, coyote/buffer/release-cut
   and 9-tick cast mean a combat-trained policy would face different
   dynamics in Human Play and cannot drive a story Watch AI at all.
7. **Reward horizon:** combat reuses classic v2 reward with zero
   combat shaping over a 6000-step route; bolt use is rewarded only
   indirectly via survival/progress. Whether to add shaping is a design
   question for the next phase, not a bug.
8. **No combat RL tests:** parity/training/export tests cover classic
   only; nothing verifies a 67→12 DQN through the bridge.

Watch AI behaviour today is classic-only (§12.7): greedy playback at
1×/2×/4×, stopping on goal, fall or step 1200. Human gameplay and AI
simulation differ in layout, motion profile, enemies/hazards presence,
timer, goals and presentation (§1.4); the only shared core is the
deterministic step function and reward v2.

## 14. Technical architecture

### 14.1 Scenes and boot flow

`project.godot`: 960×540, stretch `canvas_items`/`expand`, landscape
(sensor, orientation 4), GL Compatibility renderer, main scene
`loading.tscn`, default texture filter nearest, `import_etc2_astc=true`.
No autoloads, no `[input]`, no `[internationalization]` section —
InputMap actions are created at runtime (§4.6) and localisation is
installed in code (§14.4).

| Scene | Structure |
|---|---|
| `scenes/loading.tscn` | Root `Startup` → `Loading` (CanvasLayer 20, `loading.gd`) |
| `scenes/main.tscn` | Root `Himavanta` (`main.gd`) → `Music` player + empty `UI` CanvasLayer; everything else built in code |
| `scenes/forest.tscn` | `DistantBackground` (−2) / `MidgroundBackground` (−1) sheets; `Ambience`; `Platforms`/`Decor`; `StoneFx`/`Stone`/`Zawgyi`/`HeroFx`; `Foreground`; `FoliageFrame`; `ParallaxController`, `Camera`; 18 `AudioStreamPlayer`s (15 SFX + 3 loops in story configuration) |
| `scenes/checkpoint.tscn` | Shrine actor (×3 per human run, §8.1) |
| `scenes/forest_spirit.tscn`, `forest_naga.tscn` | Patrol actor scenes (sprite heights 44/43 px) |
| `scenes/songbird.tscn` | Tay Yi actor (§9.3) |
| `scenes/stone_guardian.tscn` | Guardian actor, height 108 px (§9.4) |

Boot flow: `loading.gd` (radial screen, stone art, progress) →
threaded load of `main.tscn` (native) or shell-driven deferral (web,
`zawgyi-ready` event) → `main.gd._ready` installs locales, loads
`user://settings.cfg`, sets up the audio mix (unless headless), and
shows the menu. Play Game → opening story → Human Play (§9.1–9.3);
Watch AI → classic playback (§12.7).

### 14.2 System responsibilities and event flow

| System | File(s) | Responsibility |
|---|---|---|
| Simulator | `environment.gd` | Layouts, motion profiles, landing, hazards/enemy/bolt advance, rewards, observations, contracts, termination. `RefCounted`, no rendering |
| Hazards | `forest_hazards.gd` + `hazard_view.gd` | Thorn/ledge/boulder state (§7) and their sprites/debris |
| Patrols | `forest_patrol.gd` + `enemy_view.gd`, `forest_actor.gd` | Enemy state machines (§6), sprites, threat shader |
| Combat | `arcane_bolt.gd` + `bolt_view.gd` | Bolt state/timing (§5), cast/projectile rendering |
| Story world | `story_forest.gd`, `checkpoint.gd`, `forest_prop.gd` | Shrines, activation, respawn point, 27 props (§2.6, §8.1, §10.4) |
| Encounters | `main.gd` (`_dispatch_story`, `_visit_due`), `tay_encounter.gd`, `stone_guardian.gd`, `relic_discovery.gd`, `sacred_altar.gd`, `dialogue.gd`, `awakening.gd` | Grounded dispatch priority (Tay → Guardian → Discovery), camera/hero staging, dialogue, relic ceremony (§9) |
| Cinematics | `story_player.gd`, `opening_story.gd`, `ending_story.gd`, `chapter_intro.gd` | Illustrated shots, captions, chapter card, walk-in (§9.1–9.2) |
| Banners/guide | `trial_banner.gd`, `field_guide.gd` | Trial intros/completions (§9.8), contextual lessons (§12.4) |
| Presentation | `forest.gd`, `hero_fx.gd`, `stone_fx.gd`, `impact_feedback_controller.gd` | Snapshot rendering, hero/stone animation, transition SFX/FX, impact feedback (§4.4, §4.7) |
| Camera/parallax | `camera_controller.gd`, `parallax_controller.gd`, `foreground.gd` | Responsive zoom/follow (§10.1), sheet travel (§10.2) |
| Terrain | `terrain/terrain_renderer.gd` | Complete-platform sprites, P17 composite, lookout (§10.3) |
| Atmosphere | `forest_atmosphere.gd`, `forest_ambience.gd`, `fx_config.gd`, `fx_textures.gd` | Trial profiles, wind/light/haze/waterfall shaders, insects, classic ambience (§10.5–10.6) |
| Audio | `audio_mix.gd`, `default_bus_layout.tres`, `forest.gd`, `main.gd` | Buses, crossfades, ducking, per-section score, proximity loops (§11) |
| UI/input | `main.gd`, `fantasy.gd`, `controls.gd`, `touch_pad.gd`, `menu*.gd` | Menus, HUD, dialogs, settings, touch pads (§12) |
| Policies | `policy.gd`, `catalog.gd` | Contract validation, greedy inference, catalog (§13.5) |
| Bridge | `tools/bridge.gd`, `ai-training/bridge.py` | Headless JSON-lines protocol (§13.1) |
| Training | `ai-training/{train,learning,dqn,evaluate,export_policy,report}.py` | Learners, lifecycle, export, charts (§13.4) |
| Localisation | `locales.gd` | EN→my dictionary, `TranslationServer` install (§14.4) |

Key flows:

- **Human tick:** `main.gd._physics_process` gathers input
  (`controls.action()` → Sim IDs, with HUMAN_V2 held/buffered fields) →
  `_dispatch_story()` may freeze for an encounter (`encounter` flag,
  inputs cleared, HUD hidden, music ducked) → otherwise
  `env.step(action, …)` → `forest.render(env)` (presentation only) →
  shrine `advance()` → dispatch re-check. Journey ticks increment
  whenever running, not watching/suspended and not `chapter_done`
  (includes intro/dialogue/modal; excludes stories, pause, suspension,
  fall presentations).
- **Dialogue finish/skip:** `dialogue.gd` emits `closing` (host kills
  its sequence), then `dialogue_skipped`/`dialogue_completed`;
  `_conversation_finished` restores music (fade), unfreezes the camera
  (Tay: host-side before `encounter.cancel()`; Guardian/Discovery:
  inside `cancel()`), and holds input until the triggering press is
  released. HUD reappears via `_finish_intro()` after the opening Tay.
- **Respawn:** terminal `"Fall"` → `_respawn` increments deaths,
  `env.respawn(checkpoints.spawn)` (hazards reset, stationary at shrine
  or entrance), camera snap under veil (§8.2). Focus-out suspends and
  auto-pauses; `_clear_screen()` cancels the intro, disconnects web
  callbacks, stops/frees the forest and builds a fresh screen.

### 14.3 Configuration sources

| Concern | Source |
|---|---|
| Layouts, physics, rewards, observations, contracts | `environment.gd` constants |
| Hazard/enemy/bolt parameters | `forest_hazards.gd`, `forest_patrol.gd`, `arcane_bolt.gd` |
| Encounter triggers, dialogue text (EN source) | `tay_encounter.gd`, `awakening.gd`, `stone_guardian.gd`, `opening_story.gd`, `ending_story.gd`, `trial_banner.gd` |
| Burmese text | `locales.gd` `MY` dictionary |
| Shrine/prop placement | `story_forest.gd` (`SHRINE_PLATFORMS`, `PROPS`) |
| Altar/discovery geometry and timings | `sacred_altar.gd`, `relic_discovery.gd`, `terrain_renderer.gd` |
| Audio buses/levels | `default_bus_layout.tres`, `user://settings.cfg`, `audio_mix.gd`, `main.gd` score tables |
| Atmosphere profiles/quality | `forest_atmosphere.gd`, `fx_config.gd`, settings `effects_quality` |
| Project/render/input | `project.godot` (no `[input]`), `controls.gd` (§4.6) |
| Exports | `export_presets.cfg` (Web/Android/iOS/macOS/Windows/Linux → `../builds/<preset>/`) |

### 14.4 Localisation, fonts and web shell

`locales.gd` installs a static `Translation` (locale `my`) via
`TranslationServer` (idempotent, called from `loading.gd` and
`main.gd`); English is the source text and there are no `.po`/`.csv`
files. The dictionary currently holds **256 unique EN→MY keys**
(verified by scan; older documents stating 139 are stale). Fonts
(all OFL, shipped in `assets/fonts/`): `Cinzel.ttf` (Latin display),
`Cormorant.ttf` (serif/italic), `Myanmar.ttf` (Noto Myanmar). The web
shell (`web/shell.html`) mirrors the loading screen and provides
`zawgyiSafeInsets()`, `zawgyiDisplayPreferences(locale, reduced)`,
fullscreen helpers and the `zawgyi-ready`/`zawgyi-fullscreen` events.

### 14.5 Debug tools

Available in debug builds only, from the menu and the human pause
dialog (`OS.is_debug_build()`, additionally refused while watching, in
an encounter/story, or outside Paused in-game). Destinations:
Shrine 1/2/3, Courage, Trust, Determination, Sanctuary, Tay, Guardian,
Relic, Result, Ending. Each creates a fresh story scene: prior shrines
preset (no animation), visits preset, bolt unlocked, guide disabled,
campaign writes blocked (§8.4). Trial jumps include the introductory
visit; Sanctuary starts 240 px before the Guardian trigger; Relic runs
the full ceremony; Result jumps straight to the result panel; Ending
plays the ending cinematic from the completion state, then a debug
result showing only this session's time/deaths. Main Menu, Restart and
Replay Chapter leave the debug session. Known quirk: the Shrine 1 jump
leaves the respawn point at the entrance, so falling before shrine 1
activates respawns at spawn, not at the debug start (§17).

### 14.6 Asset organisation

Runtime assets live under `godot-game/assets/` (backgrounds ×9,
terrain platforms, traps, forest props, characters, creatures/effects,
cinematics, UI/font/branding, 46 audio files §11). Tracked files under
`assets/audio`: ambience 3 OGGs, dialogue 3 WAVs, effects 18 (classic
MP3s + 3 combat WAVs), music 5, sfx 16 (combat 2, enemies 3, player 1,
progression 7, traps 3), menu loop 1. Source/regeneration art lives in
`raw_assets/` (never loaded at runtime). Resources are read-only in
exports; saves and imports go under `user://`.

## 15. Current implementation status

Classification reflects the working tree at audit time. **Roadmap
(owner-stated): comprehensive optimisation and QA are deferred until
later; UI/UX polish comes next; reinforcement learning is the next
major development phase after that.** Chapter II is announced in-game
("Coming Soon") but has no content or navigation.

### Implemented

- Both layouts, deterministic 1/60 s simulator, HUMAN_V2 motion profile
  (§1.4, §4).
- All 17 story platforms, 16 gaps, P11 lookout (§2).
- Hazards: 2 thorn bushes, 4 fragile ledges, 2 boulders with full phase
  machines (§7); 8 enemy patrols with alert/investigate/recover/return
  behaviour (§6); Arcane Bolt with unlock, buffering, HP and
  presentation (§5).
- 3 shrines/checkpoints with respawn semantics (§8); 5 Tay Yi visits,
  Guardian encounter, relic discovery, opening/ending cinematics,
  chapter intro (§9).
- Per-trial atmosphere profiles, wind/light/haze/waterfall shaders,
  insects (§10.5); five-bus audio mix with per-section score,
  crossfades, ducking, proximity loops and dedicated SFX/dialogue
  recordings (§11).
- HUD, touch pads, field-guide tutorials, pause/settings, dialogs,
  menus, loading screen, web shell (§12, §14.1).
- Classic RL end-to-end: bridge, Q-learning + DQN training, greedy
  evaluation, validated export, Watch AI playback, two bundled legacy
  policies (§13.4–13.5).
- Combat-v1 **bridge simulation** (story sim, 12 actions, 67 obs,
  6000-step limit) for research clients (§13.3).
- Debug Tools (debug builds only) (§14.5).

### Partially implemented

- **Combat RL:** simulation exists; training CLI, evaluation/export
  parity, deployment validation and Watch AI support do not (§13.6).
- **Enemy presentation:** dedicated threat idles, hiss and recovery
  animations are missing; alert material is clip-reuse plus shader
  heat (§6.4).
- **Field-guide coverage:** ENEMY lesson watches only patrol #1;
  SHRINE lesson has no completion flag (§12.4).
- **Audio routing intent:** buses exist but several local voices ignore
  their nominal bus (§11.6); the UI bus has effectively no content.
- **Untested areas:** platform builds/device behaviour and several
  presentations remain manual-check only (§18).

### Planned (not in code)

- Story observation v1 for RL (hazard/terrain features, §13.6.4);
  combat training/deployment/Watch support (§13.6.1–13.6.3); combat
  reward shaping decision (§13.6.7).
- Chapter II — The Sacred River (announced on the result panel and in
  the ending cinematic; no navigation exists).
- Future directions recorded in `PROJECT_CONTEXT.md` §20 (multiple
  levels, moving platforms, more hazard types/abilities/collectibles,
  procedural levels, further algorithms) — none implemented.

### Deferred

- Comprehensive optimisation and QA pass (owner-stated; after visual/
  audio polish, before serious RL per roadmap).
- Long RL experiments / algorithm comparisons (short seeded smoke runs
  only check integration).

### Known issues

See §17. Headlines: silent victory players; `tests/game.gd` failure
reported in `PROJECT_CONTEXT.md` §16 (not re-run for this document);
quite-quiet trap warning cue; duck freeze during pause; dead
`platform_decor` / retired terrain modules; unused locale strings and
the write-only `opening_seen` flag.

## 16. Where to change what

| Want to change | Edit |
|---|---|
| Platforms, spawn, goal, story/classic split, physics constants | `scripts/environment.gd` (`STORY_GROUND`, `GROUND`, `LOOKOUT`, `FINAL_CHECKPOINT`/`FAREWELL`/`GUARDIAN_ENTRY`/`CLEARING`/`STORY_GOAL`, `SPEED`/gravity/jump, HUMAN_V2 block) |
| Thorns, fragile spans/timings, boulders | `scripts/forest_hazards.gd` (`BUSHES`, `LEDGES`, `ROCKS`, phase constants); rendering in `scripts/hazard_view.gd` |
| Enemy routes, speeds, detection, HP | `scripts/forest_patrol.gd` (`ROUTES` + constants); poses/effects in `scripts/enemy_view.gd`, `scripts/forest_actor.gd` |
| Bolt stats/timing | `scripts/arcane_bolt.gd`; rendering in `scripts/bolt_view.gd` |
| Shrine positions/props | `scripts/story_forest.gd` (`SHRINE_PLATFORMS`, `PROPS`); look in `scripts/checkpoint.gd`, `scripts/forest_prop.gd` |
| Conversations (EN source) | `scripts/awakening.gd` (Tay Yi + wisdom), `scripts/stone_guardian.gd` (Guardian), `scripts/opening_story.gd` / `ending_story.gd` (captions), `scripts/trial_banner.gd` (banners) |
| Burmese text | `scripts/locales.gd` (`MY` dictionary) |
| Encounter triggers/perches | `scripts/tay_encounter.gd` (`VISITS`), `scripts/main.gd` (`_visit_due`, `_dispatch_story`) |
| Guardian/altar geometry | `scripts/stone_guardian.gd` (`approach`), `scripts/terrain/terrain_renderer.gd` (`ALTAR_AXIS`, sanctuary scale), `scripts/relic_discovery.gd` (timings/standing/framing), `scripts/sacred_altar.gd` (`SEALS`) |
| Music tracks/boundaries, volumes | `scripts/main.gd` (`SCORE`, `SCORE_TAIL`, `_update_score`), `scripts/audio_mix.gd`, `godot-game/default_bus_layout.tres` |
| Atmosphere profiles/quality | `scripts/forest_atmosphere.gd` (`PROFILES`, `STARTS`), `scripts/fx_config.gd` |
| HUD/menus/dialogs | `scripts/main.gd`, `scripts/fantasy.gd`, `scripts/menu*.gd` |
| RL contracts/bridge | `scripts/environment.gd` (`CONTRACT`, `combat_contract()`), `godot-game/tools/bridge.gd`, `ai-training/bridge.py` |

After moving platforms or timings, verify the route with
`godot --headless --path godot-game --script tests/game.gd --quit-after 60`
(per repo `AGENTS.md`). Note: the last recorded run of that suite
*failed* (§18) — treat a green marker as required evidence, not
assumed. Bump the simulation revision (`story-combat-v3`) for
incompatible terrain, trap or patrol changes, and compare RL runs only
within the same revision (AGENTS.md).

## 17. Known issues and technical limitations

Issues below are **observed in code** (or recorded in
`PROJECT_CONTEXT.md` §16/§18 where stated). Nothing here was
"fixed" for this document, and untested behaviour is not marked
verified.

### Gameplay / level design

1. **Section boundaries cut through platforms** (P03 @1357, P07 @3319,
   P12 @5705, P17 @8028) — sections are narrative beats on shared rest
   platforms, not terrain breaks. MUSIC boundaries use the same x
   positions but fire on raw player x, so the score can change seconds
   before the trial banner/dialogue (and backtrack hysteresis, 120 px,
   is smaller than the 440 px atmosphere blend) (§11.3, §10.5).
2. **Thorn visual vs collision:** sprites render ≈60/94 px wide and
   ~32 px tall, but collision crowns are inset (34×27 / 64×26) plus a
   low fringe — the lethal footprint is smaller than the art (§7.1).
3. **Boulder contact ends at `FALLING`:** the `IMPACT` phase (18 ticks)
   does not test contact, and the trigger has no upper vertical bound
   (`feet.y ≤ surface + 4`) — jumping high over the centre still arms
   it (§7.3).
4. **Fragile regeneration volume extends downward** from the surface
   (120×34 px, y-down): if the swept body intersects it, regeneration
   waits indefinitely (§7.2).
5. **Patrol speeds are nominal maxima:** turn easing drops speed to
   35% within 9 px of route limits (§6.2).
6. **Bolt reach wording:** `RANGE=410` counts post-sweep travel; the
   geometric endpoint is 450 px from spawn (§5.2).
7. **DEBUG Shrine-1 quirk:** the Shrine 1 debug jump leaves the respawn
   point at the entrance (§14.5).

### Visual / audio integration

8. **Silent victory players (bug):** `VictorySparkle`/`VictoryFanfare`
   have no streams and are never assigned one, yet are played on the
   classic Goal, in the fall-death fade, and via `_play_chime()`
   (intro chime). Only Pickup sounds. The fanfare asset is referenced
   nowhere (§11.5).
9. **Trap warning cue is very quiet** (≈−36 dB RMS measured,
   `AUDIO.md`) — may be inaudible on phone speakers.
10. **Loop-flag conflict (theoretical):** score/menu imports are
    `loop=true` while `audio_mix` manually crossfades repeats at
    `length−4−tail`; classic MP3 loops use runtime `loop=true` vs
    import `false`. Behaviour depends on Godot's wrapped
    `get_playback_position()` and may double-trigger or skip the manual
    overlap on some tracks. Source peaks exceed full scale on some
    MP3s; overlap does not guarantee beat alignment (§11.3).
11. **Duck freeze:** while paused (or with no active deck),
    `audio_mix._process` returns before duck/emphasis decay, so a
    ducked Ambience bus can stay ducked across a pause until the next
    `configure()` (§11.2).
12. **Bus-routing inconsistencies:** hazard warning volume ignores its
    nominal level (caller passes 0.0), dialogue cue bypasses the
    Dialogue bus, guardian/relic hums sit on Sound Effects, the UI bus
    has effectively no content (§11.6).
13. **Global RNG leak:** `hazard_view.gd` warning pitch (and
    `touch_pad.gd` particles) use the global RNG against the
    own-seeded-RNG presentation rule (presentation-only; no simulation
    effect).
14. **Dedicated combat/enemy recordings partially missing:** spirit
    bite/thorn/boulder *hit* sounds are synthesised from sparkle/
    landing transients (§4.7); dedicated threat idles/hiss are missing
    (§6.4). Dedicated *alert, cast, impact, defeat, trap-warning,
    collapse, boulder-impact, checkpoint, unlock, guardian, relic and
    chapter* recordings **do** exist (§11.5) — older notes claiming
    otherwise are stale.
15. **Classic/story asymmetries:** classic has no wind audio, no
    atmosphere profiles and the victory zoom; story has none of the
    classic victory celebration (§10.6, §4.4).
16. **Waterfall alignment** while scrolling (especially the two-step
    cascade) still needs visual review (§10.5); device performance of
    the atmosphere layer is unmeasured.

### Code / content debt

17. **`opening_seen` is write-only:** written on story finish/skip,
    never read; the menu ignores it and replays the story every Play
    Game (§8.3). Replay Story is the intended re-entry, but first-time
    vs replay play is currently identical.
18. **Unreachable reduced-motion chapter-intro path** in
    `chapter_intro.gd` (main never calls it reduced) — dead code
    (§9.2).
19. **Dead presentation modules:** `platform_decor.gd` builds then
    permanently hides itself (its assets render nothing); retired
    `terrain_segment.gd`/`terrain_theme.gd`/`terrain_decor.gd` remain
    on disk marked do-not-re-enable (§10.3).
20. **Unused locale entries:** `locales.gd` still carries "Press any
    key or tap to skip" and combined "Forest · Acquired" / "River ·
    Locked" / "Mountain · Locked" strings, but no code displays them
    (intro hint is "Skip Story"; panel slots are plain names, §9.6).
21. **Field-guide coverage gaps:** ENEMY watches only patrol #1;
    SHRINE has no completion flag (§12.4).
22. **`tests/game.gd` failure (reported, not re-run here):**
    `PROJECT_CONTEXT.md` §16/§18 records a nil `result.visible` access
    at `game.gd:126` after 301 Watch steps, with the success marker not
    printed. Needs a code fix before it can gate changes (§16, §18).
23. **Tooling risks (recorded in `PROJECT_CONTEXT.md` §18):**
    `tools/build_cliff_foundations.py` is broken (paths moved);
    `tools/process_terrain_assets.py` would resurrect pruned
    subdirectories if re-run; `export-android.sh` transiently injects a
    clear-text password into the tracked preset.

### Python/Godot simulation differences

24. **Combat ML stack incomplete** (§13.6): no training CLI, export,
    Watch AI or tests for combat-v1; deployment validation is
    classic-hardcoded end-to-end.
25. **Observation gaps:** combat-v1 omits hazard timers/ledge heights
    and uses unnormalised enemy/bolt values; the classic 8 features
    cannot encode next elevation or fragile state (identical inputs,
    different futures) (§13.6.4–13.6.5).
26. **Profile mismatch:** Python never runs the HUMAN_V2 motion/cast
    timing, so combat-trained behaviour would not transfer to Human
    Play dynamics (§13.6.6).
27. **Route step count is printed, not asserted:** the deterministic
    route check asserts goal/gaps/margins, not the 3504-step figure
    quoted elsewhere (§2.2, §18).

### Platform compatibility

28. Web audio waits for a first input gesture (`waiting_for_gesture`);
    single-thread web export requires HTTP(S) serving. Runnable
    platform exports and device testing remain outstanding
    (`PROJECT_CONTEXT.md` §20, `README.md`): desktop/iOS/macOS/Windows/
    Linux executables, signing, native pickers, browser upload, audio
    on devices, and compact/portrait layouts are **unverified**.
29. Android export needs SDK/JDK + templates installed separately;
    preset presence does not imply templates are installed.

## 18. Verification status and unverified areas

**Method for this document:** static code/asset inspection of the
working tree (including uncommitted changes present at audit time) plus
the records in `PROJECT_CONTEXT.md` and `godot-game/AUDIO.md`. No
gameplay code was modified, no long test runs were executed, and no
RL training was started, per the task scope. The owner performs manual
testing.

Recorded last-run status (`PROJECT_CONTEXT.md` §16; Godot 4.8.stable,
Python 3.13.9, Node 26.4.0) — **not re-run for this document**:

| Check | Recorded result |
|---|---|
| Godot `--import` | clean |
| `terrain_check.gd` | `TERRAIN CHECK PASSED` |
| Python unittests | 5 OK |
| Python parity (Godot vs legacy TS) | 1883 snapshots agree |
| `tests/game.gd` | **Fails** — nil `visible` at line 126; success marker not printed (§17.22) |
| Legacy Vitest | Not run in the last pass |

**Unverified areas requiring owner eyes/ears/device** (from
`PROJECT_CONTEXT.md` §20, condensed): chapter-intro feel and skip
swallowing; loading (native/web/failure paths, tiny windows);
camera/parallax at extreme aspects and mid-episode resize;
atmosphere alignment (waterfalls, canopy registration, FoliageFrame
edges) and device performance; all audio by ear (sliders/exclusivity,
first browser gesture, music toggle, boundary crossfades and loop
waits, waterfall approach, hazard cues incl. the quiet warning,
dialogue skips in both languages, pause/background during cinematics,
headphones vs Android speakers); HUD emblem centring with Burmese
digits, journey pulses, dock/inspector overlap at compact sizes,
touch discs, rotate hints; platform builds (`make w`, `make apk`,
desktop/iOS exports, signing, file picker/paste import); long training
runs and algorithm comparisons; a full Chapter I manual pass in
English and Burmese (hints, device switching, skip a line/scene,
retry before/after a shrine, pause during a banner, compact safe
areas, controller focus, slider previews, vibration, reduced motion,
debug jumps for seals/flight/Continue/results, Low quality counters).

**Derived vs measured:** gap widths, jump apex/range, beat spacing in
seconds, collision rects and ceremony world coordinates are exact
arithmetic from the cited constants. The 6–12 minute completion estimate
(§1.3) and the ≈14-tick fragile spare (§7.2) are estimates. Audio RMS
and peak figures are quoted from `AUDIO.md`'s audit, not re-measured
here. Anything described as "verified" in this document means verified
by code inspection against the files cited, not by playing the game.
