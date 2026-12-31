# Standard Issue v0.5

3D open-world Android tycoon game (Godot 4.8, GDScript, Compatibility renderer).
Original town (Palmetto Flats), original art, Schedule I-style mechanics.
All crafting/growing/mixing steps are abstract game actions modelled on real
underlying science — no real-world illicit instructions anywhere in the game.

## Layout
- `project.godot`, `main.tscn`, `icon.svg` + `icon*.png` (adaptive icon layers,
  `tools/make_icon.py`), `export_presets.cfg`
- `scripts/main.gd` — the whole game, procedural world + systems (~13,000 lines: town, businesses,
  science crafting, police/factions/weapons/capture, weather, wildlife/pets/fishing,
  swamp/airboats/jetskis, hijacking/chop shop, hotels, lockpicking/robberies/bank heist,
  Easter eggs, skills, Florida-noir UI, v0.3 graphics overhaul: procedural textures,
  world-scale UVs, sky/clouds/shadows, quality presets + FOV/FPS/frame-cap settings,
  visible 3D plants + 56-item buyable equipment catalogue, visible crafting
  stations for kitchen/oils/lab/legit/mixing with animated props + stock shelves)

## Build (this machine)

Clean-container recipe used for v0.4 (works on x86_64 or arm64 — use the
matching Godot build):

```
Godot --headless --path . --export-release "Android" out-unsigned.apk
zipalign -f -p 4 out-unsigned.apk aligned.apk
apksigner sign --ks standard-issue.keystore --out StandardIssue-v0.4.apk aligned.apk
```

Editor settings the exporter needs (`~/.config/godot/editor_settings-4.8.tres`):

```
[resource]
export/android/java_sdk_path = "/usr/lib/jvm/java-21-openjdk-arm64"
export/android/android_sdk_path = "<sdk>"
export/android/adb = "<sdk>/platform-tools/adb"
```

The SDK must contain `platform-tools`, `cmdline-tools/latest`,
`build-tools/36.1.0` (that exact directory name — the exporter looks it up by
version string) and `platforms/android-36`. If `sdkmanager` cannot reach the
network, Google's plain zips are enough:

```
build-tools_r36.1_linux.zip          -> build-tools/36.1.0
platform-36_r02.zip                  -> platforms/android-36
platform-tools-latest-linux.zip      -> platform-tools
commandlinetools-linux-*_latest.zip  -> cmdline-tools/latest
```

Icon PNGs are not committed. `python3 tools/make_icon.py` regenerates the
procedural set; otherwise supply `icon.png` plus 432x432 `icon_foreground.png`
and `icon_background.png`.

Original notes for the author's workstation:
- Godot 4.8-stable: `~/workspace/godot-toolchain/Godot_v4.8-stable_linux.x86_64`
- Export templates: `~/.local/share/godot/export_templates/4.8.stable/`
  (android_release.apk / android_debug.apk from the official .tpz in
  `~/workspace/godot-toolchain/downloads/`)
- JDK 17: `~/workspace/.android-toolchain/jdk`
- Android SDK: `~/workspace/godot-toolchain/sdk`
  (platform-tools, build-tools 36.1.0, platforms/android-36; sdkmanager could
  not traverse the egress proxy, so SDK zips were fetched directly from
  dl.google.com and unpacked into the standard SDK layout)
- Editor settings (`~/.config/godot/editor_settings-4.8.tres`) point
  `export/android/java_sdk_path` and `export/android/android_sdk_path` at the above.
- Release keystore: `~/workspace/godot-toolchain/signing/standard-issue.keystore`
  (alias `standardissue`; password in the build notes/changelog process — keep private)

Export:
```
Godot --headless --path . --export-release "Android" out-unsigned.apk
zipalign -f -p 4 out-unsigned.apk aligned.apk
apksigner sign --ks standard-issue.keystore --out StandardIssue-v0.4.apk aligned.apk
```

## Dev checks
- Parse: `Godot --headless --path . --check-only --script scripts/main.gd`
- Systems autotest: `Godot --headless --path . -- --autotest`
  (v0.1 loop + tame/train/hunt/cook, boat+airboat fishing, jetski fall/remount/
  race, hotwire/carjack/chop, hotel rent/stash/sleep/alias, lockpick/safe/
  robbery/deposit/secret, save/load with pets; prints AUTOTEST_OK +
  AUTOTEST_WILDLIFE_OK)
- Screenshots: `xvfb-run Godot --path . --resolution 2400x1080 -- --shot=start`
  (modes: start, controls, hud_town, hud_editor, weapon, signs_day, signs_night,
  interstate, eyesore, hud, phone_home, phone, shop, map, lockpick, fishing, animals, hotel,
  motel_ext, grow_tent, downtown_day, vehicle, equipment_shop, warehouse_rows,
  kitchen, oils, lab, legit)

