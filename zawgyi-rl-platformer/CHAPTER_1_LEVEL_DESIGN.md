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
> `terrain/terrain_renderer.gd`, `scenes/forest.tscn`, `scenes/stone_guardian.tscn`.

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
| World size | **11568 × 540** (right edge = last platform end) | **1550 × 540** |
| Spawn (feet) | **(80, 420)** | **(80, 420)** |
| Platforms | 17, at varying heights (§2) | 4, all at y=420 (§10) |
| Hazards / enemies | Thorn bushes, fragile ledges, boulders, 8 patrols (§3–§4) | **None** (`hazards == null`) |
| Shrines, dialogue, cinematics | Yes (§5–§7) | None |
| Timer | **Untimed** (`timed = false`) | 1200-step timeout |
| Simulator goal x | 11128 (see §6.4 — human completion fires earlier) | 1470 |
| HUD progress endpoint | x=10888 (clearing trigger) | x=1470 |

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
high-water mark, cannot be farmed); jump takeoff −0.5; safely passing a
gap (grounded at `next_segment_left + 8`) +4 once per gap; terminal
+100 (goal) / −40 (fall/timeout). Human Play does not display reward.
Action IDs: `0 Idle, 1 Left, 2 Right, 3 Jump, 4 Jump left, 5 Jump right`
(direction = `id % 3`, jump = `id ≥ 3`).

### Controls (Human Play)

A/D or ←/→ move · W/↑/Space jump (hold direction for diagonal) ·
**F** (or controller/touch staff pad) casts Arcane Bolt *after unlock*
(§8) · P/Esc pause · R full restart. Touch pads: left/right 102 px,
leap 126 px, attack 102 px (scaled by viewport; hit rect = diameter+12).

## 2. Story layout — platforms and gaps

Defined as `STORY_GROUND` in `environment.gd`. The 17 platforms tile the
route; consecutive platforms are separated by one gap each (16 gaps).

| # | Code idx | x range (inclusive) | Feet Y | Width | Gap before (width; Y change) | Terrain art (§9) | Notes |
|---:|---:|---|---:|---:|---|---|---|
| P01 | 0 | 0–560 | 420 | 560 | — (world left edge) | platform-01 | Entrance; spawn (80,420); opening Tay meeting here |
| P02 | 1 | 615–1060 | 420 | 445 | **55** (gap 560–615; 420→420) | platform-03 | |
| P03 | 2 | 1122–1647 | 420 | 525 | **62** (1060–1122; 420→420) | platform-04 | Arch prop + Tay visit 1 trigger at **x=1357** sit on this platform |
| P04 | 3 | 1717–2109 | 404 | 392 | **70** (1647–1717; 420→404, up 16) | platform-02 | Small thorn @1930 |
| P05 | 4 | 2189–2544 | 420 | 355 | **80** (2109–2189; 404→420, down 16) | platform-01 | Spirit #1 patrols here |
| P06 | 5 | 2629–3047 | 397 | 418 | **85** (2544–2629; 420→397, up 23) | platform-03 | Wide thorn @2790 |
| P07 | 6 | 3139–3719 | 410 | 580 | **92** (3047–3139; 397→410, down 13) | platform-04 | **Shrine 1 @3319**; Naga #2; Tay visit 2 @3344 |
| P08 | 7 | 3807–4137 | 380 | 330 | **88** (3719–3807; 410→380, up 30) | platform-02 | **Fragile last 120 px**; Spirit #3 |
| P09 | 8 | 4230–4520 | 350 | 290 | **93** (4137–4230; 380→350, up 30) | platform-03 | Small thorn @4370 |
| P10 | 9 | 4624–5012 | 374 | 388 | **104** (4520–4624; 350→374, down 24) | platform-01 | **Fragile last 120 px**; Spirit #4 |
| P11 | 10 | 5108–5418 | 345 | 310 | **96** (5012–5108; 374→345, up 29) | platform-02 | Wide thorn @5260 |
| P12 | 11 | 5525–6100 | 377 | 575 | **107** (5418–5525; 345→377, down 32) | platform-04 | **Shrine 2 @5705**; Spirit #5; **Boulder @5985**; Tay visit 3 @5715 |
| P13 | 12 | 6212–6487 | 409 | 275 | **112** (6100–6212; 377→409, down 32) | platform-03 | **Fragile last 120 px**; Naga #6 |
| P14 | 13 | 6585–6937 | 374 | 352 | **98** (6487–6585; 409→374, up 35) | platform-02 | Small thorn @6800; **Boulder @6650**; Spirit #7 |
| P15 | 14 | 7052–7320 | 398 | 268 | **115** (6937–7052; 374→398, down 24) | platform-01 | **Fragile last 120 px**; Naga #8 |
| P16 | 15 | 7425–7730 | 370 | 305 | **105** (7320–7425; 398→370, up 28) | platform-03 | Wide thorn @7575 |
| P17 | 16 | 7848–11568 | 405 | 3720 | **118** (7730–7848; 370→405, down 35) | platform-04 + sanctuary (§9) | **Shrine 3 @8028**; farewell, guardian, altar, clearing (§6) |

