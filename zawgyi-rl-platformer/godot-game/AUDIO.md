# Chapter I audio

[AudioMix](scripts/audio_mix.gd) lives under the game root. It reuses Music
and two spare players for fades, plus two reserved progression voices.
[Main](scripts/main.gd) chooses tracks and cues. Future chapters can pass
their own streams, trims and silent tail durations to `track()` and one-shots
to `accent()`. The forest, encounters and cinematics own their local voices.
Leaving a scene stops its effects. The mixer keeps the score across respawns.

## Routing and settings

[Bus layout](default_bus_layout.tres) sends Music, Ambience, Sound Effects,
Dialogue and UI to Master with a −1 dB limiter. Settings apply immediately.
All five sliders default to 100% in the game section of user://settings.cfg.
The keys are master, volume, ambience, effects and dialogue respectively.
UI chimes share the effects slider. The menu toggle still mutes Music only
(key music, on by default). Set Master to zero for silence. These settings
also apply to Watch AI, which retains the original score and classic loops.

## Asset map and transitions

The audit covered 46 files under [assets/audio](assets/audio). All decoded,
with no identical files or missing requested cues. No source audio was edited.

- Music follows [atmosphere](scripts/forest_atmosphere.gd) starts at 0,
  1357, 3319, 5705 and 8028 world pixels. The order is forest entrance,
  courage, trust, determination and sacred sanctuary. Backtracking requires
  120 pixels beyond the boundary. A four-second crossfade can reverse while
  the previous stream is still playing. Opening uses entrance. Ending fades
  sanctuary. Conversations and ceremonies reduce music and ambience to 44%,
  shorter progression accents to 68%.
- The five tracks last 117–125 seconds. The MP3s measured about −12 dB RMS
  versus −20 for entrance in a 12 kHz mono analysis. Playback trims are −17
  and −9 dB respectively. Some decoded peaks exceed full scale. The mixer
  starts overlapping before 1.08–2.75 seconds of MP3 tail silence. Trust
  also starts with about 1.17 seconds of silence. Overlap does not guarantee
  beat alignment or repair source distortion.
- [Forest](scripts/forest.gd) streams forest (60 s), wind (30 s) and
  waterfall (20 s) Ogg loops. Wind follows the blended profile. One 2D
  player follows the closest projected waterfall splash, fading by 420
  horizontal world pixels from the hero. The old birds and waterfall loops
  remain for classic. The existing stone hum and movement clips are reused.
- Story replaces the three older combat WAV assignments with arcane bolt
  cast, impact and enemy defeat. The older assignments remain in the shared
  scene. Enemy detection selects naga or spirit with a two-second cooldown.
  Trap phases trigger warning, collapse and boulder impact. Contact plays
  player hit or boulder impact before existing death feedback. The warning
  is unusually quiet (about −36 dB RMS). Check it on phone speakers.
- Checkpoint and trial cues share the checkpoint event. Unlock follows the
  first Tay Yi conversation. Guardian awakening, relic reveal, acquisition
  and chapter completion follow the corresponding animation or result event.
  [Dialogue](scripts/dialogue.gd) plays one 150–200 ms voice at a time for
  Zawgyi, Tay Yi or the Guardian, at 250–360 ms intervals during grapheme
  reveal. Instant reveal skips vocal ticks.

## Checks

From the game directory run `godot --headless --path godot-game --script tests/audio_mix.gd --quit-after 60`.
The fixture explicitly enables the mixer. Normal headless runs bypass it.

1. Check the first browser gesture, music toggle, five sliders and saved
   values after relaunch. Compare Human Play with Watch AI.
2. Cross each boundary twice, wait through a loop, approach waterfalls,
   trigger hazards, die and retry. Listen for gaps and repeated rewards.
3. Skip dialogue in both languages. Pause, background and resume during
   play and cinematics. Complete the relic sequence and return to menu.
4. Check the mix on headphones and Android speakers. Browser autoplay,
   perceived loudness, spatial balance and device performance need real playback.