## Controls
LANDSCAPE LOCKED (sensor-landscape). Touch (CoD Mobile-style circular HUD,
v0.2.1): big gold-ring joystick edge = sprint (+ round Sprint Lock), drag
right look, circular icon buttons (big FIRE bullet, ADS scope, Jump/Crouch/
Prone figures, Reload, Swap, Melee knife, Throw grenade, context Interact,
Phone/Pause), circular player-centred minimap, compass strip with degrees,
weapon card + icon hotbar slots. HUD Preset Editor (Pause or Settings):
drag buttons, pinch/slider size + opacity, Default/CoD-style/Minimal/
Left-handed presets, labels toggle, persistent layout. Controller: sticks move/look, LT ADS, RT fire,
A jump, X interact/reload, B crouch, Y swap, LB throw, RB melee, d-pad
phone/fish/wheel, hot-plug + glyphs + rumble. Desktop: WASD+mouse, E, Space,
Shift sprint, Ctrl crouch, Tab phone, Q weapon, R reload, Esc.
Sprint drains stamina (exhaustion, regen delay, gym raises max).
Vehicles: everything with an engine drives (golf cart to helicopter);
traffic lights/signs enforced - tickets for reds/speeding.
Sneak behind people to pickpocket; search containers Fallout-style.
Lockpicking: rotate pick to sweet spot, turn tension, don't snap pins.
Settings (phone): UI scale/opacity/left-handed/colourblind heat, look
sensitivity, deadzone, invert Y, gyro, aim assist, auto-sprint, ADS mode,
master/SFX/ambience volume, mute, test sound.

## v0.5 (this build)
Audio pass. 34 sounds are synthesised at runtime into AudioStreamWAV buffers
(no sample files, ~0.45 s once at load) and mixed through SFX / UI / Ambient
buses under Master. Weapons, reloads, dry fire, melee, tasers, footsteps by
surface, jumping, engines, sirens, thunder, cash and menu clicks all fire.
Ambience follows time of day and location (birds, crickets, swamp frogs, rain
bed). Phone > Settings > AUDIO has master/SFX/ambience steppers, a mute toggle
and a test button; levels persist in the HUD layout JSON. `tools/analyze_audio.py`
verifies the generated waveforms offline. See CHANGELOG-v0.5.md.

## v0.4
Mobile performance pass. The town's ~27,700 static meshes are merged per
material into spatial chunks after the world is generated, which cuts draw
calls from 4,649 to 1,671 per frame at the downtown start position and scene
nodes from 33,491 to 15,729. Nothing that moves or is toggled at runtime is
touched. See CHANGELOG-v0.4.md.

## v0.3.3
HUD header fix, animal/NPC building collision steering. See CHANGELOG-v0.3.3.md.

## v0.2.1
CoD Mobile-style circular HUD replacing the boxy buttons (original
procedural pictograms), circular minimap, compass ticks, weapon card,
HUD Preset Editor with drag/pinch/presets, right-edge clipping fixed.
See CHANGELOG-v0.2.1.md.

## v0.2
Wildlife/pets/hunting/cooking, boat fishing minigame, Palmetto Swamp +
airboats, jetskis + races/stunts, vehicle hijacking + chop shop, 3 hotels/
motels (rent/stash/buy as fronts), Fallout-style lockpicking, safes,
robberies, bank heist + safe deposit boxes, 14 Easter eggs, skills page,
full UI overhaul. See CHANGELOG-v0.2.md for the honest in-vs-roadmap split.

## Roadmap v0.3+
NPC animation + sound, ADS, territory overlays, full hurricane chain,
checkpoints, physical heist crew, vehicle/character customisation depth,
prison/court depth, mayor/elections depth, news/radio depth, festivals,
investing, pool/darts/poker, armoured truck, bespoke UI icon art.

## Unreal Engine 5.9 port

A separate native Unreal project is in [`Unreal/StandardIssueUE/`](Unreal/StandardIssueUE/).
The original Godot project remains at the repository root as a fallback; this
port does not replace it.

The current first-person motel-shift slice includes a procedural room and work
stations, a short plant/water/grow/harvest loop, drying and packaging, phone
orders, delivery, cash and reputation. It also has touch-friendly order,
interact and pause controls plus keyboard shortcuts. Procedural action tones
play on key interactions and an SFX slider adjusts their volume; ambient music
and broader soundscape work remain future polish.

Open `Unreal/StandardIssueUE/StandardIssueUE.uproject` with Unreal Engine 5.9.
See [`Unreal/README.md`](Unreal/README.md) for the port overview and controls.
Generated Unreal build folders and APKs are intentionally not committed.