Gap widths grow monotonically-ish from 55 px to 118 px along the route;
every gap is crossable by the 159 px level jump, including the largest
(118 px with a 35 px drop-forward). `tests/game.gd` verifies every gap
with takeoffs 18–20 px before the lip. Continuous forward movement from
spawn reaches the simulator goal (x=11128) in 3684 steps (61.4 s);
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
| Heart of the Forest | 8028–11568 | 0 (rest of P17) | Farewell 8908 → Guardian 9988/10208 → Clearing 10888 → Altar 11346.24 |

P07, P12 and P17 are the shared "rest" platforms: each carries a shrine
and nearly the whole of the *next* section's opening dialogue beat.

## 3. Environmental hazards (story only)

Created only for `forest_story` (`forest_hazards.gd`). Player contact
body for all hazard tests: **20 px wide × 62 px tall** above the feet
point, swept (merged old+new rect) across each tick. Any hazard contact
sets reason `"Fall"` → shrine respawn (§7). **Route test note:** running
covers 144 px in the 48-tick thorn warning below, so the tested route
jumps ≈80 px before each bush.

### 3.1 Thorn bushes — 6 bushes

`BUSHES` = `[platform_idx, centre_x, visible_width]`. The visible sprite
is ≈60×32 px (small) / ≈94×32 px (wide), but **collision is smaller**:
an inset spike *crown* rect plus a shorter *fringe* rect; touching
either kills. Crown/fringe rects (world px, y down):

| # | Platform | Centre x | Surface Y | Visible w | Crown rect (collision) | Fringe rect (collision) |
|---:|---|---:|---:|---:|---|---|
| 1 | P04 (idx 3) | 1930 | 404 | 60 (small) | x 1913–1947, y 377–404 (34×27) | x 1905.5–1954.5, y 389–404 (49×15) |
| 2 | P06 (idx 5) | 2790 | 397 | 94 (wide) | x 2758–2822, y 371–397 (64×26) | x 2749.5–2830.5, y 382–397 (81×15) |
| 3 | P09 (idx 8) | 4370 | 350 | 60 (small) | x 4353–4387, y 323–350 (34×27) | x 4345.5–4394.5, y 335–350 (49×15) |
| 4 | P11 (idx 10) | 5260 | 345 | 94 (wide) | x 5228–5292, y 319–345 (64×26) | x 5219.5–5300.5, y 330–345 (81×15) |
| 5 | P14 (idx 13) | 6800 | 374 | 60 (small) | x 6783–6817, y 347–374 (34×27) | x 6775.5–6824.5, y 359–374 (49×15) |
| 6 | P16 (idx 15) | 7575 | 370 | 94 (wide) | x 7543–7607, y 344–370 (64×26) | x 7534.5–7615.5, y 355–370 (81×15) |

Entrance (P01–P03), shrine platforms' shrine areas, and the final
clearing have **no thorns**.

### 3.2 Fragile (crumbling) ledges — 4 ledges

`LEDGES = [7, 9, 12, 14]` (P08, P10, P13, P15). Each replaces the **last
120 px** of that platform's surface at the same elevation; the approach
terrain before the span is ordinary solid ground.

| Platform | Fragile span (x) | Surface Y | Centre x |
|---|---|---|---:|
| P08 (idx 7) | 4017–4137 | 380 | 4077 |
| P10 (idx 9) | 4892–5012 | 374 | 4952 |
| P13 (idx 12) | 6367–6487 | 409 | 6427 |
| P15 (idx 14) | 7200–7320 | 398 | 7260 |

Phase timeline (ticks @60 Hz), all started by the first downward
surface-crossing onto the span (`supports()`), and **never paused by
leaving the ledge**:

