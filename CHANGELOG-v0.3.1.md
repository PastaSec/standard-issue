# Standard Issue v0.3.1 — Close button, universal Back, interactive map

Bugfix release from Ian's v0.3 Galaxy playtest: "Close phone button doesn't
work. The back button should work to exit or go back from whatever screen."
Plus: "Also the map should be interactive."

Installs over v0.3, same signing key, save kept. Landscape locked.

## Root cause (close button)
Two compounding faults:
1. The phone Close button called `_toggle_phone()`, which early-returns when
   `started` is false — so a phone opened from the start-screen or pause
   Settings was a dead button and a trap. Esc handling also lived in
   `_unhandled_input`, which early-returns when paused/not started, so there
   was no escape hatch either.
2. `emulate_mouse_from_touch` was off, so plain panel Buttons were unreliable
   under touch (the round HUD buttons worked, panel buttons were the flaky
   ones). Now on, with double-fire guards on the custom touch controls.

## Fixed
- **Close Phone works from every screen**: unconditional `_close_phone()`,
  big ✕ Close button top-right of the phone plus a full-width ✕ Close Phone
  at the bottom. Panels come to front when opened; feedback labels no longer
  intercept touches.
- **Universal Back** (Android system Back, Esc, controller B/Circle): one
  level at a time — HUD editor (discards) → lockpick/fishing/timing
  minigames cancel → shop/dialogue/crafting menu closes → phone app returns
  to phone home → phone closes → pause resumes. In the open world Back opens
  pause (never quits by accident); on the title screen Back asks
  confirm-quit. `quit_on_go_back` disabled; Back is handled by the game's
  own stack (`NOTIFICATION_WM_GO_BACK_REQUEST` + `_input`).
- All other close/back/X buttons audited (shop, dialogue, settings, HUD
  editor EXIT/DONE, minigame quit buttons) — they share the fixed touch path.

## Interactive map (Phone → Map, or tap the minimap)
- Drag to pan, pinch (or wheel / magnify gesture) to zoom, district labels,
  street grid, I-404, river/swamp, live player arrow.
- Tap a marker for an info card: name, type, distance, hours + open/closed,
  keeper/clerk, owned/for-sale. Tap open ground to drop a point.
- **Set Waypoint** from marker or ground: magenta diamond on full map and
  minimap, objective text + distance on HUD, compass marker. Clear anytime.
  (An accepted delivery order still takes objective priority.)
- Filter toggles: Businesses, Customers, Properties, Vehicles, Secrets
  (found), Territory (faction overlay), Animals (your pets). Legend on map.
- **Taxi** only to property you own — fare by distance, time really passes.
  No teleport cheating.
- Controller: left stick pans, LB/RB zoom, A selects at map centre, B backs
  out (map → phone home → closed).

## Verification
- Headless parse clean; full `--autotest` passes including new
  `AUTOTEST_BACK_MAP_OK`: actual Close button signal closes phone (in-game
  and from start Settings), Back from phone app/home, shop menu, pause,
  in-world, lockpick, timing, fishing, HUD editor, title confirm-quit;
  map open/pan/zoom, tap marker selects, waypoint set/clear, ground tap,
  Back map → home → closed. Interiors regression 34/0, HUD bounds OK.
- APK: zipalign + apksigner verify OK, cert identical to v0.3
  (`76f9f8a8…ff58a`), versionCode 6 / versionName 0.3.1, minSdk 24,
  targetSdk 36, arm64-v8a, only VIBRATE, adaptive icon present.
- Screenshots 2400×1080: interactive map with marker card + waypoint,
  phone with both Close buttons.

## Honest limits
- Physical Android Back button and pinch gestures not tested on Ian's Galaxy
  here — logic is autotest-verified, thumb feel is his verdict.
- Map action row (Set/Clear/Taxi/Centre) sits just below the info card;
  scroll the phone content a touch if it is below the fold.
- Taxi destination is the property's street position, not inside it.
