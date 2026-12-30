# Chapter I — Himavanta Forest: Exact Level Design Record

> **Scope:** Chapter I as implemented in code — the human **story layout**
> (`forest_story`) in full, plus the separate **classic layout**
> (`forest_classic`, Watch AI / training) for contrast. This is a record of
> what the code builds today, not a design proposal.
>
> **Audited sources:** `godot-game/scripts/environment.gd`,
> `forest_hazards.gd`, `forest_patrol.gd`, `arcane_bolt.gd`,
> `story_forest.gd`, `checkpoint.gd`, `tay_encounter.gd`, `awakening.gd`,
> `stone_guardian.gd`, `relic_discovery.gd`, `sacred_altar.gd`,
> `relic_acquisition.gd`, `opening_story.gd`, `ending_story.gd`,
> `trial_banner.gd`, `locales.gd`, `main.gd` (story dispatch),
> `forest.gd`, `dialogue.gd`, `chapter_intro.gd`, `story_player.gd`,
> `forest_actor.gd`, `hazard_view.gd`, `impact_feedback_controller.gd`,
> `controls.gd`, `forest_atmosphere.gd` (presentation only, §13),
> `terrain/terrain_renderer.gd`, `tests/game.gd`,
> `scenes/forest.tscn`, `scenes/stone_guardian.tscn`.

## 0. Conventions