1. `STABLE` — solid. First landing/walk-on enters `WARNING` (that same
   crossing still lands; walking on the lip counts).
2. `WARNING` — **48 ticks (0.8 s)**, still solid/supporting.
3. `COLLAPSING` — `ceil(6 frames × 60/12 fps) =` **30 ticks**, support ends.
4. `INACTIVE` — **240 ticks (4 s)**, gap where the ledge was.
5. `REGENERATING` — fades in over **18 ticks**, becomes `STABLE` only
   once that 18-tick fade elapsed *and* the 120×34 px volume above the
   span is clear of the player's swept body.

### 3.3 Falling boulders — 2 boulders

`ROCKS = [[11, 5985, 90, 72], [13, 6650, 72, 72]]` (platform idx, centre
x, trigger half-width, warning ticks). Collision radius **29 px**.

| # | Platform | Centre x | Surface Y | Trigger zone (feet x, feet y ≤ surf+4) | Initial centre / bottom |
|---|---|---|---|---|---|
| 1 | P12 (idx 11) | 5985 | 377 | **5895–6075** (±90) | centre y=46, bottom y=75 |
| 2 | P14 (idx 13) | 6650 | 374 | **6578–6722** (±72) | centre y=43, bottom y=72 |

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

Note: Boulder 2's centre (6650) is also Spirit #7's left patrol edge on
the same platform (P14) — the spirit bobs at y≈270±6 while the rock
starts at y=43, so they never overlap visually.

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
| 1 | Spirit (flying) | P05 (4), surf 420 | **2320–2410** | 390 (=420−30 flight height) | 2 | 72 px/s | 186 px |
| 2 | Naga (ground) | P07 (6), surf 410 | **3505–3585** | 410 (feet on surface) | 3 | 54 px/s | 144 px |
| 3 | Spirit | P08 (7), surf 380 | **3920–4015** | 275 (=380−105) | 2 | 72 px/s | 186 px |
| 4 | Spirit | P10 (9), surf 374 | **4760–4860** | 273 (=374−101) | 2 | 72 px/s | 186 px |
| 5 | Spirit | P12 (11), surf 377 | **5820–5910** | 279 (=377−98) | 2 | 72 px/s | 186 px |
| 6 | Naga | P13 (12), surf 409 | **6305–6334** | 409 | 3 | 54 px/s | 144 px |
| 7 | Spirit | P14 (13), surf 374 | **6650–6680** | 270 (=374−104) | 2 | 72 px/s | 186 px |
| 8 | Naga | P15 (14), surf 398 | **7145–7173** | 398 | 3 | 54 px/s | 144 px |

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
- **INVESTIGATE** (Spirit only, after detect): if player is >80 px
  away horizontally, approach at 72 × 0.6 = **43.2 px/s** toward
  `clamp(feet.x − sign·80, home ± 64)` further clamped to the patrol
  bounds. If the clamped goal isn't in the player's direction, it
  stays and threatens in place instead.
- **THREATEN**: Naga holds position and tracks facing; Spirit holds
  after reaching its preferred 80 px standoff.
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
base fraction 1203/1248, mint glow (radius 62, 30 motes burst),
no collision.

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
**Chapter I intro card** (4.2 s, skipped by any key/tap; absent under
reduced motion): numeral `I` / `၁`, texts **CHAPTER I** (အခန်း ၁) ·
**Himavanta Forest** (ဟိမဝန္တာတော) · **The Awakening** (နိုးထခြင်း) ·
hint **Press any key or tap to skip** (ကျော်ရန် ခလုတ်တစ်ခုနှိပ်ပါ သို့မဟုတ် ထိပါ).
During 1.6–3.65 s the hero walks in from the left edge to spawn (80, 420)
while the card fades. The intro ends into **Tay Yi visit 0** (§6.2) —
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
| 0 — Opening meeting | Automatic after chapter intro; hero at spawn (80, 420), perch **(174, 420)** (hero+94) | from right, rise 188 | `lines(0)`, 6 lines | **Arcane Bolt unlocked** (§8); notice "Arcane Bolt: tap the staff or press F." |
| 1 — Courage intro | `x ≥ 1357` (absolute, on P03), perch hero+88 | from right, rise 164 | `lines(1)`, 2 lines | Banner `TRIAL I — COURAGE` |
| 2 — Trust intro | Shrine 1 reached **and** `x ≥ 3319+25 = 3344` (P07), perch hero+91 | from right, rise 152 | `lines(2)`, 2 lines | Banner `TRIAL II — TRUST` |
| 3 — Determination intro | Shrine 2 reached **and** `x ≥ 5705+10 = 5715` (P12), perch hero+88 | from **left**, rise 204 | `lines(3)`, 3 lines | Banner `TRIAL III — DETERMINATION` |
| 4 — Farewell | Shrine 3 reached **and** `x ≥ 8028+880 = 8908` (= `FAREWELL`, P17), perch hero+106 | from right, rise 174 | `lines(4)`, 3 lines | No banner; Guardian now eligible |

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

