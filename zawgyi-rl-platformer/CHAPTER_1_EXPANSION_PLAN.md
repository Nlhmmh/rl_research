# Chapter I expansion plan · Himavanta Forest

**Zawgyi: Quest for the Philosopher’s Stone · Phase 4.3.1 design with Phase 4.3.3 terrain update**

## Phase 4.3.3 implementation record

The [debug preview](README.md#explore-the-expanded-forest--phase-433)
implements the bank and top tables below exactly. Encounter columns, save
activation, restoration and combat remain proposals. [Godot checks](godot-game/tests/expanded.gd)
covered every main gap from rest and at speed, all 27 upper entries and
transitions, eight return drops, five walkable seams, short release, grace,
retry and the temporary goal. These were individual simulations. No jump
or collision adjustment was needed. A desktop contact sheet exposed
foreground overlap and gaps in cropped supports. The frame now tracks the
viewport and supports use opaque source regions. Recheck the final result
in motion on desktop, web and mobile.

### Source art audit

All 26 filenames were present under `godot-game/assets/expansion/`. The
Guardian directories are nested there under `characters/stone-guardian/sprites/`
and `effects/guardian/`. The requested `raw_assets/references/chapter-01-expansion/`
guides were absent. Registration uses measured alpha, visual inspection
and the atlas. Original PNGs are unchanged. No obvious baked checkerboards
were visible. The basin is opaque and the falls wall nearly opaque. Both
use softened backdrop edges. Pale painted streaks remain in the wall even
with flow, mist emitters and waterfall audio disabled.

| Supplied forest PNGs | Actual pixels | Runtime treatment |
|---|---|---|
| retort-hall, temple | 1280×640 | Recessed paintings behind independent supports |
| bridge-pair, channel | 1024×256 | Two independent E4/E5 cuts and a segmented dry conduit |
| camp, tablet | 661×397, 458×573 | Grounded camp and E6/E13/E23 inscriptions |
| tree-spine, tree-boughs, bound-roots | 1408×704 | Root fan registered to T13 at world origin (6910,−710) for the spine image, seven branch windows and three separate vine groups |
| knot | 512×512 | 36 px overlay at each planned target |
| falls-wall, falls-shelves, basin, ravine-spurs | 1408×704 | Rear scenes and ten fitted rock cuts with highlighted rims |
| temple-tops | 2048×512 | Three separate caps aligned to B1–B3 |

The supplied connected branches, cliffs and vines lack the planned isolated,
registered layers. Request separated, atlas-aligned masters for seamless
edges and independent cleansing animation. The current crops preserve aspect
ratio but some cut edges and painted background ledges may remain visible.
The temporary marker at x24513 uses the existing stone and result screen.

Guardian sheets were inspected only. Expose, invoke, slam and stagger are
1493×640. Kneel and shift are 1621×608. The 4×2 poses are recognizable,
including the two blank trailing stagger cells. Widths do not divide evenly
by four and feet vary across cells. Repack to the specified pivot before
animation. Core and renewal are 2816×352, release and seal 1449×182, wave
1255×210. Several glow tails touch cell boundaries. Re-export with padding
and integer cells, regenerating clipped frames if isolated sources are
unavailable. No Guardian sheet or effect is wired into gameplay.

Next is 4.3.4 for enemies, traps and checkpoint progression. Story,
restoration, Guardian combat and future research work remain separate.

## Executive summary

Give the player a choice that the last alchemists missed. Break the corruption with the staff, or leave a creature undisturbed and find a path above it. At the temple the staff becomes a tool for releasing trapped light. The Guardian survives, the water runs again and the first relic follows Zawgyi willingly.

Proposed **forest_story_expanded_v1** spans 24,953 px, with 40 banks (34 gaps and five flush joins), 24 raised field surfaces plus three arena shelves, 23 patrols, 21 field traps, nine saves, three seals and one three-phase duel. Keep one-hit death, unlimited human time and the current controls. No kill quotas, extra currencies or new movement verbs.

**Pacing hypothesis, first visit without deaths.** Budget 136 s running, 34 × 3–5 s choosing jumps, 18 × 5–9 s reading or solving encounters, 4 × 30–60 s exploring forks beyond direct passage, 60–120 s experimenting with discoveries, 130–210 s for first-view story and 65–120 s for combat at the temple. Approximately 12–19 minutes, less with skips. Target 20–30 for curious players who double back, compare routes and investigate the restored forest. This is a stretch goal, not a measured duration. The optional spring reflection gives closure without replaying the level. Do not budget deaths, repeated scenes or artificially closed attack windows. If exploration runs short, test more playable side paths before increasing length.

## Baseline and dependencies

Inspected at `93e09c1`. See [quick start](README.md), [project context](PROJECT_CONTEXT.md), [original chapter](CHAPTER_1_LEVEL_DESIGN.md) and [game rules](AGENTS.md). All numbers below this baseline are proposals or calculations unless identified as current. Paths below start in [Godot scripts](godot-game/scripts/).

* [environment.gd](godot-game/scripts/environment.gd) owns fixed ticks. Classic is 1550×540, four banks, goal 1470, six actions and 1200-step cap. Human uses STORY + HUMAN_V2. Default STORY also serves combat-v1 with a different jump/cast profile and 6000-step bridge cap. Preserve the entire 17-bank, 16-gap story-combat-v3 path, including LOOKOUT 5234–5322 at y265, spawn 80/420, goal 10588 and width 11028.
* [forest_hazards.gd](godot-game/scripts/forest_hazards.gd) builds projectile solids and eight patrols from indexed ground, two thorn beds, four fragile right ends and two rocks. It advances before landing. [forest_patrol.gd](godot-game/scripts/forest_patrol.gd) constrains investigation to route limits. Detect and recovery still hurt on contact. [arcane_bolt.gd](godot-game/scripts/arcane_bolt.gd) sweeps before patrol movement. Human cooldown 36 ticks, six-tick input buffer, release after nine ticks at **current** feet −46 with facing locked at cast, first sweep 40 then 7.5/tick up to another 410. Terrain grows by 12 and foes by 16 for shots. Ground shots overlap Naga by only 2 px vertically. Preserve level firing lanes.
* [story_forest.gd](godot-game/scripts/story_forest.gd) activates shrines 20 px before centres 3319, 5705, 8028. Distinguish the design guide's third shrine centre from FINAL_CHECKPOINT 8008, the threshold used for timed offsets. [main.gd](godot-game/scripts/main.gd) ties banners and visits to shrine counts, HUD to CLEARING 10348 and dispatch to grounding. [stone_guardian.gd](godot-game/scripts/stone_guardian.gd) triggers 220 px before the actor and ends at dialogue completion. Today that state permits discovery. It cannot authorize victory in the expansion.
* [terrain_renderer.gd](godot-game/scripts/terrain/terrain_renderer.gd) maps 17 art indices, one tree and a special sanctuary join. [camera_controller.gd](godot-game/scripts/camera_controller.gd) constrains view to height 540, minimum width target 460 and feet fraction .78. [parallax_controller.gd](godot-game/scripts/parallax_controller.gd) has six separately transformed sheets. Current fall is feet >590. D25 at 555 would leave only 35 px of fall and sit outside the camera bounds.
* The guide's five regions, three shrines and dialogue ending describe the reference. Its shrine coordinates are not all activation thresholds. The game rules currently keep Guardian presentation-only. Before 4.3.6 explicitly reconcile that rule for the new human layout only. Keep the actor visual and put new attack logic in Godot simulation. No repository rules or reference content change in this phase.

## Route atlas

Coordinates in px, right and down positive. Letters identify sections, numeric suffixes are unique bank IDs. **CP** denotes save number. Width = R−L. Gap and Δy are from previous bank. Flight column gives descending crossing tick and minimum landing inset for a running takeoff 30 px before the previous edge. Art 1–4 follows the renderer order. N Naga, S Spirit, T thorn, R rock, F fragile. All main tops inclusive, one-way to feet, solid downward to shots. At flush joints merge collision runs and keep IDs for events.

|A1|0–560|420|560|0|0|walk|1|walk|
|A2|615–1000|405|385|55|-15|51 / 68|3|jump|
|A3|1068–1838|420|770|68|15|56 / 70|4|Tay target CP1 arch|
|C4|1898–2318|355|420|60|-65|40 / 30|3|E1|
|C5|2358–2943|320|585|40|-35|48 / 74|2|N E2|
|C6|3048–3648|385|600|105|65|62 / 51|1|S T|
|C7|3738–4414|410|676|90|25|57 / 51|4|CP2 N|
|C8|4458–4868|345|410|44|-65|40 / 46|2|S F|
|C9|4938–5543|300|605|70|-45|45 / 35|4|N T E3–6|
|C10|5608–6128|340|520|65|40|59 / 82|2|S camp|
|C11|6238–6918|400|680|110|60|61 / 43|4|CP3 Trust|
|T12|6993–7648|360|655|75|-40|47 / 36|3|N E7–13|
|T13|7693–8045|295|352|45|-65|40 / 45|3|F|
|T14|8113–8423|265|310|68|-30|48 / 46|4|S|
|T15|8463–9090|200|627|40|-65|40 / 50|3|N|
|T16|9193–9683|260|490|103|60|61 / 50|2|R F|
|T17|9763–10449|295|686|80|35|58 / 64|4|CP4 S|
|T18|10503–11001|230|498|54|-65|40 / 36|3|N F S|
|T19|11043–11585|195|542|42|-35|48 / 72|4|N E14 T|
|T20|11693–12078|215|385|108|20|56 / 30|2|F|
|T21|12173–12838|300|665|95|85|64 / 67|4|CP5 Resolve|
|D22|12943–13581|340|638|105|40|59 / 42|1|N T E15–19|
|D23|13673–14088|435|415|92|95|65 / 73|2|R F|
|D24|14203–14488|480|285|115|45|60 / 35|2|rest|
|D25|14583–15203|555|620|95|75|63 / 64|3|N R|
|D26|15263–15918|495|655|60|-60|42 / 36|4|CP6 S|
|D27|15963–16229|455|266|45|-40|47 / 66|2|F|
|D28|16283–16623|390|340|54|-65|40 / 36|2|N|
|D29|16733–17318|465|585|110|75|63 / 49|2|F E20–24|
|D30|17403–17891|505|488|85|40|59 / 62|3|S T|
|D31|17953–18583|445|630|62|-60|42 / 34|4|N|
|D32|18623–18995|380|372|40|-65|40 / 50|2|F|
|D33|19063–19683|340|620|68|-40|47 / 43|2|N R|
|D34|19793–20478|365|685|110|25|57 / 31|4|CP7 farewell|
|J35|20563–21223|405|660|85|40|59 / 62|4|inscription|
|J36|21223–21803|405|580|0|0|walk|4|CP8|
|J37|21803–22703|405|900|0|0|walk|4|Guardian B1–3|
|H38|22703–23353|405|650|0|0|walk|4|CP9|
|H39|23353–23853|405|500|0|0|walk|3|spring|
|H40|23853–24953|405|1100|0|0|walk|4|relic ending|

### Section diagrams and landmarks

Read left to right. The four forks share entry and exit banks, never a required save. A turn back along a stable upper path is welcome where the reverse jump fits. No return trip required.

~~~text
A   1 ↗ 2 ↘ 3 · bird · practice · CP1
C   4[E1] ↗ 5[E2] ↘ 6 ↘ 7 CP2 ↗ 8 ↗ 9 ┬ E3 ↗ E4! ↗ E5! ↘ E6 ┐
                                       └ N · thorns → 10 S ──┴ camp → 11 CP3
T   12 ┬ E7 ↗ E8 ↗ E9 ↗ E10 ↗ E11 ↗ E12 ↘ E13 ┐
       └ N → 13! ↗ 14 S ↗ 15 N ───────────────┴ 16! → 17 CP4
    17 ↗ 18! ↗ 19[E14] ↘ 20! ↘ 21 CP5
D   22 ┬ E15 ↗ E16 ↘ E17 ↘ E18 ↘ E19 ┐
       └ N · thorns ↘ 23 rock! ↘ 24 ─┴ 25 basin ↗ 26 CP6 ↗ 27! ↗ 28
    29 ┬ E20 ↗ E21 ↗ E22 ↗ E23 ↘ E24 ┐
       └ ledge! ↘ 30 S · thorn ↗ 31 N ┴ 32! ↗ 33 ↘ 34 CP7
J   35 lintel — 36 CP8 — |37 B1 ↗ B2 ↘ B3 · Guardian| gate
H   38 CP9 — 39 spring — 40 altar → river film
~~~

* **Courage · Forgotten Ruins.** E1 teaches vertical choice, E2 offers a first bypass. At C9 a roofless distillery spans the gorge. Lower stair goes past jars, Naga, thorns and Spirit. Upper stair is a fast commitment across two breaking spans (!) between intact pillars. Stop on E6 to read the builders' warning, drop into a quiet camp. Position rear piers at 5140, 5440, 5650 and 5820. Paint broken arch ribs behind the gap, never a false walkable line.
* **Trust · Ancient Tree Ascent.** One spreading tree rooted at 7900 in the ravine behind T13. Trace each of seven boughs back to the trunk, alternate near/far limbs and expose the left lip against pale mist. Climb 390 px from the roots to E12, free knots, find three names and see the dry falls in silhouette. The upper Spirit tests aerial aim. The direct root path trades precision for combat. E13's wide fork is a lookout and rest. E14 later recalls the same jump above thorns.
* **Determination · Waterfall Descent.** At D22 choose a steep lower line with a 95 px drop, boulder and broken lip or climb onto E15–16 for an exposed sequence of staggered shelves above the chute. E17 provides a firing position before E18. Spray stains and hanging roots show where water once ran. Only a hollow drip and wind remain. D24 is a broad visual pause before the basin even though the shelf is short.
* **Determination · Deep Forest Ravine.** Descend 255 px from CP5 to D25 under dark ferns. Climb the opposite wall via broad D26, narrow D27 and D28. A second fissure at D29 offers a high mineral seam with a timed rock and a shrine carving, or a shorter combat line under it. Emerging at D34, the same pipe becomes the temple rail. The luminous exit is visible before the final climb.

### Raised tops and joins

All E and B tops are one-way, transparent to shots. Source is the preceding row unless “on” specifies the main bank of takeoff. Values are world px and ticks. Last column is landing x relative to destination L. IDs follow the diagrams. Render rear supports down to local banks or the ravine wall. No solid decorative sides. Use E1 tree source (500,650) at .25 scale, E2 root, E14 carved cap. The four long paths use the landmark kits below.

|ID|L–R|y|width|gap or origin|Δy|tick|inset|
|---|---|---:|---:|---|---:|---:|---|
|E1|2030–2118|285|88|on 4|-70|39|33–51|
|E2|2500–2740|250|240|on 5|-70|39|33–51|
|E3|5060–5220|230|160|on 9|-70|39|33–51|
|E4|5260–5430|170|170|40|-60|42|56–74|
|E5|5500–5680|130|180|70|-40|47|41–59|
|E6|5740–5900|185|160|60|55|61|93–111|
|E7|7120–7280|290|160|on 12|-70|39|33–51|
|E8|7320–7500|225|180|40|-65|40|50–68|
|E9|7550–7730|160|180|50|-65|40|40–58|
|E10|7770–7960|95|190|40|-65|40|50–68|
|E11|8000–8190|30|190|40|-65|40|50–68|
|E12|8230–8390|-30|160|40|-60|42|56–74|
|E13|8430–8890|30|460|40|60|61|113–131|
|E14|11310–11490|125|180|on 19|-70|39|33–51|
|E15|13070–13300|270|230|on 22|-70|39|33–51|
|E16|13345–13565|205|220|45|-65|40|45–63|
|E17|13645–13815|225|170|80|20|56|58–76|
|E18|13865–14105|255|240|50|30|58|94–112|
|E19|14200–14365|315|165|95|60|61|58–76|
|E20|16870–17120|395|250|on 29|-70|39|33–51|
|E21|17165–17415|330|250|45|-65|40|45–63|
|E22|17485–17750|275|265|70|-55|43|29–47|
|E23|17800–18050|215|250|50|-60|42|46–64|
|E24|18110–18365|275|255|60|60|61|93–111|
|B1|21903–22043|335|140|on 37|-70|39|33–51|
|B2|22083–22223|270|140|40|-65|40|50–68|
|B3|22263–22403|335|140|40|65|62|116–134|

## Jump audit · calculated, no playtest

Use the actual HUMAN_V2 update order, with no second physics implementation. At 60 Hz direction reversal first zeroes vx. Speed approaches ±180 by 60 per tick (1, 2, 3 px from rest), neutral by 90 (1.5 then 0 px). Jump edge loads 9 ticks of buffer, grounded grace loads 7. Launch tick sets −390 without gravity. Held ascent adds 15 each subsequent tick. Releasing early caps upward speed at −180 before gravity. A one-tick press rises only 23 px. Teach holding through the apex before the paired climbs. Release and press again for each jump.

Summing the velocities gives **Δy(n) = n(n−53)/8**, peak −87.75 on ticks 26–27. For each nonzero gap above take the first integer n ≥ 27 with Δy(n) ≥ destination difference. Travel 3n, or 3n−3 from rest. Example D26 at tick 41 gives −61.5, tick 42 gives −57.75, so it lands 126−60−30 = 36 px inside. Flat range 159. For every main jump use feet R−30 through R−12 (seven running samples), full hold, then neutral on landing. Worst standing launch still leaves 27 px. Largest main inset is 100, braking adds 1.5. No grace or buffer required. Use same rule on fragile exits **with a running start**. Jump checks use feet x at crossing tick, never body width as extra reach.

* “On” jumps use L−84…L−66 at full speed, all others the main lip rule. B3 can also be entered from floor. For B2→B3 move launch to R−42…R−24 (104–122 inside) for extra braking. E22 has 29 px minimum running inset. On wide drops release direction midair to shorten travel. For practice on flat ground a one-tick press returns at tick 27 (81 px), useful on the camp stones without committing to a high path. Never require a short press.
* Exit E1/2/6/13/14/19/24 by walking to R+18…30 then braking in air, falling respectively 70/70/155/170/70/165/170 px onto C4/C5/C10/T15/T19/D24/D31. From rest vertically use n(n+1)/8 ≥ drop after stepping off, allowing one edge tick. Keep holding right only until beyond support. Thus E19 arrives near 14390 with room to reset. Do not blindly run off at full speed. On E13 and E24 walk beyond lower Nagas first. If a previous gap lands beyond the desired fork takeoff, walk left on that same bank to line up. Mark both starts.
* Body sweeps ±10 x and 62 above feet. Reserve first 105 px on each main bank for arrivals and final 100 for approach (F timed exception). Start new encounters from a stop. Use ≥130 px from main patrol centres to either edge, except the overhead T18 Spirit. Its right limit is 96 px from the lip, deliberately over the slab. Even with bob it clears a walking head by 30 px. The earliest launch at 10971 leaves 66 px horizontal separation against 19.5 required. Never ask for a jump directly beneath it. Account for the previous body too. For N exclude centre ±27 and feet within 32 above through 62 below its feet (actual N spans y−32 to y). For S exclude x ±19.5 and player feet from baseline−18 to baseline+80 including bob. Extend to both endpoints of motion each tick. The safe route never relies on moving through an enemy during detection. A Spirit 110 up leaves 30 px headroom walking but can catch a jump.
* For T launch at centre−84 to −75, full speed and hold. Even wide fringe expands to ±50.5, crown ±42. At first possible fringe crossing the preceding sample has risen ≥45 px, and on departure the sweep stays above 26 until clear. Land 75–84 past centre. If E14 catches the jump, stay on its top to the far edge. For R a through-run clears ±39 in 44 ticks from −90, before warning expires. At main F crossing 120 takes 40 ticks, only 30–36 before takeoff. Retreat immediately if entering slowly. Do not stop to shoot there.
* These are unobstructed trajectory and conservative space checks. Verify actual swept ticks, input latency, legibility and mixed states in Godot during implementation. Keep physics unchanged.

## Field encounters

Coordinates below inherit bank y. Each N or S starts at left limit heading right after 48 idle ticks. N feet on bank, 34×32, 54 px/s, 3 HP. S notation x range **@ height above bank**, centre y = bank y − height ±6 over 150 ticks, 19×24, 72 px/s, 2 HP. Keep existing turn easing, N/S detection ranges 156/186, detect 45/30 ticks, investigation and return. All live states lethal. Defeat disperses violet energy, with a freed shadow retreating into the wood.

T small/wide always on, centred at x on bank with 34×27 / 64×26 crown and 49×15 / 81×15 fringe. R centre x, trigger ±90 on entering at feet ≤ y+4 on the assigned route only, 72 warning ticks, radius 29, centre y−331 to y−29 under 1100 px/s² (45 falling ticks), 18 harmless impact, 300 cooldown, require re-entry. Main F covers final 120, warning begins on support, then support off for 30 break + 240 absent + at least 18 reform ticks until 120×34 below top is clear. Use 72 warning ticks on C8/T13 and 60 elsewhere for one-hit fairness. Show cracks and sound, no countdown bar.

**Reading the table.** Every row has the incoming stop L+35 to L+95 and outgoing launch R−30 to R−12 above. Unless specified, retreat left to the stop, recover on the clear right end after the last threat, or on the next incoming strip for F. Fire from the stop on the same bank for low targets (S @40 stays in the shot). High targets permit walking underneath. Difficulty 1 teaches, 2 combines, 3 demands commitment. Other banks are rests.

|Bank|Patrol limits|Traps|Grade and solution / alternative|
|---|---|---|---|
|C5|N 2580–2660|—|1 · climb E2 before contact or break the curse from 2440. Drop after 2740.|
|C6|S 3200–3250 @40|T small 3450|1 · shoot, or jump the low Spirit when it pauses near 3220. Regroup 3320 before thorn.|
|C7|N 4110–4230|—|1 · lamp behind you. Approach to 3970, cast, back out if it turns.|
|C8|S 4630–4690 @110|F 4748–4868|1 · stay low, wait at 4725, then run over first crack.|
|C9|N 5090–5150|T wide 5340|2 · clear from 5020, reset at 5220, jump the vines separately.|
|C10|S 5760–5810 @40|—|2 · cast before moving, or land behind it from E6. Camp at 6000.|
|T12|N 7220–7300|—|2 · lower path clear N then walk. Or climb E7 before the patrol.|
|T13|—|F 7925–8045|1 · inspect from 7880. Run to upper ruin.|
|T14|S 8250–8270 @40|—|2 · brake on landing, two level shots. Withdraw to 8160 if needed.|
|T15|N 8680–8770|—|2 · E13 drops beyond N. From below cast on landing.|
|T16|—|R 9370, F 9563–9683|2 · let rock pass from 9290, rest at 9490 before committing.|
|T17|S 10170–10240 @40|—|1 · lamp, then shoot from 10020 or time a jump over a stationary Spirit.|
|T18|N 10660–10710, S 10885–10905 @110|F 10881–11001|3 · clear N, pause 10780. Walk under Spirit, jump only beyond 10971. Retreat before slab.|
|T19|N 11195–11245|T wide 11395|2 · fire below from 11110. Jump from 11315 onto E14, walk off or stop above the bed.|
|T20|—|F 11958–12078|2 · reset rhythm at 11900. Long descending leap to shrine.|
|D22|N 13110–13190|T wide 13390|2 · clear at 13020. Recover 13270, hold across crown.|
|D23|—|R 13850, F 13968–14088|3 · trigger, back to 13740, or keep running. Rest 13945 before slab.|
|D24|—|—|1 · reset at 14395 after either route. Frame D25 before the leap.|
|D25|N 14750–14820|R 15010|2 · shoot at basin entrance, stop 14890. Bait or sprint before climb.|
|D26|S 15650–15740 @110|—|1 · lamp and low passage. Optional rising shot from 15540.|
|D27|—|F 16109–16229|3 · short bank. Stop 16020 or link two held jumps with a fresh press.|
|D28|N 16430–16485|—|2 · fire on arrival, reset at 16545 before descent.|
|D29|—|F 17198–17318|2 · rest before the crack, or climb E20 to avoid the basin.|
|D30|S 17550–17590 @40|T small 17735|3 · shoot, reset at 17630. Clear thorn before climb.|
|D31|N 18160–18230|—|2 · fire from 18040 or walk off E24 behind the patrol.|
|D32|—|F 18875–18995|2 · rest 18820 then run. Last fragile lip.|
|D33|N 19230–19300|R 19510|3 · cast, breathe at 19400 then sprint or retreat there. Safe run into farewell.|

### Upper encounters · included in totals

|Top|Patrol or trap|Plan and escape|
|---|---|---|
|E4 + E5|F 5260–5430 and F 5500–5680, full tops, 72 warning ticks each|3 · from stable E3 run and re-press on each bridge. Longest grounded distance 180−41−12 = 127 px (43 ticks). Clear E5 before pausing on E6. Early retreat before E4. A late fall can hit thorns, so show both cracks from E3.|
|E11|S 8120–8150 @40 relative to E11|2 · arrival ends by 8068. From E10 at 7910 jump in place, cast on ascent so release is about 60 px up (shot y≈−11 vs centre −10). Repeat or stop at 8055 on E11 and fire level.|
|E18|S 14035–14065 @76|2 · brake by 13980. From E17 at 13730 shoot across at y179. A rising cast from E18 also reaches. Do not leap from underneath it.|
|E22|R 17650 at y275|3 · arrive by 17532, trigger at 17560 and run through or step back to 17535. Recover beyond 17700.|
|E24|S 18280–18310 @110|2 · land by 18221, walk under or jump-cast from 18215. Step off at 18365. No need to kill.|

Use current support or last launch surface and its declared successors to select a rock lane. D23 rock never arms or damages the E path, E22 never hits D30. Draw each chute behind unrelated paths and clip danger shading to the active route. Bind trap to the triggering route until impact. On switching paths test against its original physical sweep only inside that lane. Use actual span for upper collapse and reform checks. No new enemy types.

## Saves and story order

Session-only. Each row activates once on first safe grounded x ≥ listed centre in order. Respawn at centre, clear ±90 both sides on the specified bank. Queue crossed thresholds until grounded so jumping over a marker cannot bypass it. Process saves before dialogue and never on a lethal step. Spawn initially (80,420). Lamp means ordinary save with a soft chime. Shrine alone adds the named seal and plays the existing completion banner.

|Save|Bank|x,y|Kind / prerequisite|
|---|---|---|---|
|CP1|A3|1660,420|lamp · staff unlocked|
|CP2|C7|3890,410|lamp · Courage started|
|CP3|C11|6420,400|shrine · Courage|
|CP4|T17|9940,295|lamp · Trust started|
|CP5|T21|12360,300|shrine · Trust|
|CP6|D26|15440,495|lamp · Determination started|
|CP7|D34|19980,365|shrine · Determination|
|CP8|J36|21690,405|lamp · farewell and three seals|
|CP9|H38|22840,405|lamp · Guardian yielded|

Retry keeps highest save, seals, completed event IDs, lesson flags, staff, journey ticks and deaths. Zero velocity, held/buffered inputs, shots, cooldowns and impact effects. Restore patrol HP, spawn and clocks, all intact slabs and waiting rocks. No persistent kills. Retain discoveries, cleansed knots and boss phase as detailed below. Keep intro seen and re-enter via ready. Commit yield on lethal core hit and open gate only after acknowledgment. A retry before CP9 still keeps victory. Chapter restart clears all session state. Keep existing campaign write boundaries.

### Event script · proposed English / Burmese

Rows are in journey order. Durations are reading estimates in seconds. Reuse unchanged bilingual lines and timing controls in [opening_story.gd](godot-game/scripts/opening_story.gd), [tay_encounter.gd](godot-game/scripts/tay_encounter.gd), [locales.gd](godot-game/scripts/locales.gd) and [ending_story.gd](godot-game/scripts/ending_story.gd) where indicated. T = Tay Yi, Z = Zawgyi, G = Guardian, I = inscription, N = narration. Route both languages through TranslationServer. Preserve existing Burmese names and confirm phrasing with a native reader.

* **Film** full canvas, stop simulation, advance/skip as today. **Talk** grounded threshold after previous required beat, freeze simulation and frame both faces, release held controls on exit. Advance or skip only current scene. Both paths apply identical completion state once. Reduced motion uses stills. Retry never repeats completed scenes.
* **Field** soft pan with normal controls, optional caption fades without blocking, dismiss on skip, remember once seen. Optional rows never gate progress. **Cue** brief HUD over live play, no capture, no skip, resets with the hazard or attempt. CP lamps and shrines use field presentation, 1/3 s respectively, existing localized trial titles and completion lines, no spoken text. Give pending talk priority after banner. For overlapping thresholds dispatch in order, one modal at a time.
* **Rite** camera settles on altar, input limited to advance/skip, simulation paused. Skip applies same grant and resumes next film. No replay after grant within run.

|x / condition → effect|Mode · s|English|မြန်မာ|
|---|---|---|---|
|80 · new Play → spawn|Film 35–50|Keep four study/manuscript/departure panels and walk-in. N over last fade “By dawn, the ink had turned green.”|မိုးလင်းတော့ စာရွက်ပေါ်က မင်တွေ စိမ်းသွားပြီ။|
|1068 · land A3 → unlock|Talk 16|Keep first meeting and staff awakening. Z “Why is that root glowing?” T “Someone drew too much magic from it. Aim at the purple knot.”|ဇော်ဂျီ — ဒီအမြစ်က ဘာလို့ လင်းနေတာလဲ။ တေးရီ — တစ်ယောက်ယောက်က အဲဒီအမြစ်ထဲက မှော်စွမ်းအားကို လိုတာထက် ပိုစုပ်ယူခဲ့လို့ပါ။ ခရမ်းရောင်အဖုကို ချိန်ပစ်ကြည့်။|
|1180 · unlocked → practice|Field 5|T “Try your staff. The sapling will be safe.”|တေးရီ — တောင်ဝှေးနဲ့ ပစ်ကြည့်လေ။ သစ်ပင်ပေါက်လေး ဘာမှမဖြစ်ပါဘူး။|
|1740 · CP1 → Courage|Talk 9|T “The Nagas are hurting. Break the spell, or give them room.” Z “Then I’ll watch where I aim.”|တေးရီ — နဂါးတွေ နာကျင်နေကြတယ်။ ပြုစားထားတဲ့ မှော်အစွမ်းကို ဖြေပေးပါ။ ဒါမှမဟုတ် သူတို့ကို ရှောင်သွားပါ။ ဇော်ဂျီ — ဒါဆို သေချာချိန်ပြီးမှ ပစ်မယ်။|
|3970 · cracked jar → clue|Field 5|I “One more jar. The king has promised us an army.”|နောက်တစ်အိုး ထပ်ဖြည့်လိုက်။ ဘုရင်က ငါတို့ကို တပ်တစ်တပ်ပေးမယ်လို့ ကတိပေးထားတယ်။|
|6590 · CP3 → Trust|Talk 12|Z “You know these ruins.” T “I led three alchemists here. They took every drop. By morning even the birds were silent.”|ဇော်ဂျီ — တေးရီ ဒီနေရာကို သိနေပါလား။ တေးရီ — အဂ္ဂိရတ်ဆရာ သုံးယောက်ကို ဒီအထိ လမ်းပြဖူးတယ်။ သူတို့ တစ်စက်မကျန် ယူသွားကြတာ။ မနက်ကျတော့ ငှက်သံတောင် မကြားရတော့ဘူး။|
|8830 · grounded E13 → names|Field 6|I “We carved our names above the flood. Who will read them if the river dies?”|ရေမမီတဲ့နေရာမှာ ငါတို့နာမည်တွေ ထွင်းခဲ့တယ်။ မြစ်ကြီးခန်းသွားရင် ဘယ်သူ လာဖတ်တော့မလဲ။|
|10040 · CP4 → confession|Field 6|T “I waited here for them to come back. None did.”|တေးရီ — သူတို့ပြန်လာမလားလို့ ဒီမှာ စောင့်ခဲ့တာ။ တစ်ယောက်မှ ပြန်မလာဘူး။|
|12530 · CP5 → Determination|Talk 10|T “They could have turned back.” Z “So can I. But first I want to find where the water stopped.”|တေးရီ — သူတို့ နောက်ပြန်လှည့်လို့ ရခဲ့တာပဲ။ ဇော်ဂျီ — ကျွန်တော်လည်း လှည့်ပြန်လို့ရပါတယ်။ ဒါပေမဲ့ ရေစီး ဘယ်နားမှာ ပိတ်နေလဲ အရင်ရှာချင်တယ်။|
|15540 · CP6 → dry channel|Field 5|N “The roots curled around an empty pipe. It led uphill.”|ရေမရှိတော့တဲ့ ပိုက်ကို အမြစ်တွေ ရစ်ပတ်ထားတယ်။ ပိုက်က တောင်ပေါ်အထိ သွယ်ထားတာပဲ။|
|20280 · CP7 → farewell|Talk 10|T “I can show you the door. What you ask for is up to you.” Z “Stay near the stream, Tay Yi. Listen for me.”|တေးရီ — တံခါးရှိရာကိုတော့ လမ်းပြနိုင်တယ်။ ဘာတောင်းမလဲဆိုတာ မင်းသဘောပဲ။ ဇော်ဂျီ — ချောင်းနားမှာ စောင့်နေပေးပါ၊ တေးရီ။ ရေသံကြားရမလား နားထောင်ပေးပါဦး။|
|20900 · lintel → warning|Field 5|I “When the stone hand falls, leap. When the heart opens, answer.”|ကျောက်လက်ကြီး ကျလာချိန်မှာ ခုန်ပါ။ နှလုံးသား ပွင့်လာချိန်မှာ တုံ့ပြန်ပါ။|
|21853 · CP8 → arm duel|Talk 14|G “They asked me for the power of the Stone. What do you seek?” Z “A way to let the river run.” G “Then free the light I guard.”|အစောင့် — သူတို့က ကျောက်တုံးရဲ့အစွမ်းကို တောင်းခဲ့ကြတယ်။ မင်းကရော ဘာကိုရှာတာလဲ။ ဇော်ဂျီ — မြစ်ရေ ပြန်စီးနိုင်မယ့် နည်းလမ်းပါ။ အစောင့် — ဒါဆို ငါစောင့်ရှောက်ထားတဲ့ အလင်းကို လွှတ်ပေးလိုက်ပါ။|
|J37 · phase entry 1/2/3 → pattern|Cue 2 each|G “Leap.” / “Climb with the light.” / “Wait for the opening.”|ခုန်ပါ။ / အလင်းနောက်လိုက်ပြီး တက်ပါ။ / အခွင့်ကောင်းကို စောင့်ပါ။|
|J37 · HP 0 → gate|Talk 12 after kneel|G “You could have kept that light.” Z “The forest needed it.” G “Now you understand what the Stone is for.”|အစောင့် — အဲဒီအလင်းကို မင်း သိမ်းထားလို့ရတယ်။ ဇော်ဂျီ — တောက ပိုလိုအပ်နေတာပါ။ အစောင့် — အခုတော့ ကျောက်တုံးကို ဘာအတွက် သုံးရမလဲ မင်းသိပြီ။|
|23500 · CP9 → stream|Field 5|T offscreen “I hear it, Zawgyi!”|တေးရီ — ရေသံကြားရပြီ၊ ဇော်ဂျီရေ။|
|24273 · CP9 + seals + yielded → relic|Rite 18|N “The three seals opened. A single drop rose against the current.” Z “I’ll carry only what the forest gives.”|တံဆိပ်သုံးခု ပွင့်သွားတယ်။ ရေတစ်စက်က ရေစီးကိုဆန်ပြီး မြင့်တက်လာတယ်။ ဇော်ဂျီ — တောက ပေးတာကိုပဲ ကျွန်တော် ယူသွားပါမယ်။|
|24513 · grant → chapter complete|Film 25–40|Keep blessing, departure and Sacred River panels and result. N “Downstream, another voice was calling.”|မြစ်အောက်ဘက်ဆီက နောက်ထပ် ခေါ်သံတစ်သံ ကြားရတယ်။|

Place practice knot (1450,374), radius 18, consumes one shot and relights after 90 ticks until CP1. Missing it costs nothing. Place a cracked measuring jar at 3970 against broken pillars, violet spill running left. Repeat three jar shapes at the E6 camp overlook and E13, then invert them on the temple relief. Trace the dry pipe from D26 to the Guardian palm. After victory reverse its light toward H39, bring back bird calls, then send the three shrine colours along the altar channels during existing discovery and acquisition. Return control for final steps to goal. Keep Chapter II a teaser.

### Playable evidence and restoration

All previous Talk, Film, Rite, phase and CP beats are required progression, with skips applying the same effects. Field lines including the names are optional. Below, all except the final release are optional, one-shot Field captions (4 s, follow camera, live controls, dismiss without rollback). A small staff glint marks a reactive object. Use the existing Bolt sweep, nearest hit first, terrain wins ties, then lethal target, then prop. Props outside the specified firing zone ignore shots. No interaction button, journal, counters or completion gate. Save each change immediately for the chapter session, even before a lamp. Rebuild presentation from flags on retry without replaying captions.

|Trigger and effect|English|မြန်မာ|
|---|---|---|
|Grounded E6 x≥5800, reveal relief of three empty bowls|“The keeper holds the river in trust.”|အစောင့်က မြစ်ရေကို အားလုံးအတွက် စောင့်ရှောက်ပေးထားတယ်။|
|C10 fire right from 5905–5980 at bronze clasp (6030,294), radius 16. Open satchel, roll a vessel aside and unfold burned page.|Z “They promised one jar. This ledger lists ninety.”|ဇော်ဂျီ — တစ်အိုးပဲ ယူမယ်လို့ ကတိပေးခဲ့တာ။ ဒီစာရင်းထဲမှာတော့ အိုးကိုးဆယ်တောင် ရှိတယ်။|
|T12 x≥7010, trace violet pulses to canopy|T “The roots are still feeding those jars.”|တေးရီ — အမြစ်တွေက အဲဒီအိုးတွေထဲကို အခုထိ အားဖြည့်ပေးနေရတုန်းပဲ။|
|Fire right on E7 from 7150–7200 at (7260,244), E9 from 7590–7640 at (7700,114), E12 from 8280–8320 at (8370,−76), radius 18 each. Each hit unwinds its vine, adds one third warm light and returns moths. First hit line, then a chord per hit.|Z “Look, the sap is moving again.”|ဇော်ဂျီ — ဟိုမှာကြည့်ပါဦး။ သစ်ရည်တွေ ပြန်စီးနေပြီ။|
|E16 x≥13430 or lower D23 x≥13730, first only. Follow dry mineral streak toward temple with background light.|N “The falls have left a white scar.”|ရေတံခွန်ရှိခဲ့တဲ့ နေရာမှာ အဖြူရောင်အရာကြီးပဲ ကျန်ခဲ့တယ်။|
|E19 shoot from 14240–14290 at (14330,269), radius 14. Split clay plug. One drop follows pipe and stops at temple seal.|Z “The channel is clear. Something upstream is holding the water.”|ဇော်ဂျီ — ရေလမ်းတော့ ပွင့်သွားပြီ။ ရေကို အထက်ဘက် တစ်နေရာမှာ ပိတ်ထားတာပဲ။|
|E23 x≥17900 grounded, illuminate the first of three carved relics|“The Heart remembers every stream that fed it.”|တောရဲ့နှလုံးသားက သူ့ဆီ စီးဝင်ခဲ့တဲ့ ချောင်းတိုင်းကို မှတ်မိနေတယ်။|
|Required yield at J37. Clear every remaining knot, replace violet with emerald, reverse pipe flow and resume distant waterfall, then birds. During kneel cut to the same tree and falls for two 2 s views. Skip applies restored state.|T “The water reached the roots!”|တေးရီ — ရေတွေ အမြစ်တွေဆီ ရောက်လာပြီ။|
|Optional H39 shoot from 23420–23500 at spring (23570,359), radius 18. Ripples show restored tree, camp and cascade for 2 s each in the pool, dismiss on leaving H39.|Z “Even here I can hear the birds in that tree.”|ဇော်ဂျီ — ဒီကနေတောင် အဲဒီသစ်ပင်ပေါ်က ငှက်သံတွေ ကြားနေရတယ်။|

## The Guardian’s Judgment · combat specification

Use local u = x−21803 on J37. Floor y405 across u0–900, unbreakable. Clamp feet to u30–640 during duel. Stop approach at 640 even in air until victory. Solid exit barrier at u880 full height until acknowledgment. Trigger at u50 after CP8 as above. Guardian planted at u765 y405, silhouette 240×300, torso u675–855 y135–405. Arm, body and wall never contact-kill. Track Zawgyi with eyes, transfer weight between feet and follow energy with the palm. The chest opens and a tethered core floats out to u650. Closed armour absorbs, no ricochet. Open diamond 44×44 grown 16 for Bolt, test before armour and consume one projectile per hit. Core and art positions freeze throughout each opening.

**State order at 60 Hz.** Dormant → intro once → ready (90 ticks on entry or retry) → pattern → open → breath 24 → alternate pattern. Timelines below are inclusive from pattern tick zero. Transition at 8 and 4 HP replaces breath with 120 safe ticks, clearing attacks, pending casts and temporary shelf damage. Show the new phase cue during transition. Move core along a visible arc during each final 24 safe ticks. No animation callback drives damage. Start at 12 HP. Each hit removes one, maximum two per opening. Close on second hit or timeout. On each hit recoil shoulders for 12 ticks and play a clear impact chord without interrupting the active hitbox or moving the target. The second hit leads into the next pose. Missed windows cost no additional rest.

|Phase|Pattern A|Pattern B|Opening|
|---|---|---|---|
|I Courage|0–83 raise both arms, 84–284 left wave, 285–308 brace|0–71 point at floor, 72–116 single rock, 117–140 hand on knee|A 309, B 141. Floor core y359 for 168 ticks.|
|II Trust|0–77 trace seal, 78–113 active, 114–137 lift palm|0–77 rock cue, 78–122 drop, 123–146 lift palm|A 138 high y160 for 240 ticks. B 147 low y289 for 192 ticks.|
|III Determination|0–71 rock cue, 72–116 drop, 117–188 trace seal, 189–224 active, 225–248 brace|0–83 slam cue, 84–284 wave, 285–308 rise|A 249 low y289 for 192 ticks. B 309 high y160 for 240 ticks.|

* **I.** Recess B1–3. A raised hand casts a growing shadow, fingers tense before impact, then the Guardian leans on that arm. Wave is a swept 24×20 box at floor, centre u785 moving left 4/tick for 201 ticks. Trace it in front of the palm. A chevron leads by 88 px. With a stationary hero jump at centre distance 65–125. Including ±22 horizontal overlap, first contact comes after at least 10 ticks and last by 37, within held clearance. Minimum initial distance 145. For B the pointing finger loosens a single lintel stone, teaching the next cue.
* **II.** During transition send light from palm down three pillars to B1/B3 then B2 at ticks 30/60. Outlined tops become solid only on descending contact, never push the player. Show the upcoming core height on the appropriate pillar from warning start. A seal snapshots u clamped 100–560, lethal width 120 y381–405 on floor only. Move 90 toward more space or climb. Rock snapshots u clamped 90–580 at cue start. Use field rock sweep through shelves, ±29 outlined shaft and 45 falling ticks. Move ≥60 px in ≤21 running ticks from rest. Neither tracks after marking. No simultaneous lethal tells.
* **III.** Lower stance, split violet seams across shoulders, gold leaking through cracks. A fractures B2, B fractures B1, both from tick 0. Show cracks 96 ticks, remove support 120, fade 18 and restore once body clear. Keep floor and B3 permanent. A rock and seal are serial. For B use B3→B2 from right (−65, gap 40, 50–68 inset mirrored), turn right before firing. Never remove the required firing shelf. Keep warning outlines above particles. Use 2 px impact impulse only, optional 35 ms slam and 55 ms yield haptics, no shake or flash in reduced motion.
* **Mobile aim.** Stage on B2 near u350 facing right. Feet 270, staff y224. High target accepts y122–198, a rise of 26–102. Held jump ticks 5–48 give at least 30 px rise, peak 87.75. Cast on jump or up to tick 39 for release nine ticks later. From B3 even apex gives 201.25 so the central climb matters. At u350 allow ≤35 flight ticks after the 40 px sweep. Two jump-casts separated by 53 ticks fit with more than 100 ticks to approach. B3 standing shots hit low, floor shots hit I from u250–600. Show separate jump and cast hints. Keep both touch regions live. At least one high hit required per II and III. If missing, clamp HP at 5 or 1 and schedule high next. Set qualifying flag before applying clamp. No extra defensive invulnerability.
* **Pacing calculation.** With two hits per window, six openings suffice. Six attack leads total 1,293 ticks. Including 90 ready, two transitions and three breaths gives 1,695 ticks before attack time in openings. Full window budgets add 1,200 ticks, about 48 s overall for six full windows. Earlier hits shorten it. Movement during warning is part of solving the attack. Alternate gestures and targets instead of adding idle time.
* **Victory.** Survival check first. On last clean hit clear projectiles, hostile volumes and HUD, lock controls, hold recoil 18 ticks, draw corruption out of the core for 42, kneel 90 and play restoration inserts, then acknowledgment and gate release. Skip commits every flag once. No explosion, corpse or loot. Keep three labelled four-pip groups, Roman phase and open diamond during combat. Hollow outlines precede solid danger. Audio and colour are redundant cues.

**Retry recommendation.** Retain one-hit death and CP8. Full reset (12 HP) is simple and tests mastery, but repeats already solved attacks while learning aerial inputs. Default proposal is a session-only phase retry (12/8/4 HP) for the expansion. Commit the phase on a surviving threshold hit. Death discards all progress within it, flags including high hit, pattern index, shots, velocities and timers. Rebuild phase-appropriate shelves, start A after ready and skip seen talk. No extra checkpoint or seal. Full reset remains a balancing comparison via debug only. From CP8 the return is 163 px, roughly one second. No change to the reference game.

## Atmosphere and asset manifest

Preserve painterly pixel edges, muted distance and crisp gold takeoff rims. Fade existing atmosphere over 320 px centred at section starts 1898, 6993, 12943, 20563, 22703. Music follows confirmed progression with 1.5 s fades and 120 px backtrack hysteresis. Hold temple mix through yield. Never let petals, foreground leaves, text or glow cover a warning.

|Region|Light, props and sound direction|
|---|---|
|Awakening|Warm still pools, birds answering the first cast, a single purple knot. Forest entrance score.|
|Courage|Golden shafts through old trunks, broken distillery and black sap. Courage score, forest bed.|
|Trust|Turquoise mist below branching silhouettes. Ruins emerge above canopy. Trust score, wind falls silent at names.|
|Determination|Cool ravine shadows, pale shelf edges, stronger wind and sparse leaves moving against the ascent. Determination score.|
|Judgment|Temple mountain centred behind paired arch silhouettes, emerald seams and violet bindings. Duck Determination track under stone hum, drop to silence for kneel.|
|Heart|Gold rays return through emerald mist. Restore water, then birds, then sacred sanctuary score and existing ceremony accents.|

**Manifest key.** Relative to [assets](godot-game/assets/). Braces expand each named file, dimensions are source pixels (width:height also specifies exact aspect, preserve irregular crops). Unless labelled otherwise all are existing reuse, priority P0 for functional cues and P1 for dressing, still 1 frame. Animated entries give frames @ FPS. Procedural items list proposed script under scripts/ instead of a texture. Audio has no pixel size or FPS. Existing actors, Tay Yi, controls, dialogue, fonts and cinematic playback inherit their scenes unchanged. New work is itemized separately below. No generated art in this plan.

|Group and path|Canvas or format|Purpose and alignment|Priority|
|---|---|---|---|
|Terrain · terrain/platforms/platform-01-forest-entrance.png|1050×960|grass bank, source x18–1033 y209 to L–R|P0|
|terrain/platforms/platform-02-rocky-trail.png|1088×913|stone shelf 19–1069 y147|P0|
|terrain/platforms/platform-03-root-sanctuary.png|1130×864|root bank 10–1120 y120|P0|
|terrain/platforms/platform-04-alchemist-sanctuary.png|1275×768|carved bank 7–1267 y171, repeat middle under long spans|P0|
|platforms/forest/platform-sacred-sanctuary.png|1276×768|.42 scale, anchor (739,171) at (24513,405), join at source x145 and 1267, extend right bank to boundary|P0|
|Trees · platforms/forest/elevated/platform-elevated-ancient-tree.png|1024×1024|E1 anchor above|P0|
|platforms/forest/elevated/platform-elevated-{branch,root,ruins}.png|1728×576, 3:1|branch reference, E2 root, E14 cap respectively. Crop to painted top|P0|
|platforms/forest/elevated/platform-elevated-rock.png|1493×640|reference for waterfall caps, reuse only as distant scenery|P0|
|Props · forest/prop-{stone-lantern,ancient-archway}.png|1024×1024|ordinary save and trial arches, source base y978|P0|
|interactive/checkpoints/checkpoint-shrine.png|832×1248|only CP3/5/7, align centre to spawn|P0|
|forest/prop-{ruined-pillars,fallen-tree}.png|1248×832|support and log, base y800/640|P1|
|Scenery · backgrounds/parallax/{sky,mountains-far,mountains-temple,canopy-mist,canopy-teal,forest-near}.png|2172×724, 3:1|retain depth order and seam masks|P1|
|Field · traps/forest/trap-{thorn-small,falling-boulder}.png|1024×1024|60-wide base / 58 diameter circle|P0|
|traps/forest/trap-{thorn-wide,crumbling-platform}.png|1248×832|94-wide base / 120-wide break line|P0|
|traps/forest/trap-crumbling-destroy.png, trap-rock-debris.png in same folder|1493×640 6@12, 2048×512 four static chips|pin breaking top at .155 cell height, chips behind|P0|
|characters/forest-naga/sprites/forest-naga-{idle,slither,alert}.png|1493×640 6@6, 8@10, 6@8|forest_actor pivots at feet|P0|
|characters/forest-spirit/sprites/forest-spirit-{idle,fly,alert}.png|1493×640 6@6, 8@10, 4@8|centre glow on flight baseline plus bob|P0|
|Story · cinematics/chapter-01/intro-{01-alchemist-study,02-ancient-manuscript,03-discovery,04-departure}.jpeg|1344×756 16:9|preserve full frame and text safe margins|P0|
|cinematics/chapter-01/ending/forest-ending-{01-blessing,02-departure,03-sacred-river}.jpg|1344×756 16:9|keep order, no combat overlays|P0|
|props/forest/altar-forest-heart.png, relics/heart-of-forest/heart-of-forest-base.png|1248×832, 1024×1024|centre relic on altar axis, light flows upward|P0|
|Arena · forest/prop-guardian-statue.png|832×1248|paired stone sentinels at J35 edges, base y1201. Reuse arch as gate|P1|
|Guardian · characters/stone-guardian/stone-guardian-base.png|832×1248|dialogue portrait, preserve crop|P0|
|characters/stone-guardian/sprites/stone-guardian-{awaken,idle,talk}.png|1493×640 8@8, 6@4, 6@6|use existing clip pivots, same foot point|P0|
|Magic · characters/zawgyi/sprites/zawgyi-cast.png|1493×640 6@20 human|preserve staff timing and pivot|P0|
|effects/arcane-bolt/arcane-bolt-{projectile,cast-burst,impact}.png|1493×640 4@12, 5@16, 6@16|existing shot, muzzle and impact anchors|P0|
|Proposed scripts/guardian_fx.gd|procedural 24×20 wave, 120×24 seal, 44×44 core, 58-wide column, 36×36 knot|debug shapes and accessible fallback for sheets below. Animate by tick at 60 Hz|P0|
|UI · proposed scripts/guardian_hud.gd|procedural 288×32 9:1, 20×20 pips|reuse Fantasy type, centre top inside safe area. Three groups and localized phase. Never obscure tells|P0|
|Music · audio/music/music-forest-entrance.ogg, audio/music/music-{trial-courage,trial-trust,trial-determination,sacred-sanctuary}.mp3|loop streams|region transitions above|P1|
|audio/ambience/ambience-{forest,waterfall,wind}.ogg, audio/effects/zawgyi_{birds,stone_hum}_loop.mp3|loops|fade by region, stop hum on yield|P1|
|audio/sfx/traps/{boulder-impact,crumbling-warning,platform-collapse}.wav|one-shots|impact, warning onset and support loss respectively. Reuse impact pitched down for slam|P0|
|audio/sfx/combat/arcane-bolt-{cast,impact}.wav|one-shots|cast and hit. Pitch two quiet impacts upward for opening cue|P0|
|audio/sfx/progression/{guardian-awaken,checkpoint-activate,trial-complete,ability-unlock,relic-reveal,relic-acquired,chapter-complete}.wav|one-shots|match named event once. Pitch lantern chime down for closure|P0|

### New art production · 4.3.2

Audit result: existing isolated branches, 3:1 ruin pieces, rock, ordinary shrine, idle/talk/awaken and temple backdrop supply references but lack a continuous climb, connected watercourse and articulated combat. Keep existing waterfall-flow.png and waterfall-mist.png under effects/environment/ (1493×640 each, preserve current atmosphere playback and emitter origins) for restored water only. No new music, portraits, cinematic panels or control icons. Match moss, gold leaf and carved lotus motifs to existing art. Keep sacred ornament separate from hazard glyphs. Confirm Burmese visual details before final paint.

**Environment.** Paths below relative to assets/expansion/forest/. New still PNGs, one frame, no FPS. Dimensions width×height at 1 source px per world px unless a scale is stated. Pivot TL top left, BC bottom centre, C centre. Rear art has no collision. Paint exact bright rails from the coordinate atlas in a separate foreground layer of the same registration, cut away inactive tops and leave supports behind. Use transparent cutouts, no horizontal rescaling. Each listed PNG is a separate production file. P0 needed for identity or alignment, P1 custom detail after readability review.

|Filename|Size / ratio|Pivot, placement and visual brief|Reuse decision / reference|
|---|---|---|---|
|tree-spine.png|2048×1024 2:1|TL (6910,−310), single buttressed trunk, light holes at E7–13|P0 new, ancient tree silhouette|
|tree-boughs.png|2048×1024 2:1|same TL, seven individual limbs joined to spine, exact E lips|P0 new, elevated branch palette|
|falls-wall.png|1792×896 2:1|TL (12860,−40), white mineral fan, inset dry chute behind D22–25|P0 new, forest-near|
|falls-shelves.png|1792×896 2:1|same TL, dark undersides and bright wet rims E15–19|P0 new, elevated rock|
|retort-hall.png|1280×640 2:1|TL (4900,−60), hollow brick ovens and arches supporting E3/E6|P0 new, ruined pillars|
|bridge-pair.png|512×128 4:1|TL (5220,110), cuts at local (40,60) width 170 and (280,20) width 180. Hide independently, emit existing collapse fragments per half|P0 new, crumbling slab|
|basin.png|2048×1024 2:1|TL (14500,−100), wet fern basin and stair foundations D25–28|P1 new, rocky trail|
|ravine-spurs.png|2048×1024 2:1|TL (16600,−120), five pointed ribs E20–24 joined below to fissure wall|P0 new, root sanctuary|
|temple.png|1280×640 2:1|TL (21613,−80), recessed lotus pillars below B centres, dark halo behind hand|P0 new, archway and temple mountains|
|temple-tops.png|512×128 4:1|three separate 140×32 cuts at x0/160/320 y0, TL each B lip, retract into pillar shadows|P0 new, shrine masonry|
|bound-roots.png|2048×1024 2:1|tree TL, three independent vine masks routed to knot coordinates, fade by hit|P0 new, root art|
|knot.png|72×72 1:1|C scale .5, violet tangle at listed targets, pulse using shader|P0 new, Bolt impact palette|
|camp.png|320×192 5:3|BC (6000,340), still, jars and torn folio, clasp offset +30,−46|P1 new, manuscript illustration|
|tablet.png|128×160 4:5|BC at E6/E13/E23 inscription x and top y, incised bowl, names or Heart via overlay|P1 new, shrine reference|
|channel.png|256×64 4:1|left midpoint on pipe, broken glazed conduit, repeat behind banks, clip at joints, align socket to clay plug|P1 new, sanctuary stone|

Use each E kit in place of generic platform art for raised routes. Retain bank textures underneath, except that upper surfaces never use the full-depth bank sprite. Mark active tips by hand against the atlas. Decorative field props may use current jar silhouettes as placeholders in greybox only.

**Guardian sheets.** New assets/characters/stone-guardian/sprites/stone-guardian-{suffix}.png, one per row. 2048×768 (8:3), 4×2 cells 512×384, feet pivot (256,348), palm contact +20 x, match idle scale, no root motion or sprite-derived collision. Clip durations are nominal. Hold named poses to fit simulation ticks. Use existing awaken stone planes and talk face as references.

|Suffix|Frames @ FPS|Pose and sync|Reason|
|---|---|---|---|
|slam|8@10|lift both arms, hold 4, frame 5 at impact, settle on fist|P0 new, readable wind-up|
|invoke|8@10|index points, palm opens, trace pillar from frame 3, hold 6 until activation|P0 new, distinguish cast from slam|
|expose|8@12|rib plates separate over first 24 lead-out ticks, hold open with breathing loop|P0 new, projected core socket|
|stagger|6@30|six occupied cells, recoil shoulders and tilt head for 12 ticks, keep socket fixed|P1 new, must preserve open target|
|shift|8@8|brace, lower centre of mass, spread cracks, hold last pose through phase cue|P1 new, use final stance in III between gestures|
|kneel|8@8|lower face, empty palm, hold last 30 ticks|P0 new, distinct surrender|

**Effects.** New assets/effects/guardian/{suffix}.png, single horizontal rows, centre pivot unless specified. Alpha fades never alter simulation. Use Bolt highlights, shrine and waterfall mist as colour references. P0 custom silhouette, P1 generate only if shader and existing particles fail the stated read test.

|Suffix|Sheet / aspect / frames @ FPS|Purpose and alignment|
|---|---|---|
|wave|384×64 6:1 6@12|P0 curled jade crest, bottom centre, bright inner 24×20 matches sweep|
|release|1024×128 8:1 8@12|P1 violet strands uncoil from core over 40 ticks, fade 2|
|seal|1024×128 8:1 8@12|P0 carved ring under 120-wide floor strip, bottom centre, dotted warning to solid teeth at activation, also pillar cue|
|core|512×64 8:1 8@12|P0 split golden diamond 44×44 centred on target, no opaque bloom over staff|
|renewal|1024×128 8:1 8@10|P1 leaf-shaped gold motes radiate from knots, channel joints and spring. No collision|

**Generation order and gates.** First overlay collision guides on unpainted tree, ruins, cascade, ravine and temple silhouettes. Check jumps, panoramic joins and mobile contrast. Next paint registered P0 structures and individual tops, then root masks and story props. Approve a single Guardian key pose against the smallest arena view before producing slam, invoke, expose, stagger, shift and kneel in that order. Add warning effects before optional release and restoration flourishes. Verify sprite pivots, closed/open distinction in grayscale, legibility with particles disabled and matching normal/restored compositions. Generate no substitutes for successful reuse.

## Technical handoff and risks

1. **Version boundary first.** Add an opt-in human layout descriptor, explicit human profile selection and revision e.g. story-expanded-v1. Leave default constructors, reference constants, classic observations, exported policies, experiments and training files untouched. Guard all old equality checks, assertions, resets and render paths. No implicit fallback to this layout in the bridge. Keep baseline playable via debug selector.
2. **Layout → simulation → views.** Typed immutable bank records (id, section, endpoints, feet y, art, support kind), child surfaces with parent IDs and explicit cross-bank links, patrol and trap records keyed by stable ID, checkpoint kind, trigger prerequisites and arena bounds. Validate sort, unique IDs, anchor containment and spawn exclusion on load. Replace single LOOKOUT special case only in expanded mode. On descent collect supported crossings at tick-end x, choose smallest crossed y then stable ID. Arm F only on selected support. Maintain separate shot solids for intact main spans. No rewards for E landings, seam crossings, kills or story events. Count only positive-gap main transitions once, including after backtracking.
3. **Fixed tick.** Keep motion then hazards and swept shots, resolve support, lethal contact, gated goal and queued events in defined order. Buffer boss victory until survival confirmed. Store boss phase, pattern index, age, locks, shelf states, hit count, flags and all projectile IDs in resettable Godot state. Views consume read-only snapshots and transient event IDs. No Tween, audio completion or wall clock determines damage. Pause all gameplay clocks together during modals. Keep story presentation in main, send explicit one-shot arm/grant commands into simulation. Dispose actors, audio and callbacks on exit.
4. **Vertical envelope.** World y −360…900, hard fall feet >740. E12 −30 minus 87.75 rise minus 82 visual height gives −199.75, leaving 160.25 above. D25 y555 leaves 185 to fall. For faster gap retries also fail when unsupported between adjacent main banks below max(yLeft,yRight)+185. Keep 540 as the reference art height. Camera contract below.
5. **Progress and persistence.** Replace index arithmetic in story_forest, main, tay_encounter, forest_atmosphere, terrain, audio and debug starts with shared IDs. Replace surface(16) altar dependency. Use distinct save cursor, seal mask, visit set, yielded and relic flags. Clamp normalized HUD progress from spawn to 24513 below 100% until gated goal. Results show seals /3 separately from saves /9. Debug-only section, fork, CP, phase and ceremony starts synthesize prerequisites and reset clocks, never campaign writes. AI sessions remain isolated.
6. **Future RL only.** A perfect straight run already exceeds 8,144 ticks, beyond combat-v1. Later specify an independent contract, horizon, visible route/attack information, action timing, deterministic story command handling and evaluation boundaries. Decide how to avoid repeat progress credit across retries. Version and test against Godot traces before any bridge opt-in. Do not extend existing tensors, define new rewards or reproduce movement outside Godot.

### Camera overrides

Keep current smoothed x, grounded anchor, look ahead, reduced motion and .78 ground fraction on normal trail. In the last 210 px before a drop interpolate toward .58 and include the first 110 px of landing, with 48 px below it. For the steepest D23 drop, .42 × 360 = 151 px available against 95+48. Minimum local width 560, height 360, expand to fit aspect. Bias x forward 65 px before a lip so even a 115 gap +110 landing +100 approach fits half-width plus bias. Hold horizon through ordinary jumps. On climbs use a damped target between last stable and next visible top, never chase instantaneous vy. Begin easing 180 px before forks over 0.35 s, frame nearest two choices, snap only at respawn. On approach briefly fit the whole tree vertically (y−230…440) then settle to 420 high for E7–13. At E12 keep 180 above feet. Ruins use 440, cascade and basin 480. Preview crest or lower lip before control resumes after a scene. No forced tour.

For combat fit u0…900 and y35…475 inside safe viewport after HUD and controls. Zoom = min(safeWidth/900,safeHeight/440). Centre on (450,255) adjusted for uneven insets. A 640×360 landscape with 576×280 usable gives scale .636, hero ≈52 px, core 28 and crest 15×13. Keep 2 screen-pixel outlines and HUD at native resolution. If scale <.55 tighten to u15…875 and y75…455, minimize HUD and move controls into outer margins. Never crop an active tell, show a floor marker for any clipped falling source. Review on hardware before locking. No combat shake above 2 px or zoom on hit.

Expand scene horizontally or vertically for surplus aspect, never stretch or letterbox. Clamp centre using actual visible half-extents and new limits. Extend painted margins beyond playable boundaries when visible bounds exceed them. Keep six existing layer rates and horizontal overlaps 150/380. Reference y270, largest centre offset ≤630. Near travel .30 needs up to 189 logical px each side at base scale. Scale each background to cover visible height plus overscan before applying offset, clamp translation to remaining bleed and recompute repeats on resize. Preserve foreground waterfall alignment and soften mist only outside collision bands.

## Delivery sequence

|Phase|Work and exit dependency|
|---|---|
|4.3.1 — Expanded level and story design|This proposal. Confirm coordinates, terminology, single-hit risk and Guardian scope before coding.|
|4.3.2 — Additional asset generation|Audit crops of unused raised pieces and pose silhouette at arena scale first. Follow the generation gates below. Validate pivots on a still mock-up.|
|4.3.3 — Expanded terrain and vertical routes|Add version boundary, data loader, feet selection, camera, backgrounds, supports, temporary debug starts. Traverse all main and E paths hazard-free before placement.|
|4.3.4 — Enemies, traps and checkpoints|Bind tables, training knot and independent saves. Check shot clearance, every F exit, retry restoration and no extra seals.|
|4.3.5 — Expanded storyline|Wire event IDs, localized copy, atmosphere, shrine masks, gate and ceremony. Use debug-only yielded fixture for sanctuary until boss lands.|
|4.3.6 — Stone Guardian boss battle|After rule reconciliation implement tick state, geometry, visual actor, cues, HUD and atomic victory. Remove fixture from live path. Check simultaneous hits and repeated retries.|
|4.3.7 — Final balancing and manual playthrough|Measure first attempts, confusing deaths, optional route use and camera issues. Adjust tells, patrol limits and rest spacing before physics. Record results separately by device and language.|

## Owner playthrough acceptance · future, unverified

- [ ] Complete all four forks high and low. Cross both breaking spans continuously, confirm rock lane isolation and check the optional drops. Solve the camp, all three knots and channel, die and confirm persistence. Then finish a separate run ignoring all discoveries. Both routes must restore the forest and grant the same relic.

- [ ] From a fresh Play, watch then skip films in separate runs. First two gaps and staff target are harmless. Try short and held Jump, simultaneous jump/cast, keyboard, controller and touch. Focus loss never auto-fires.
- [ ] Land every main jump from both ends of the stated strip. See landing before launch on compact landscape and desktop. Walk underneath and climb every fork. Check E12 apex, D25 floor, E19 descent and arena edges for clipping, seams, obscured hazards or fake ledges.
- [ ] Beat each field row by its listed safe method. Bait and outrun each rock. Deliberately break a slab, retreat, observe reform, then cross. Verify one contact kills, first landing and respawns are clear, and no mandatory leap needs grace.
- [ ] Die immediately before and after all nine saves. Expect exactly three seal banners, retained Bolt, no repeat completed talks, no stale projectiles or premature story events. Backtrack, skip, jump across thresholds, restart chapter and compare debug starts.
- [ ] For each boss pattern survive two loops without attacking, test closed and airborne shots, see cue with audio muted and reduced motion, die in each phase, verify phase reset and short retry, compare debug full reset. No safe-floor removal, skip bypass, threshold overflow or fatal post-yield effect.
- [ ] Try to reach sanctuary early. Gate holds until victory. Confirm kneel, restored stream, CP9, exactly one grant, 100% at goal, existing ending, result and no playable Chapter II link. Review Burmese line wraps, glyphs, turn taking and touch hit areas.
- [ ] Log first-run elapsed, active play, reading and retries separately by section. Flag repeated blind deaths or dominant forced waiting even if duration meets target. In later code phases run the documented Godot game checks including original human/combat routes, lookout and classic Watch AI. Keep existing failures distinct from expansion regressions.

No gameplay, device validation, new assets or training are part of this document.
