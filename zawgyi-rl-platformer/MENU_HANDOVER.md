# Zawgyi main menu handover

## Current behaviour

Keep the forest illustration stationary after its entrance fade. The player reported jerky background movement after the logo and navigation had been smoothed. The previous 24-second pan and zoom changed the forest Control transform every frame. Removing that motion eliminated the measured jump. The sample did not establish a device frame-rate problem.

The menu still has moving sunlight, valley mist, drifting leaves, fireflies, golden dust and stone sparks. Keep the artwork sharp, the main actions borderless and the utility controls stationary. Reduced motion should leave a clear static selection.

## Where to work

Read the [repository rules](../AGENTS.md), [game rules](AGENTS.md), [current architecture](PROJECT_CONTEXT.md) and [quick start](README.md). Work from the directory containing this file.

- [Forest layer](godot-game/scripts/menu_forest.gd) fits a 960 × 540 design space on initial layout and resize. Keep the same centred cover transform for the illustration, lighting and particles. The baked stone is at (860, 394). Narrower aspect ratios can crop it. Never reposition its glow independently.
- [Lighting](godot-game/scripts/menu_light.gdshader) animates light and mist without sampling the screen. The forest process advances the particle pool and sparkle timer only.
- [Menu composition](godot-game/scripts/menu.gd) controls entrance, branding and selection. The emblem and labels float on Node2D carriers for fractional motion. Keep the layout slots fixed.
- [Button input](godot-game/scripts/menu_button.gd) and [visual effects](godot-game/scripts/menu_magic.gd) are separate. Keep the hit areas still and the lettering linearly filtered. Preserve Play Game as the default visual selection without activating it.
- [Main controller](godot-game/scripts/main.gd) owns transitions, saved preferences and gameplay viewport restoration. Keep simulator, policy, training and legacy code out of menu changes.

## Verification and follow-up

Godot 4.8 Compatibility on macOS passed resource import and the game checks. Run again from this directory with the local Godot executable.

```sh
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path godot-game --import
"$GODOT" --headless --path godot-game --script tests/game.gd --quit-after 60
```

Require `Game checks passed` and inspect script errors. The following rendering checks used a temporary diagnostic removed after verification. They are separate from the headless suite.

- At 960 × 540 with a fixed 60 FPS timestep, the forest transform stayed constant for 140 frames after a 1.2-second warmup. Particle ages advanced. The peak mean absolute green-channel change between frames in a 100 × 90 patch at (98, 218), sampled every second pixel, fell from 19.57 to 0.028 on a 0–255 scale. Random particles can change this number. Use transform stability as the regression criterion.
- Resizing to 720 × 360 and 800 × 600 kept the artwork centred and covering the viewport. Reduced motion stopped the forest process.
- For a manual check, launch with F5 and watch the bird statue, mountain edges and pagoda for 30 seconds. They should stay fixed while light and particles move. Switch English and Burmese, hover and tab between actions, toggle reduced motion, then enter both modes and return. Physical touch devices, sustained frame pacing and web exports remain unverified.

Check `git status --short`, `git diff` and `git diff --cached` before editing. The workspace already contained staged menu work. Preserve it and avoid committing generated files or temporary diagnostics.