**Stage 4 — farewell (x=8908):**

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

- **Guardian actor position: (10208, 405)** on P17
  (`GUARDIAN_ENTRY + approach = 9988 + 220`, feet on the 405 surface).
  Sprite height 108 px; starts dormant, tinted grey `88877d`.
- **Trigger:** grounded `x ≥ 9988` (= guardian.x − 220 `approach`),
  after Tay Yi's farewell, once only per run (state `DORMANT` →
  `COMPLETED`; stays idle until a full restart).
- Sequence: camera pans between hero (facing right) and guardian
  (0.55 s, skipped under reduced motion) → 8-frame awakening clip with
  stone-hum loop (gain×0.24), camera rumble (shake 1.4 px) and 7 stone
  chips → `idle` → 0.32 s pause → dialogue. The Guardian is **not** a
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
activation **8008** → farewell **8908** (900 px = 5 s) → Guardian
trigger **9988** (1080 px = 6 s) → clearing **10888** (900 px = 5 s).
HUD journey progress ends at 10888.

**Discovery trigger:** grounded `x ≥ 10888` (`CLEARING`) with Guardian
`COMPLETED`. Simulation freezes; the ceremony (`relic_discovery.gd`,
extends `sacred_altar.gd`) plays:

| Beat | Timing | Detail |
|---|---|---|
| Hero walk-in | 2.0 s | Hero walks from wherever he froze to the ceremony spot **(11234.24, 405)**; camera moves to framing point **(11304.24, 333)** (anchor +(−42,−72)) and discovery zoom ×1.04 (zoom skipped under reduced motion) |
| Three seals | 1.0 s each, in trial order | Source-px (700/739/778, 223) in the sanctuary painting → world **(11329.86, 426.84)**, **(11346.24, 426.84)**, **(11362.62, 426.84)**; stone hum pitch rises 0.85 → 0.99 → 1.13 |
| Heart reveal | `reveal_seconds` = 3.0 s | Heart (`heart-of-forest-float.png`, 8 cells @6 fps, scale 0.23) rises **80 px** from socket **(11346.24, 387.78)** to peak **(11346.24, 307.78)**; sparkle sound |
| Acquisition flight | `flight_seconds` = 2.0 s | Heart flies (arc +30 px, +6 reduced) to target **(11257.24, 363)** (ceremony +(23,−42)). At 80% of the flight the relic **registers** (`forest_heart` saved) + pickup sound + pulse |
| Relic panel | modal, waits for Continue | **SACRED RELIC ACQUIRED** · **Heart of the Forest** · "The wisdom of nature resides within you." · slots: Forest · Acquired / River · Locked / Mountain · Locked · **1 of 3 Sacred Relics Discovered** · button **Continue** |
| Wisdom dialogue | 5 lines (§ below) | Tay Yi perched at **(11386.56, 396.18)** (source px 835,150), idle/talk poses; hero idle facing right |
| Ending cinematic | only via Continue | 3 shots (§6.6), then chapter result |

Burmese panel strings: အထွတ်အမြတ် ရတနာ ရရှိပြီ · တောရဲ့နှလုံးသား ·
သဘာဝတရားရဲ့ ဉာဏ်ပညာဟာ သင့်ရင်ထဲမှာ ကိန်းအောင်းနေပြီ · တော · ရရှိပြီ /
မြစ် · ပိတ်ထားဆဲ / တောင် · ပိတ်ထားဆဲ · အထွတ်အမြတ် ရတနာ ၃ ပါးအနက် ၁ ပါးကို တွေ့ရှိပြီ ·
button ဆက်ရန်.