- Coordinates are **world pixels** in simulator space. Origin top-left,
  **y grows downward**. A platform entry `[left, right, feetY]` means the
  walkable surface spans `x ∈ [left, right]` **inclusive** at height
  `feetY` (the player's feet point, not the sprite top).
- Platform indices below are given as **P01…P17** (1-based, left→right)
  and as the **0-based code index** (`ground[i]`), because hazards/enemies/
  props are keyed by the 0-based index.
- All durations in simulation logic are **fixed ticks at 60 Hz**
  (`DT = 1/60`), regardless of frame rate or presentation speed.
- Derived values (gap widths, world prop x, collision rects) are computed
  directly from the constants cited; they are exact arithmetic, not
  measurements from a running game.
- Text is quoted **verbatim** in English, with the Burmese (`my`) string
  from `scripts/locales.gd` where a translation exists.

## 1. Two layouts, one simulator

| | Story (`forest_story`, Human Play) | Classic (`forest_classic`, Watch AI / training) |
|---|---|---|
| World size | **11028 × 540** (right edge = last platform end) | **1550 × 540** |
| Spawn (feet) | **(80, 420)** | **(80, 420)** |
| Platforms | 17, at varying heights (§2) | 4, all at y=420 (§10) |
| Hazards / enemies | Thorn bushes, fragile ledges, boulders, 8 patrols (§3–§4) | **None** (`hazards == null`) |
| Shrines, dialogue, cinematics | Yes (§5–§7) | None |
| Timer | **Untimed** (`timed = false`) | 1200-step timeout |
| Simulator goal x | 10588 (see §6.4 — human completion fires earlier) | 1470 |
| HUD progress endpoint | x=10348 (clearing trigger) | x=1470 |

### Player physics (both layouts, `environment.gd` step order)

| Constant | Value |
|---|---|
| Horizontal speed | **180 px/s = 3 px/tick**, Human Play reaches full speed in three ticks and stops in two, grounded or airborne. Reversing starts at 60 px/s in the new direction. Classic and combat-v1 remain instantaneous |
| Gravity | 900 px/s², applied only when not jumping this tick |
| Jump | `vy = −390 px/s`, Human Play accepts a fresh press on ground or up to seven ticks after leaving a ledge. The press lasts nine ticks including the press tick. Early release caps upward speed at 180 px/s before gravity. Classic and combat-v1 retain grounded-only takeoff |
| Landing | Only while falling (`vy ≥ 0`), feet crossing the surface from above (`old_y ≤ surfY ≤ new_y`) with `x` inside a segment (inclusive); fragile segments may refuse support (§3.2) |
| x clamp | `[0, world_width]` |
| Fall death | `y > 590` (540 + 50) → reason `"Fall"` |
| Level-ground jump (full hold) | Apex **87.75 px** above takeoff; back at takeoff height after **53 ticks**, i.e. **159 px** of horizontal travel at full speed |

### Rewards (simulator-computed every step; shown only in Watch AI/training)

Per step: time cost −0.01; signed displacement `0.05 × Δx`; new-grounded
progress `+0.02 × Δnew` only if grounded before *and* after (furthest-x
high-water mark, cannot be farmed); jump takeoff −0.5 only when the step
began grounded (Human V2 coyote takeoffs, which begin airborne, are not
charged); safely passing a gap (grounded at `next_segment_left + 8`)
+4 once per gap; terminal
+100 (goal) / −40 (fall/timeout). Human Play does not display reward.
Action IDs: `0 Idle, 1 Left, 2 Right, 3 Jump, 4 Jump left, 5 Jump right`
(direction = `id % 3`, jump = `id ≥ 3`).

### Controls (Human Play)

D-pad or A/D or ←/→ move · W/↑/Space or south face button jump (hold direction for diagonal) ·
**F** (or controller/touch staff pad) casts Arcane Bolt *after unlock*
(§8) · P/Esc pause · R full restart. Touch pads: left/right 102 px,
leap 126 px, attack 102 px (scaled by viewport; hit rect = diameter+12).

## 2. Story layout — platforms and gaps

Defined as `STORY_GROUND` in `environment.gd`. The 17 platforms tile the
route; consecutive platforms are separated by one gap each (16 gaps).

| # | Code idx | x range (inclusive) | Feet Y | Width | Gap before (width; Y change) | Terrain art (§9) | Notes |
|---:|---:|---|---:|---:|---|---|---|
| P01 | 0 | 0–560 | 420 | 560 | — | platform-01 | Spawn and safe casting practice |
| P02 | 1 | 615–1000 | 405 | 385 | 55 (420→405) | platform-03 | Second practice stretch |
| P03 | 2 | 1068–1620 | 420 | 552 | 68 (405→420) | platform-04 | Courage arch at 1357 |
| P04 | 3 | 1692–2110 | 395 | 418 | 72 (420→395) | platform-02 | Small thorn at 1900 |
| P05 | 4 | 2188–2550 | 420 | 362 | 78 (395→420) | platform-01 | Low Spirit |
| P06 | 5 | 2634–3047 | 390 | 413 | 84 (420→390) | platform-03 | Naga |
| P07 | 6 | 3139–3719 | 410 | 580 | 92 (390→410) | platform-04 | Shrine 1 at 3319, then high Spirit |
| P08 | 7 | 3797–4160 | 366 | 363 | 78 (410→366) | platform-02 | First fragile exit |
| P09 | 8 | 4250–4500 | 394 | 250 | 90 (366→394) | platform-03 | Walk under Spirit |
| P10 | 9 | 4590–5012 | 360 | 422 | 90 (394→360) | platform-01 | High Spirit before fragile exit |
| P11 | 10 | 5106–5418 | 345 | 312 | 94 (360→345) | platform-02 | Optional lookout and wide thorn |
| P12 | 11 | 5525–6100 | 377 | 575 | 107 (345→377) | platform-04 | Shrine 2 at 5705, then isolated rock |
| P13 | 12 | 6210–6530 | 412 | 320 | 110 (377→412) | platform-03 | Naga on solid ground |
| P14 | 13 | 6618–6998 | 370 | 380 | 88 (412→370) | platform-02 | Rock then fragile exit |
| P15 | 14 | 7100–7330 | 408 | 230 | 102 (370→408) | platform-01 | High Spirit above recovery ground |
| P16 | 15 | 7414–7720 | 360 | 306 | 84 (408→360) | platform-03 | Naga then fragile takeoff |
| P17 | 16 | 7848–11028 | 405 | 3180 | 128 (360→405) | platform-04 | Shrine 3 at 8028 and sanctuary |

Gaps range from 55 to 128 px. The widest jump drops 45 px into the sanctuary.
P11’s one-way ancient tree branch spans x 5234–5322 at y 265.
The 1024 × 1024 sprite starts at (5109, 102.5) with uniform scale 0.25.
The main branch uses continuous bark from (500, 650) to (852, 650).
The grass meets the roots at source y 970. This puts the branch 80 px
above ground, within the 87.75 px jump. A 410 px tree would require a
128 px jump at the same root depth. Roots, canopy, twigs and trunk
are scenery. Only the main branch supports downward landings.
Jump near x 5150 to land on it, then walk or hop off its end (x 5322)
past the thorns. The direct
route jumps near x 5228 and passes the lookout before descending.
`tests/game.gd` verifies every gap
with takeoffs 18–20 px before the lip. Continuous forward movement from
spawn reaches the simulator goal (x=10588) in 3504 steps (58.4 s) on the
Human Play route check (3503 steps on the combat route check);
cruising speed is 3 px/tick whether walking or airborne.

### Narrative sections (not geometry breaks)

Section boundaries are **story beat x-positions**, several of which cut
through the middle of a platform:

| Section | x range | Gaps inside | Boundary event |
|---|---|---|---|
| Forest Entrance | 0–1357 | 2 (before P02, P03) | Tay visit 1 ("Trial of Courage" banner) triggers at 1357, on P03 |
| Trial of Courage | 1357–3319 | 4 (before P04–P07) | Ends at Shrine 1 centre (3319, 410) on P07 |
| Trial of Trust | 3319–5705 | 5 (before P08–P12) | Ends at Shrine 2 centre (5705, 377) on P12 |
| Trial of Determination | 5705–8028 | 5 (before P13–P17) | Ends at Shrine 3 centre (8028, 405) on P17 |
| Heart of the Forest | 8028–11028 | 0 (rest of P17) | Farewell 8728 → Guardian 9628/9848 → Clearing 10348 → Altar 10806.24 |

P07, P12 and P17 are the shared "rest" platforms: each carries a shrine
and nearly the whole of the *next* section's opening dialogue beat.

## 3. Environmental hazards (story only)

Created only for `forest_story` (`forest_hazards.gd`). Player contact
body for all hazard tests: **20 px wide × 62 px tall** above the feet
point, swept (merged old+new rect) across each tick. Any hazard contact
sets reason `"Fall"` → shrine respawn (§7). The route jumps about 80 px before each bush.

### 3.1 Thorn bushes — 2 bushes

`BUSHES` = `[platform_idx, centre_x, visible_width]`. The visible sprite
is ≈60×32 px (small) / ≈94×32 px (wide), but **collision is smaller**:
an inset spike *crown* rect plus a shorter *fringe* rect; touching
either kills. Crown/fringe rects (world px, y down):

| # | Platform | Centre x | Surface Y | Visible w | Crown rect (collision) | Fringe rect (collision) |
|---:|---|---:|---:|---:|---|---|
| 1 | P04 (idx 3) | 1900 | 395 | 60 | x 1883–1917, y 368–395 | x 1875.5–1924.5, y 380–395 |
| 2 | P11 (idx 10) | 5308 | 345 | 94 | x 5276–5340, y 319–345 | x 5267.5–5348.5, y 330–345 |

Entrance (P01–P03), shrine platforms' shrine areas, and the final
clearing have **no thorns**.

### 3.2 Fragile (crumbling) ledges — 4 ledges

`LEDGES = [7, 9, 13, 15]` (P08, P10, P14, P16). Each replaces the **last
120 px** of that platform's surface at the same elevation; the approach
terrain before the span is ordinary solid ground.

| Platform | Fragile span (x) | Surface Y | Centre x |
|---|---|---|---:|
| P08 (idx 7) | 4040–4160 | 366 | 4100 |
| P10 (idx 9) | 4892–5012 | 360 | 4952 |
| P14 (idx 13) | 6878–6998 | 370 | 6938 |
| P16 (idx 15) | 7600–7720 | 360 | 7660 |

Phase timeline (ticks @60 Hz), all started by the first downward
surface-crossing onto the span (`supports()`), and **never paused by
leaving the ledge**:

1. `STABLE` — solid. First landing/walk-on enters `WARNING` (that same
   crossing still lands; walking on the lip counts).
2. `WARNING` — 72 ticks on P08, 48 thereafter.
3. `COLLAPSING` — `ceil(6 frames × 60/12 fps) =` **30 ticks**, support ends.
4. `INACTIVE` — **240 ticks (4 s)**, gap where the ledge was.
5. `REGENERATING` — fades in over **18 ticks**, becomes `STABLE` only
   once that 18-tick fade elapsed *and* the 120×34 px rect beginning at
   the surface and extending 34 px below it (y-down) is clear of the
   player's swept body.

### 3.3 Falling boulders — 2 boulders

Both boulders have a 29 px radius and 90 px trigger half-width.
P12 triggers at x 5860–6040 around 5950. P14 triggers at x 6680–6860
around 6770; entry also requires `feet.y ≤ surfY + 4`. Both leave room
to wait clear of the impact.

Phase timeline:

1. `WAITING` — parked above the platform (centre at `surfY − 331`).
   Entering the trigger zone (edge-triggered: `inside` false→true)
   starts `WARNING`.
2. `WARNING` — **72 ticks (1.2 s)** rumbling in place.
3. `FALLING` — accelerates at 1100 px/s² (`drop = ½·1100·t²`), max drop
   **302 px** (≈45 ticks); swept-circle vs swept-body contact through
   the whole fall. Ends with centre at `surfY − 29`.
4. `IMPACT` — **18 ticks**, then fades.
5. `COOLDOWN` — **300 ticks (5 s)**, then back to `WAITING` (needs a
   fresh zone entry to re-trigger).

P14 has 108 px between the rock centre and fragile ground. No enemy or thorn guards the landing.

## 4. Enemies — spawn points and behaviour

8 patrols (`forest_patrol.gd` `ROUTES`), in fixed route order (this
order is also the sensor/observation order). **Entrance and clearing
have no enemies.** Every patrol spawns at its **left limit**, state
`IDLE` for the first **48 ticks**, facing/heading right (+1), home =
left edge. All patrols reset to spawn on every respawn.

Collision bodies: **Spirit 19×24 px centred** on its anchor (body
centre); **Naga 34×32 px** with its anchor at the **feet**. Reference
sprite heights (presentation only, independent of collision): Spirit
44 px, Naga 43 px, Guardian 108 px.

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

Contact with any live enemy = `"Fall"` (swept bounds, same retry path
as hazards).

### Behaviour state machine (exact)

- **Detection** (from `IDLE`/`PATROL`): player within range
  horizontally **and** `|feet.y − 31 − baseline| ≤ 120` vertically
  (i.e. player centre within 120 px of the route baseline). Spirits
  additionally require the player's feet to be over their own platform
  segment. While tracking, both ranges extend by an **18 px exit
  margin** (hysteresis). Facing flips toward the player beyond a 5 px
  dead zone. Threat cue repeats every **150 ticks**.
- **DETECT**: Spirit 30 ticks / Naga 45 ticks, in place (Naga rises;
  its raise animation progress is tracked). Detection interrupts idle
  or patrol and records the interrupted patrol x as `home`.
- **INVESTIGATE** (Spirit only, after detect): if player is >68 px
  away horizontally, approach at 72 × 0.6 = **43.2 px/s** toward
  `clamp(feet.x − sign·68, home ± 96)` further clamped to the patrol
  bounds. If the clamped goal isn't in the player's direction, it
  stays and threatens in place instead.
- **THREATEN**: Naga holds position and tracks facing; Spirit holds
  after reaching its preferred 68 px standoff.
- **RECOVER** (on losing the player): Spirit 90 ticks, then `RETURN`;
  Naga 60 ticks hold + 30 ticks lowering (raise progress rewinds).
- **RETURN** (Spirit): walks home at 43.2 px/s, then resumes `PATROL`.
- **PATROL**: moves at full speed, easing to 35% at the endpoints
  (smoothstep over the last 9 px, no stall), heading flips at each
  limit. **IDLE**: initial 48 ticks only — patrol resumes directly
  after a Naga recover.
- **Spirit bob**: `y = baseline + 6·sin(2π·(tick mod 150)/150)` —
  ±6 px, 2.5 s period, always applied to flying spirits.
- Re-detection during recover/return re-interrupts into `DETECT`
  (with remaining raise time credited).

## 5. Shrines / checkpoints — 3 shrines

`story_forest.gd`: one checkpoint scene per shrine, placed at
`platform_left + 180` on platforms idx 6, 11, 16. Sprite height 164 px,
base fraction 1203/1248, mint glow centred 62 px above the shrine origin
(radius 30, 14-mote burst), no collision.

| # | Platform | Shrine centre (x, y) | Activation trigger | Trial completed |
|---|---|---|---|---|
| 1 | P07 (idx 6) | **(3319, 410)** | grounded, `x ≥ 3299` **and** shrine not yet reached | Trial of Courage |
| 2 | P12 (idx 11) | **(5705, 377)** | grounded, `x ≥ 5685` | Trial of Trust |
| 3 | P17 (idx 16) | **(8028, 405)** | grounded, `x ≥ 8008` (= `FINAL_CHECKPOINT`) | Trial of Determination |

Activation: one-time per run, in order (only the *next* unreached shrine
is checked); jumping over the trigger still activates on landing
(grounded check). Effects: crystal pulse, gold motes, sparkle chime,
haptic pulse (unless reduced motion), trial-completed banner (§6.2).
The shrine position becomes the **respawn point** (stationary feet
there). Full restart clears all three.

## 6. Encounters, triggers and exact dialogue

### 6.0 Trigger/dispatch order (grounded only)

`main.gd._dispatch_story()` runs each tick and **freezes the simulation**
whenever a story beat is active or due, in this priority order:

1. **Tay Yi visits** (0–4, §6.2) — checked first; if a visit is due it
   wins over the Guardian even if the player jumped past both.
2. **Stone Guardian** (§6.3).
3. **Relic discovery** (§6.4).

All require the player **grounded**. If a trial banner is still playing,
physics stays frozen until it exits, then the visit begins. Pause hides
and freezes the banner; a single skip button reads "Skip Story" during
approaches and "Skip Dialogue" once speech starts.

### 6.1 Opening cinematic → chapter intro → first meeting

On every **Play Game** menu launch (menu ignores `opening_seen`), and on
Settings → Replay Story from the menu: the opening story plays *before*
the forest exists. 4 shots (`opening_story.gd`), total 26 s:

| # | Image | Caption (EN) | Burmese | Seconds | Motion / effect |
|---|---|---|---|---:|---|
| 1 | `intro-01-alchemist-study.jpeg` | Long ago, beyond the lands known to mankind, a legendary stone lay hidden. | ရှေးရှေးတုန်းက လူတို့ မရောက်ဖူးသေးတဲ့ အရပ်တစ်ပါးမှာ ဒဏ္ဍာရီလာ ဓာတ်လုံးတစ်လုံး ပုန်းကွယ်နေခဲ့တယ်။ | 6.0 | fade 0.85, zoom 1.0→1.065, candle light @ (0.515, 0.565) |
| 2 | `intro-02-ancient-manuscript.jpeg` | An ancient manuscript revealed a forgotten path through forests, rivers and mountains. | ရှေးဟောင်းပေစာတစ်စောင်မှာ တောတောင်တွေနဲ့ မြစ်ချောင်းတွေကို ဖြတ်သန်းသွားတဲ့ မေ့လျော့ပျောက်ကွယ်နေသော လမ်းကြောင်းတစ်ခုကို ဖော်ပြထားတယ်။ | 7.0 | fade 1.0, zoom 1.08, pan (0.032,−0.032), gold |
| 3 | `intro-03-discovery.jpeg` | Guided by ancient wisdom, Zawgyi resolved to uncover the secrets of the Philosopher's Stone. | ရှေးပညာရှင်တို့ရဲ့ လမ်းညွှန်ချက်အတိုင်း ဇော်ဂျီဟာ ဓာတ်လုံးရဲ့ လျှို့ဝှက်ချက်တွေကို ဖော်ထုတ်ဖို့ သန္နိဋ္ဌာန်ချလိုက်တယ်။ | 7.0 | fade 1.0, zoom 1.0→1.085, magic + sparkle sound |
| 4 | `intro-04-departure.jpeg` | And so, beneath the morning sun, his extraordinary journey began. | ဒီလိုနဲ့ မနက်ခင်း နေရောင်ခြည်အောက်မှာ ဇော်ဂျီရဲ့ ထူးခြားဆန်းကြယ်တဲ့ ခရီးစဉ် စတင်ခဲ့တယ်။ | 6.0 | fade 1.0, zoom 1.08→1.0, sun |

Skip/finish saves `opening_seen` and enters Human Play. Then the
**Chapter I intro card** (4.2 s, skipped by any key, tap or click; absent under
reduced motion): numeral `I` / `၁`, texts **CHAPTER I** (အခန်း ၁) ·
**Himavanta Forest** (ဟိမဝန္တာတော) · **The Awakening** (နိုးထခြင်း) ·
hint **Skip Story** (ဇာတ်လမ်းကို ကျော်မည်).
During 1.6–3.65 s the hero walks in from the left edge to spawn (80, 420);
the card then fades during 3.65–4.20 s. The intro ends into **Tay Yi visit 0** (§6.2) —
every fresh human load, including full restarts; checkpoint retries in
the same run skip it.

### 6.2 Tay Yi (songbird) visits — 5 visits, verbatim

`tay_encounter.gd` `VISITS`: the bird flies in on a curved 1.55 s path
(camera pan ≤18 px, hero head-tilt), lands, then dialogue. Perch =
hero feet x + `perch` offset. Under reduced motion: bird appears
perched instantly, lines show instantly, no camera move. Dialogue
advance: Space/Enter/→/tap/click — first press reveals the full line,
second advances (0.16 s input cooldown); typewriter runs at 34
characters/s shaped-breaks; Esc or the skip button ends as skipped.

| Visit | Trigger (grounded) | Bird approach | Dialogue stage | On finish |
|---|---|---|---|---|
| 0 — Opening meeting | Automatic after chapter intro; hero at spawn (80, 420), perch **(174, 420)** (hero+94) | from right, rise 188 | `lines(0)`, 6 lines | **Arcane Bolt unlocked** (§8). Movement, casting and jump hints clear on success |
| 1 — Courage intro | `x ≥ 1357` (absolute, on P03), perch hero+88 | from right, rise 164 | `lines(1)`, 2 lines | Banner `TRIAL I — COURAGE` |
| 2 — Trust intro | Shrine 1 reached **and** `x ≥ 3319+25 = 3344` (P07), perch hero+91 | from right, rise 152 | `lines(2)`, 2 lines | Banner `TRIAL II — TRUST` |
| 3 — Determination intro | Shrine 2 reached **and** `x ≥ 5705+10 = 5715` (P12), perch hero+88 | from **left**, rise 204 | `lines(3)`, 3 lines | Banner `TRIAL III — DETERMINATION` |
| 4 — Farewell | Shrine 3 reached **and** `x ≥ 8028+700 = 8728` (= `FAREWELL`, P17), perch hero+106 | from right, rise 174 | `lines(4)`, 3 lines | No banner; Guardian now eligible |

All visits: bird faces left (`flip_h`), departs rightward on the
takeoff path `(12,−33) → (68,−110) → (128,−35) → (216,−122)` relative to
perch (skipped animation when the dialogue was skipped or motion is
reduced). Bird poses: `fly` → `land` → `idle`/`talk` (talk only on Tay
Yi's own lines) → `takeoff` → `fly`.

**Stage 0 — opening meeting** (Tay Yi ×4, Zawgyi ×2):

1. **Tay Yi:** "A traveller? It has been many years since someone followed this forgotten path."
   — ခရီးသည်တစ်ယောက်ပါလား။ လူတွေ မေ့လျော့နေတဲ့ ဒီလမ်းလေးပေါ် ဘယ်သူမှ မလျှောက်လာတာ နှစ်ပေါင်းများစွာ ကြာပြီကွဲ့။
2. **Zawgyi:** "You can speak? Who are you?" — မင်းက စကားပြောတတ်တာလား။ မင်း ဘယ်သူလဲ။
3. **Tay Yi:** "I am Tay Yi, a guardian of this ancient forest. What brings you here?"
   — ငါက ဒီရှေးဟောင်းတောကြီးကို စောင့်ရှောက်သူ တေးရီပါ။ မင်း ဒီကို ဘာကိစ္စနဲ့ ရောက်လာတာလဲ။
4. **Zawgyi:** "I seek the legendary Philosopher's Stone." — ဒဏ္ဍာရီထဲက ဓာတ်လုံးကို ကျွန်တော် လိုက်ရှာနေတာပါ။
5. **Tay Yi:** "Then your journey begins here. But the forest reveals its secrets only to those with courage and wisdom."
   — ဒါဆို မင်းရဲ့ခရီးက ဒီမှာ စပြီပေါ့။ ဒါပေမဲ့ သတ္တိနဲ့ ဉာဏ်ပညာ နှစ်မျိုးလုံး ရှိသူကိုပဲ ဒီတောကြီးက သူ့လျှို့ဝှက်ချက်တွေ ပြောပြတာကွဲ့။
6. **Tay Yi:** "Follow me, young alchemist." — ငါ့နောက် လိုက်ခဲ့ပါ၊ ဇော်ဂျီလေးရေ။

**Stage 1 — Trial I intro:**

1. **Tay Yi:** "Courage is not the absence of fear, young alchemist. It is the will to move forward despite it."
   — ဇော်ဂျီလေးရေ၊ သတ္တိဆိုတာ မကြောက်တာကို ဆိုလိုတာ မဟုတ်ဘူး။ ကြောက်နေရင်းနဲ့ပဲ ရှေ့ဆက်ဖို့ စိတ်ပိုင်းဖြတ်တာကွဲ့။
2. **Zawgyi:** "Then I shall take the first step." — ဒါဆို ကျွန်တော် ပထမခြေလှမ်းကို လှမ်းလိုက်ပါ့မယ်။

**Stage 2 — Trial II intro:**

1. **Tay Yi:** "Not every path will remain beneath your feet. Trust your instincts, and the forest will guide you."
   — ခြေချလိုက်တိုင်း လမ်းက ခိုင်မြဲနေမှာ မဟုတ်ဘူး။ ကိုယ့်အတွင်းစိတ်ကို ယုံပါ။ တောက မင်းကို လမ်းပြလိမ့်မယ်။
2. **Zawgyi:** "I must learn to trust the path before me." — ရှေ့ကလမ်းကို ယုံကြည်တတ်အောင် ကျွန်တော် သင်ယူရမယ်။

**Stage 3 — Trial III intro:**

1. **Tay Yi:** "The greatest journeys are not completed by strength alone, but by the determination to rise after every fall."
   — ကြီးမြတ်တဲ့ ခရီးတွေကို ခွန်အားတစ်ခုတည်းနဲ့ အဆုံးမသတ်နိုင်ဘူး။ လဲကျတိုင်း ပြန်ထမယ့် ဇွဲလုံ့လလည်း လိုတယ်ကွဲ့။
2. **Zawgyi:** "No matter how many times I fall, I will continue." — ဘယ်နှခါပဲ လဲကျလဲ ကျွန်တော် ရှေ့ဆက်မယ်။
3. **Tay Yi:** "Then the forest shall witness your resolve." — ဒါဆို မင်းရဲ့သန္နိဋ္ဌာန်ကို ဒီတောကြီးက သက်သေခံပေးလိမ့်မယ်။

**Stage 4 — farewell (x=8728):**

1. **Tay Yi:** "You have faced fear, trusted the uncertain path and risen after every fall."
   — မင်း အကြောက်တရားကို ရင်ဆိုင်ခဲ့ပြီ။ မရေရာတဲ့လမ်းကို ယုံကြည်ခဲ့သလို လဲကျတိုင်းလည်း ပြန်ထခဲ့တယ်။
2. **Tay Yi:** "Beyond this path awaits the ancient guardian. The Heart of the Forest is near."
   — ဒီလမ်းအလွန်မှာ ရှေးဟောင်းကျောက်ရုပ်စောင့်က စောင့်နေတယ်။ တောရဲ့နှလုံးသားနဲ့ နီးလာပြီကွဲ့။
3. **Zawgyi:** "Thank you, Tay Yi. I could not have found this path without your guidance."
   — ကျေးဇူးပါ၊ တေးရီ။ မင်းသာ လမ်းမပြခဲ့ရင် ဒီလမ်းကို ကျွန်တော် ရှာတွေ့မှာ မဟုတ်ဘူး။

### 6.3 Trial banners

`trial_banner.gd` — shown during movement for trial intros, on shrine
activation for completions (fade in 0.25 s, hold 1.85 s intro / 1.55 s
completed, fade 0.35 s):

| Stage | Intro title | Intro subtitle | Completion text |
|---|---|---|---|
| I | TRIAL I — COURAGE (စမ်းသပ်မှု ၁ — သတ္တိ) | Beyond the Fear (အကြောက်တရားကို ကျော်လွန်၍) | Trial of Courage Completed (သတ္တိစမ်းသပ်မှုကို ကျော်ဖြတ်နိုင်ပြီ) |
| II | TRIAL II — TRUST (စမ်းသပ်မှု ၂ — ယုံကြည်မှု) | The Uncertain Path (မရေရာသော လမ်းခရီး) | Trial of Trust Completed (ယုံကြည်မှုစမ်းသပ်ချက်ကို ကျော်ဖြတ်နိုင်ပြီ) |
| III | TRIAL III — DETERMINATION (စမ်းသပ်မှု ၃ — ဇွဲလုံ့လ) | The Will to Rise (ပြန်ထမည့် စိတ်ဓာတ်) | Trial of Determination Completed (ဇွဲလုံ့လစမ်းသပ်မှုကို ကျော်ဖြတ်နိုင်ပြီ) |

### 6.4 Stone Guardian encounter

- **Guardian actor position: (9848, 405)** on P17
  (`GUARDIAN_ENTRY + approach = 9628 + 220`, feet on the 405 surface).
  Sprite height 108 px; starts dormant, tinted grey `88877d`.
- **Trigger:** grounded `x ≥ 9628` (= guardian.x − 220 `approach`),
  after Tay Yi's farewell, once only per run (state `DORMANT` →
  `COMPLETED`; stays idle until a full restart).
- Sequence: camera pans between hero (facing right) and guardian
  (0.55 s) → 8-frame awakening clip with stone-hum loop (gain×0.24),
  camera rumble (shake 1.4 px) and 7 stone chips → `idle` → 0.32 s pause →
  dialogue. Under reduced motion the pan, rumble and chips are omitted;
  the awakening clip, hum and dialogue still play. The Guardian is **not** a
  patrol enemy: it has no HP, takes no damage, and cannot be fought.
- Dialogue (6 lines; Guardian talks only on its own lines):

1. **Ancient Stone Guardian:** "Who dares disturb the silence of this ancient forest?"
   — ဒီရှေးဟောင်းတောကြီးရဲ့ တိတ်ဆိတ်ငြိမ်သက်မှုကို ဘယ်သူ နှောင့်ယှက်ဝံ့တာလဲ။
2. **Zawgyi:** "I am an alchemist seeking the Philosopher's Stone."
   — ကျွန်တော်က ဓာတ်လုံးကို ရှာဖွေနေတဲ့ ဇော်ဂျီတစ်ယောက်ပါ။
3. **Ancient Stone Guardian:** "Many have sought its power. Few have understood its purpose."
   — ဓာတ်လုံးရဲ့ အစွမ်းကို လိုချင်သူ များလှတယ်။ ဘာအတွက် သုံးရမယ်ဆိုတာ နားလည်သူတော့ ရှားတယ်။
4. **Zawgyi:** "I seek wisdom, not power." — ကျွန်တော် ရှာဖွေနေတာ အစွမ်းတန်ခိုး မဟုတ်ပါဘူး။ ဉာဏ်ပညာပါ။
5. **Ancient Stone Guardian:** "You have shown courage, trust and determination."
   — မင်းမှာ သတ္တိ၊ ယုံကြည်မှုနဲ့ ဇွဲလုံ့လ ရှိကြောင်း ပြသခဲ့ပြီ။
6. **Ancient Stone Guardian:** "Proceed, young alchemist. The Heart of the Forest awaits you."
   — ရှေ့ဆက်သွားပါ၊ ဇော်ဂျီလေး။ တောရဲ့နှလုံးသားက မင်းကို စောင့်ကြိုနေတယ်။

On completion/skip the camera returns (0.45 s; 0.15 s reduced) and
control resumes; walking then continues to the clearing.

### 6.5 Sacred clearing distances and relic discovery

On P17 at full speed (180 px/s) the beat spacing is: Shrine 3
activation **8008** → farewell **8728** (720 px = 4 s) → Guardian
trigger **9628** (900 px = 5 s) → clearing **10348** (720 px = 4 s).
HUD journey progress ends at 10348.

**Discovery trigger:** grounded `x ≥ 10348` (`CLEARING`) with Guardian
`COMPLETED`. Simulation freezes; the ceremony (`relic_discovery.gd`,
extends `sacred_altar.gd`) plays:

| Beat | Timing | Detail |
|---|---|---|
| Hero walk-in | 2.0 s | Hero walks from wherever he froze to the ceremony spot **(10694.24, 405)**; camera moves to framing point **(10764.24, 333)** (anchor +(−42,−72)) and discovery zoom ×1.04 (zoom skipped under reduced motion) |
| Three seals | 1.0 s each, in trial order | Source-px (700/739/778, 223) in the sanctuary painting → world **(10789.86, 426.84)**, **(10806.24, 426.84)**, **(10822.62, 426.84)**; stone hum pitch rises 0.85 → 0.99 → 1.13 |
| Heart reveal | `reveal_seconds` = 3.0 s | Heart (`heart-of-forest-float.png`, 8 cells @6 fps, scale 0.23) rises **80 px** from socket **(10806.24, 387.78)** to peak **(10806.24, 307.78)**; sparkle sound |
| Acquisition flight | `flight_seconds` = 2.0 s | Heart flies (arc +30 px, +6 reduced) to target **(10717.24, 363)** (ceremony +(23,−42)). At 80% of the flight the relic **registers** (`forest_heart` saved) + pickup sound + pulse; a finish/skip before that also registers it (see below) |
| Relic panel | modal, waits for Continue | **SACRED RELIC ACQUIRED** · **Heart of the Forest** · "The wisdom of nature resides within you." · slots **Forest** / **River** / **Mountain** (first success-coloured with aura; other two darkened with a lock glyph — no status suffix text) · **1 of 3 Sacred Relics Discovered** · button **Continue** |
| Wisdom dialogue | 5 lines (§ below) | Tay Yi perched at **(10846.56, 396.18)** (source px 835,150), idle/talk poses; hero idle facing right |
| Ending cinematic | only via Continue | 3 shots (§6.6), then chapter result |

Burmese panel strings: အထွတ်အမြတ် ရတနာ ရရှိပြီ · တောရဲ့နှလုံးသား ·
သဘာဝတရားရဲ့ ဉာဏ်ပညာဟာ သင့်ရင်ထဲမှာ ကိန်းအောင်းနေပြီ။ ·
တော / မြစ် / တောင် · အထွတ်အမြတ် ရတနာ ၃ ပါးအနက် ၁ ပါးကို တွေ့ရှိပြီ ·
button ဆက်ရန်.

Skipping *before* Continue (Skip Story during the ceremony) jumps
straight to the chapter result — no ending cinematic, no wisdom
dialogue — but `_finish()` still registers the relic, so
`relic_forest_heart` is saved even on an early skip. The simulator goal
at **x=10588** (`STORY_GOAL = CLEARING + 240`) is *not* what ends a
human run — grounded dispatch at 10348 fires
first; the goal condition remains for deterministic route checks.

**Wisdom dialogue (after Continue):**

1. **Tay Yi:** "The Heart of the Forest has chosen you, young alchemist."
   — ဇော်ဂျီလေးရေ၊ တောရဲ့နှလုံးသားက မင်းကို ရွေးချယ်လိုက်ပြီကွဲ့။
2. **Zawgyi:** "I can feel its warmth. What is this power?"
   — သူ့ရဲ့ အနွေးဓာတ်ကို ကျွန်တော် ခံစားရတယ်။ ဒါ ဘာအစွမ်းလဲဟင်။
3. **Tay Yi:** "It is not power, but the wisdom you have earned through your journey."
   — ဒါ အစွမ်းမဟုတ်ဘူးကွဲ့။ မင်းရဲ့ ခရီးတစ်လျှောက် ရရှိခဲ့တဲ့ အသိပညာပဲ။
4. **Tay Yi:** "Two sacred relics remain. Your next destination lies beyond the forest, where the Sacred River flows."
   — အထွတ်အမြတ် ရတနာနှစ်ပါး ကျန်သေးတယ်။ မင်း ဆက်သွားရမှာက ဒီတောအလွန်မှာ မြင့်မြတ်တဲ့မြစ် စီးဆင်းရာအရပ်ပဲကွဲ့။
5. **Zawgyi:** "Then my journey has only just begun." — ဒါဆို ကျွန်တော့်ခရီးက အခုမှ စတာပဲ။

Dialogue completion or skip saves `chapter_1_complete`.

### 6.6 Ending cinematic and chapter result

Ending shots (`ending_story.gd`, 18 s total; plays over the frozen run):

| # | Image | Caption (EN) | Burmese | Seconds |
|---|---|---|---|---:|
| 1 | `forest-ending-01-blessing.jpg` | The forest had entrusted Zawgyi with its ancient wisdom. | တောအုပ်ကြီးက သူ့ရဲ့ ရှေးဟောင်းဉာဏ်ပညာကို ဇော်ဂျီထံ အပ်နှံခဲ့တယ်။ | 5 |
| 2 | `forest-ending-02-departure.jpg` | With the first sacred relic in his possession, he journeyed beyond the familiar forest. | ပထမဆုံး အထွတ်အမြတ်ရတနာကို ရရှိပြီးနောက် ဇော်ဂျီဟာ ရင်းနှီးနေကျ တောအုပ်အလွန်ကို ခရီးဆက်ခဲ့တယ်။ | 6 |
| 3 | `forest-ending-03-sacred-river.jpg` | Beyond the mountains, the Sacred River awaited, guarding secrets lost to time. + title **Chapter II — The Sacred River** | တောင်တန်းတွေအလွန်မှာ မြင့်မြတ်တဲ့မြစ်က ခေတ်အဆက်ဆက် ပျောက်ကွယ်ခဲ့တဲ့ လျှို့ဝှက်ချက်တွေကို စောင့်ရှောက်ရင်း ဇော်ဂျီကို စောင့်ကြိုနေခဲ့တယ်။ + အခန်း ၂ — မြင့်မြတ်သောမြစ် | 7 |

**Chapter result panel:** CHAPTER I · Himavanta Forest · CHAPTER
COMPLETED · Heart of the Forest Acquired · **Journey time** (mm:ss of
chapter ticks, incl. intro/dialogues/discovery, excl. opening/ending,
pause, suspension and the stopped fall presentation) · **Deaths** · **Trials completed** (n/3) ·
"Chapter II — Sacred River: Coming Soon" · buttons Replay Chapter /
Main Menu. Burmese: အခန်း အောင်မြင်စွာ ပြီးဆုံးပြီ · တောရဲ့နှလုံးသားကို
ရရှိပြီ · ခရီးကြာချိန် · သေဆုံးအကြိမ်ရေ · ကျော်ဖြတ်ခဲ့သော စမ်းသပ်မှုများ ·
အခန်း ၂ — မြင့်မြတ်သောမြစ် မကြာမီ လာမည်.

## 7. Respawns, resets and persistence

| Event | Effect |
|---|---|
| Fall (gap, thorn, fragile collapse, enemy, boulder) | Input cleared; hero restored **stationary** at last activated shrine (or entrance spawn (80,420)); camera relocates under a veil — gap falls use the 0.9 s fall cinematic, contact falls (thorn/enemy/boulder) hold for the profile stop (0.07–0.09 s) + 0.105 s then play the 1.0 s lose clip under a 0.2 s veil; presentations are skipped at playback speed ≠1×, gap retries are immediate under reduced motion, and reduced-motion contact falls keep only a 0.15 s cue. Steps, furthest-x, gap credits, shrine activations, finished Tay visits, bolt unlock and journey/death counters **survive**. Hazards reset fully: enemies to spawn (HP/pos/state), fragile ledges `STABLE`, boulders `WAITING`, bolt shots/cooldown cleared (unlock kept) |
| Full restart (R / pause / result dialog) | Whole run rebuilt: `play(false)` — chapter intro + opening Tay meeting replay, shrines inactive, bolt **re-locked**, counters zeroed |
| Checkpoint retry | Same scene/run: no intro, no Tay replay for finished visits |
| Saved flags (`user://settings.cfg`) | `opening_seen` (opening finished/skipped), `game/relic_forest_heart` (once, at 80% of the acquisition flight or on any discovery finish/skip), `game/chapter_1_complete` (at discovery finish). Replay preserves both relic/chapter flags. No checkpoint file is written |
| Debug jumps | `OS.is_debug_build()` only; debug and AI sessions are excluded from campaign writes in `main.gd` |

## 8. Arcane Bolt (combat)

Unlocked by Tay Yi visit 0 (also unlocked in debug runs and the
combat-v1 bridge); kept across checkpoint retries. `arcane_bolt.gd`:

- Activation captures facing; Human Play releases after **9 ticks** (frame 4 at 20 fps). Combat-v1 retains 12 ticks at 16 fps. In both profiles,
  one horizontal bolt releases from **feet − (0, 46)**.
- Travel **7.5 px/tick (450 px/s)**; `RANGE` caps post-sweep travel at
  **410 px**. The initial 40 px sweep to the staff tip is not added to
  `distance`, so the endpoint can reach **450 px from the origin**
  (410 beyond the staff-tip muzzle) before grown hitboxes — point-blank
  shots therefore cannot skip a target.
- Cooldown **36 ticks** from activation (Human Play queues one press in the last six ticks. Combat-v1 discards early requests. The touch pad ring shows cooldown fraction).
- Damage **1 HP/hit**, stopped by terrain (12 px grown) and enemies
  (16 px grown); hit consumes the bolt. **Spirit 2 HP, Naga 3 HP.**
  At 0 HP the enemy's contact is disabled that same tick.
- Targets: patrol enemies **only** — the Guardian and environmental
  hazards take no damage. No rewards for attacking/hitting/defeating.
- Human input: `attack` action (F key, controller X, staff touch pad),
  fresh-press only. The opt-in `combat-v1` Python bridge runs the same
  story sim with the bolt pre-unlocked and a 6000-step limit; classic
  policies/training never use it.

Enemy damage/death has no scoring or progression effect — killing a
patrol only removes its contact threat until the next respawn/reset.

## 9. Visual terrain construction (presentation of the same geometry)

`terrain_renderer.gd`: one complete-platform sprite per segment,
uniformly scaled so its measured walkable surface lands exactly on
`[left, right] × feetY`. Source anchors (measured px):

| Art | File (in `assets/terrain/platforms/`) | Source size | Surface L–R px | Surface Y px |
|---|---|---|---|---:|
| platform-01 | `platform-01-forest-entrance.png` | 1050×960 | 18–1033 | 209 |
| platform-02 | `platform-02-rocky-trail.png` | 1088×913 | 19–1069 | 147 |
| platform-03 | `platform-03-root-sanctuary.png` | 1130×864 | 10–1120 | 120 |
| platform-04 | `platform-04-alchemist-sanctuary.png` | 1275×768 | 7–1267 | 171 |

Story segment art order (`STORY_ART`, P01→P17):
**01, 03, 04, 02, 01, 03, 04, 02, 03, 01, 02, 04, 03, 02, 01, 03, 04**.
Fragile segments render only up to `right − 120` (the crumbling span is
drawn by `hazard_view.gd` from `assets/traps/forest/`).

**Final segment (P17) special construction:** the primary platform-04
sprite is fitted to the first **720 px** only (original art density);
four approach pieces (art 01, 02, 03, 01) continue; then a mirrored
platform-04 section and the **sacred sanctuary** painting
(`assets/platforms/forest/platform-sacred-sanctuary.png`, 1276×768) meet
at **x = 10556.76**. Both use source columns [145, 1267) at scale
**0.42**, grass line y=171 → world y=405. The altar anchor is
**(10806.24, 405)** (world right edge minus `(1267−739) × 0.42`). This
is visual only — segment 17 collision, encounter distances and HUD
progress are unchanged.

### Scenery props (27, non-colliding)

`story_forest.gd` `PROPS`: `[platform_idx, offset_from_left, texture,
full_canvas_height_px, mirrored]`. Props are placed at
`(platform_left + offset, surfaceY)`, scaled by `height / texture_height`
with the texture's alpha-base fraction, plus a soft shadow. They have
**no collision or simulation input**. Glow: stone lanterns gold
(`ffd076`, r36, flicker 5.2), mushrooms mint (`63ffe1`, r26), arch/ruins
warm (`ffdf93` α0.3, r66); fallen logs and guardian statues have no glow.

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

## 10. Classic layout (contrast — Watch AI / training only)

`forest_classic`: world 1550×540, spawn (80, 420), goal **x=1470**,
four flat platforms at y=420: `[0,280]`, `[345,650]`, `[715,1050]`,
`[1125,1550]` — gaps **65** (280–345), **65** (650–715), **75**
(1050–1125). No hazards, enemies, shrines, dialogue or bolt. Watch AI
stops on goal/fall/step **1200**; the observation is the 8-feature
contract (`x/world, clamp(gapDistance/300, −1, 1), gapWidth/100,
clamp(height/220, −1, 1), vx/180, clamp(vy/450, −1, 1), grounded,
max(0, goal−x)/world`) — it cannot represent story
terrain heights above/below 420, fragile support, or patrols, which is
why story play is never fed to classic policies.

## 11. Route summary (player's-eye order)

1. **Opening cinematic** (4 shots, 26 s, skippable) → save `opening_seen`.
2. **Chapter intro card** (4.2 s) with hero walk-in to spawn (80, 420).
3. **Tay Yi meeting** on P01 → dialogue stage 0 → **Arcane Bolt unlocked**.
4. Practise movement and casting, then press Jump at each entrance lip and hold it through each ascent to the arch (release after landing so the next press is fresh).
5. Courage introduces thorns, a low Spirit and a Naga separately before Shrine 1.
6. Trust teaches walking under Spirits and crossing fragile ground separately, then combines them. Take the high or low route on P11 to Shrine 2.
7. Determination introduces a lone rock, then alternates combat and timed exits. Cross the final 128 px gap to Shrine 3.

8. Heart of the Forest (P17, no gaps/hazards/enemies): Tay Yi farewell
   @8728 → **Guardian** trigger @9628 (actor @9848, 405), 6-line
   dialogue → clearing @10348 → discovery ceremony @10806.24 (walk to
   10694.24, seals, Heart rise/flight) → relic panel → Continue →
   wisdom dialogue → **ending cinematic** → chapter result.
   (Skip during the ceremony goes straight to the result.)

## 12. Where to change what

| Want to change | Edit |
|---|---|
| Platforms, spawn, goal, story/classic split | `scripts/environment.gd` (`STORY_GROUND`, `GROUND`, `FINAL_CHECKPOINT`/`FAREWELL`/`GUARDIAN_ENTRY`/`CLEARING`/`STORY_GOAL`, `SPEED`/gravity/jump) |
| Thorns, fragile spans/timings, boulders | `scripts/forest_hazards.gd` (`BUSHES`, `LEDGES`, `ROCKS`, phase constants) |
| Enemy routes, speeds, detection | `scripts/forest_patrol.gd` (`ROUTES` + constants) |
| Bolt stats | `scripts/arcane_bolt.gd` |
| Shrine positions/props | `scripts/story_forest.gd` (`SHRINE_PLATFORMS`, `PROPS`); shrine look in `scripts/checkpoint.gd` |
| Conversations (EN source) | `scripts/awakening.gd` (Tay Yi + wisdom), `scripts/stone_guardian.gd` (Guardian), `scripts/opening_story.gd` / `ending_story.gd` (captions), `scripts/trial_banner.gd` (banners) |
| Burmese text | `scripts/locales.gd` (`MY` dictionary) |
| Encounter triggers/perches | `scripts/tay_encounter.gd` (`VISITS`), `scripts/main.gd` (`_visit_due`, `_dispatch_story`) |
| Guardian/altar geometry | `scripts/stone_guardian.gd` (`approach`), `scripts/terrain/terrain_renderer.gd` (`ALTAR_AXIS`, `SANCTUARY_SCALE`), `scripts/relic_discovery.gd` (timings/standing/framing), `scripts/sacred_altar.gd` (`SEALS`) |

After moving platforms or timings, verify the route with
`godot --headless --path godot-game --script tests/game.gd --quit-after 60`
(per repo `AGENTS.md`).

## 13. Discrepancies and notes (verified against code)

- Story revision `story-combat-v3` keeps the 67-value combat-v1 observation and 12 actions. Enemy slots follow §4. Compare runs within the same simulation revision.
- **Section boundaries cut through platforms** (P03 @1357, P07 @3319,
  P12 @5705, P17 @8028) — sections are narrative beats on shared rest
  platforms, not terrain breaks.
- **Thorn visual vs collision:** sprites render ≈60/94 px wide and
  ~32 px tall, but collision crowns are inset (34×27 / 64×26) plus a
  low fringe — the effective lethal footprint is smaller than the art.
- **Unused locale entries:** `locales.gd` still carries “Press any key
  or tap to skip” and combined “Forest · Acquired” / “River · Locked” /
  “Mountain · Locked” strings, but no code displays them (the intro
  hint is “Skip Story”; panel slots are plain names, §6.5).
- **Presentation-only atmosphere:** `forest_atmosphere.gd`, ambience
  shaders and parallax joins add fireflies, butterflies, mist and
  waterfall presentation anchored to existing props/shrines. They do
  not change platforms, hazards, patrols, triggers or simulation;
  §9 terrain construction is unchanged.
