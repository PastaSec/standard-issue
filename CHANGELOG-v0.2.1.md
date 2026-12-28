# Standard Issue v0.2.1 — CoD Mobile-style HUD + Preset Editor

Ian's direction, 27 Dec 2026: "Was picturing something more like this for
controls not ugly boxes" — with a Call of Duty Mobile HUD-editor screenshot
as the reference. Layout and feel mimicked; every icon is an original
procedural pictogram drawn in code. No CoD assets or art used.

All v0.2 systems remain. v0.2 (and v0.1) saves load; HUD layout persists
separately and inside the save.

## Install
1. `StandardIssue-v0.2.1.apk` (arm64, Android 7.0 / API 24+), landscape locked.
2. Open with **My Files / package installer** (Termux may hijack `.apk`:
   long-press → Open with → Package installer).
3. Allow "install unknown apps" if prompted. Installs over v0.2, save kept.

## What changed
- **No more ugly boxes.** The rectangular labelled button rows are gone.
  Circular translucent dark buttons with thin white ring borders and white
  pictogram icons, sized by importance, clustered bottom-right like the
  reference:
  - Big **FIRE** button (bullet icon) lower-right, **ADS** (scope/crosshair)
    below-left of it.
  - **Jump** (running figure), **Crouch** (kneeling figure), **Prone**
    (lying figure) down the right edge.
  - **Reload** (circular arrow), **Weapon swap** (double arrow), **Melee**
    (knife), **Throwable** (grenade).
  - **Interact** is a round button that appears only in context; its icon
    changes (door / speech bubble / padlock / hand) and the small caption
    under it says exactly what it will do.
  - **Phone** and **Pause** are small circles under the minimap.
  - Active states light up gold: sprint-lock, crouch, prone, ADS.
- **Joystick**: large translucent disc bottom-left with a gold ring and
  knob; small round **Sprint Lock** button (running figure + chevrons)
  above it. Push to edge still sprints.
- **Compass strip** top-centre with degree ticks/numbers and cardinal
  letters (N/NE/E/SE/S/SW/W/NW), centre heading highlighted gold, red
  objective marker. Slim objective text under it, no box.
- **Circular minimap** top-right with ring border, centred on the player
  (380 m across, north-up), gold player arrow in the middle, business /
  customer / objective markers, "N" at the top.
- **Top-left status** is slim shadowed text now (cash / day / time / heat
  stars), no panel. Toasts are slim killfeed-style text upper-left.
- **Health + stamina** are slim bars bottom-centre.
- **Weapon card** bottom-centre: weapon name, simple silhouette, big
  magazine count + reserve. Tap it for the weapon wheel.
- **Hotbar** is slim icon slots with counts: seeds, bags, fish, eat,
  skateboard, syringe/throwable, drop.
- **FIXED (v0.2 flaw):** right-edge buttons (Crouch/Pause/Reload/Throw/
  Prone) no longer clip off screen. Every control is clamped inside the
  safe area and verified by an autotest bounds assertion + screenshots.

## HUD Preset Editor (headline)
Pause menu or Phone → Settings → **HUD Preset Editor**:
- **Drag any button** (including the joystick) to reposition it.
- **Pinch** with two fingers, or use the **Size slider**, to resize the
  selected button; **Opacity slider** per button.
- Presets: **Default**, **CoD-style**, **Minimal** (smaller, fainter,
  labels off), **Left-handed** (mirrored).
- **Labels ON/OFF** toggle (small captions under Interact/Phone),
  **Reset layout**, EXIT discards, DONE saves.
- Layout persists across sessions (own file + inside the game save) and
  survives preset changes until you reset.

## Controls (unchanged functions, new skin)
Touch: left stick move (edge = sprint) / Sprint Lock, drag right to look,
FIRE, ADS (tap-toggle or hold, in Settings), Jump, Crouch/slide, Prone,
Melee, Throw, Swap, Reload, Interact, Phone, Pause, hotbar slots, weapon
card tap = wheel. Controller: sticks move/look, LT ADS, RT fire, A jump,
X interact/reload, B crouch/slide, Y swap, LB throw, RB melee, d-pad
phone/fish/wheel, stick-click sprint, hot-plug toast + Xbox/PS glyphs,
rumble. Desktop: WASD+mouse, E, Space, Shift, Ctrl, Tab/M, Q, R, Esc.
Settings keep: UI scale, global opacity, colourblind heat, look
sensitivity, deadzone, invert Y, gyro, aim assist, auto-sprint, ADS mode.

## Verification (actually run)
- Headless parse clean.
- Extended `--autotest`: full v0.2 suite (grow→sell loop, wildlife/pets,
  fishing, hijack/chop, hotels, lockpick/safe/robbery/deposit, interiors
  34/0 fall-through, sprint/stamina, traffic/loot/Eyesore) **plus new HUD
  checks**: all 13 buttons + joystick inside viewport, layout save/load
  roundtrip, Minimal + Left-handed presets inside viewport, editor
  pick/drag moves the fire button. Prints `AUTOTEST_HUD_OK` + `AUTOTEST_OK`.
- Screenshots at 2400×1080 inspected for clipping/overlap/readability:
  HUD in town, HUD editor, weapon equipped, controls at Motel Row.
- `apksigner verify` + `aapt2 dump badging` on the shipped APK.
- **Not tested on Ian's physical phone or with a physical controller** —
  touch feel, pinch behaviour and pad pairing are Ian's verdict.

## Known limits / roadmap
- Editor drags buttons + joystick; minimap/compass/weapon card/hotbar are
  fixed-position (presets move the buttons around them).
- Icons are procedural pictograms, deliberately simple; bespoke icon art
  can come later without changing layout.
- Everything else from the v0.2 roadmap stands (sound, NPC animation,
  territory overlays, full hurricane chain, etc.).