Skipping *before* Continue (Skip Story during the ceremony) jumps
straight to the chapter result — no ending cinematic, no wisdom
dialogue. The simulator goal at **x=11128** (`STORY_GOAL = CLEARING +
240`) is *not* what ends a human run — grounded dispatch at 10888 fires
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
pause and suspension) · **Deaths** · **Trials completed** (n/3) ·
"Chapter II — Sacred River: Coming Soon" · buttons Replay Chapter /
Main Menu. Burmese: အခန်း အောင်မြင်စွာ ပြီးဆုံးပြီ · တောရဲ့နှလုံးသားကို
ရရှိပြီ · ခရီးကြာချိန် · သေဆုံးအကြိမ်ရေ · ကျော်ဖြတ်ခဲ့သော စမ်းသပ်မှုများ ·
အခန်း ၂ — မြင့်မြတ်သောမြစ် မကြာမီ လာမည်.

## 7. Respawns, resets and persistence

| Event | Effect |
|---|---|
| Fall (gap, thorn, fragile collapse, enemy, boulder) | Input cleared; hero restored **stationary** at last activated shrine (or entrance spawn (80,420)); camera relocates under the fall fade (0.9 s cinematic; skipped at ≠1× speed or reduced motion). Steps, furthest-x, gap credits, shrine activations, finished Tay visits, bolt unlock and journey/death counters **survive**. Hazards reset fully: enemies to spawn (HP/pos/state), fragile ledges `STABLE`, boulders `WAITING`, bolt shots/cooldown cleared (unlock kept) |
| Full restart (R / pause / result dialog) | Whole run rebuilt: `play(false)` — chapter intro + opening Tay meeting replay, shrines inactive, bolt **re-locked**, counters zeroed |
| Checkpoint retry | Same scene/run: no intro, no Tay replay for finished visits |
| Saved flags (`user://settings.cfg`) | `opening_seen` (opening finished/skipped), `game/relic_forest_heart` (once, at acquisition), `game/chapter_1_complete` (at discovery finish). Replay preserves both relic/chapter flags. No checkpoint file is written |
| Debug jumps | `OS.is_debug_build()` only; sessions excluded from campaign writes (§11) |

## 8. Arcane Bolt (combat)

Unlocked by Tay Yi visit 0 (also unlocked in debug runs and the
combat-v1 bridge); kept across checkpoint retries. `arcane_bolt.gd`:

- Activation captures facing; Human Play releases after **9 ticks** (frame 4 at 20 fps). Combat-v1 retains 12 ticks at 16 fps. In both profiles,
  one horizontal bolt releases from **feet − (0, 46)**.
- Travel **7.5 px/tick (450 px/s)**, max range **410 px**; initial
  sweep includes the 40 px to the staff tip so point-blank shots hit.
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
at **x = 11096.76**. Both use source columns [145, 1267) at scale
**0.42**, grass line y=171 → world y=405. The altar anchor is
**(11346.24, 405)** (world right edge minus `(1267−739) × 0.42`). This
is visual only — segment 17 collision, encounter distances and HUD
progress are unchanged.

### Scenery props (28, non-colliding)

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
| P02 | 800 (420) | fallen tree | 118 | no |
| P02 | 935 (420) | mushrooms | 42 | yes |
| P03 | **1357** (420) | ancient archway (= Courage gate / visit-1 trigger) | 192 | no |
| P03 | 1496 (420) | stone lantern | 74 | yes |
| P04 | 1817 (404) | ruined pillars | 127 | no |
| P05 | 2374 (420) | fallen tree | 102 | yes |
| P06 | 2863 (397) | ruined pillars | 156 | yes |
| P07 | 3545 (410) | mushrooms | 44 | yes |
| P08 | 3951 (380) | guardian statue | 125 | no |
| P09 | 4462 (350) | mushrooms | 39 | no |
| P10 | 4812 (374) | ruined pillars | 132 | no |
| P11 | 5173 (345) | mushrooms | 48 | yes |
| P12 | 5939 (377) | guardian statue | 146 | yes |
| P13 | 6297 (409) | stone lantern | 85 | no |
| P14 | 6762 (374) | ancient archway | 210 | yes |
| P15 | 7124 (398) | guardian statue | 138 | no |
| P16 | 7493 (370) | stone lantern | 95 | yes |
| P17 | 8113 (405) | stone lantern | 76 | no |
| P17 | 8326 (405) | fallen tree | 103 | yes |
| P17 | 8438 (405) | mushrooms | 30 | no |
| P17 | 8685 (405) | stone lantern | 65 | yes |
| P17 | 9138 (405) | ruined pillars | 112 | no |
| P17 | 9338 (405) | stone lantern | 81 | yes |
| P17 | 9523 (405) | ancient archway | 204 | yes |
| P17 | 9778 (405) | ruined pillars | 149 | yes |
| P17 | 10318 (405) | stone lantern | 94 | no |

(P17's last prop at 10318 sits just past the Guardian actor at 10208.)

## 10. Classic layout (contrast — Watch AI / training only)

`forest_classic`: world 1550×540, spawn (80, 420), goal **x=1470**,
four flat platforms at y=420: `[0,280]`, `[345,650]`, `[715,1050]`,
`[1125,1550]` — gaps **65** (280–345), **65** (650–715), **75**
(1050–1125). No hazards, enemies, shrines, dialogue or bolt. Watch AI
stops on goal/fall/step **1200**; the observation is the 8-feature
contract (`x/world, gapDistance/300, gapWidth/100, height/220, vx/180,
vy/450, grounded, goalDistance/world`) — it cannot represent story
terrain heights above/below 420, fragile support, or patrols, which is
why story play is never fed to classic policies.

## 11. Route summary (player's-eye order)

1. **Opening cinematic** (4 shots, 26 s, skippable) → save `opening_seen`.
2. **Chapter intro card** (4.2 s) with hero walk-in to spawn (80, 420).
3. **Tay Yi meeting** on P01 → dialogue stage 0 → **Arcane Bolt unlocked**.
4. Entrance gaps (55, 62) → at **x=1357** (archway on P03): Tay Yi visit 1
   → banner TRIAL I — COURAGE.
5. Courage: gap 70↑ to P04 (small thorn @1930) → gap 80 to P05 (Spirit
   2320–2410) → gap 85↑ to P06 (wide thorn @2790) → gap 92 to P07 →
   **Shrine 1 @3319** (respawn; banner "Trial of Courage Completed") →
   Tay Yi visit 2 @3344 (on landing if jumped past) → banner TRIAL II →
   Naga #2 patrols the rest of P07 @3505–3585.
6. Trust: gap 88↑ to P08 (Spirit #3 @3920–4015; fragile 4017–4137) →
   gap 93↑ to P09 (thorn @4370) →
   gap 104 to P10 (Spirit #4 @4760–4860; fragile 4892–5012) → gap 96↑
   to P11 (wide thorn @5260) → gap 107 to P12 → **Shrine 2 @5705** →
   Tay Yi visit 3 @5715 → banner TRIAL III.
7. Determination: gap 112 to P13 (Naga #6 @6305–6334; fragile
   6367–6487) → gap 98↑ to P14 (Boulder @6650±72; Spirit #7
   @6650–6680; small thorn @6800) → gap 115 to P15 (Naga #8
   @7145–7173; fragile 7200–7320) → gap 105↑ to P16 (wide thorn
   @7575) → gap 118 to P17 → **Shrine 3 @8028**.
8. Heart of the Forest (P17, no gaps/hazards/enemies): Tay Yi farewell
   @8908 → **Guardian** trigger @9988 (actor @10208, 405), 6-line
   dialogue → clearing @10888 → discovery ceremony @11346.24 (walk to
   11234.24, seals, Heart rise/flight) → relic panel → Continue →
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

- **Combat action IDs:** `PROJECT_CONTEXT.md` describes combat-v1 as
  "adds ID 6". Current `environment.gd` defines **12** combat action IDs
  (6 base movement × attack flag; `action ≥ 6` sets the cast request and
  `action % 6` resolves movement). Human play uses the separate
  fresh-press `attack` input, unaffected.
- **Section boundaries cut through platforms** (P03 @1357, P07 @3319,
  P12 @5705, P17 @8028) — sections are narrative beats on shared rest
  platforms, not terrain breaks.
- **Thorn visual vs collision:** sprites render ≈60/94 px wide and
  ~32 px tall, but collision crowns are inset (34×27 / 64×26) plus a
  low fringe — the effective lethal footprint is smaller than the art.
- All platform, hazard, enemy-route, shrine and encounter coordinates
  above were cross-checked against `PROJECT_CONTEXT.md` §5/§11.6 and
  match the code constants; no coordinate discrepancy was found.
