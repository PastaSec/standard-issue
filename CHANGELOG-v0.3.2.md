# Standard Issue v0.3.2 — Startup/UI scaling fix

Bugfix from Ian's v0.3.1 Galaxy screenshot: "Scaling is skewed on startup" —
start panel shifted right, title/text/buttons clipped off the right edge,
joystick/HUD visible behind the panel.

Installs over v0.3.1, same signing key, save kept. Landscape locked.

## Root cause

Panels were positioned by fractional anchors alone (start panel 23%–77% of
width). A Godot `PanelContainer` grows past its anchor rect to fit its
children's minimum sizes, and long label lines / fixed minimum widths
(notably the full map's 760px minimum) forced panels wider than their
anchor rect. Anchored at the left fraction, the extra width spilled off
the right edge — worse on wider phone aspects (Galaxy ~2.17:1 vs the
1280×720 design base) and at larger UI-scale settings. The HUD also had
no visibility rule for menus, so joystick/buttons/minimap drew behind
the start panel.

## Fixed

- **Responsive panel fitting**: every panel (start, pause, phone,
  shop/dialogue menu, lockpick/fishing/timing minigames, HUD editor) is
  registered with its intended fractional rect and refit to an explicit,
  centred, size-capped rect fully inside the viewport on startup, on
  every window resize, and on UI-scale changes. Ultrawide screens get a
  centred card (max 980px design width), not an edge-to-edge slab.
- **Text wraps/clips instead of forcing width**: labels autowrap by
  default, buttons clip with ellipsis, start/pause/phone/menu content
  scrolls vertically with horizontal scrolling disabled, and the full
  map no longer demands a fixed 760px minimum width.
- **No HUD bleed-through**: joystick, action buttons, minimap, compass,
  status, hotbar and weapon card hide behind start/pause/phone/shop/
  minigame panels (HUD editor excepted — the buttons are what's being
  edited) and return in game.
- Phone tab bar slightly compacter so it fits narrow viewports and the
  maximum UI scale.

## Verified

- Headless parse clean; full `--autotest` passes, including new
  `AUTOTEST_RESPONSIVE_OK`: start/pause/phone/menu panels asserted fully
  inside the simulated viewport and start panel centred at aspects
  2400×1080, 2340×1080, 1920×1080, 2560×1080 and 1280×720, each at UI
  scales 0.75 / 1.0 / 1.35; HUD asserted hidden on the start screen and
  visible in game. Back/map, interiors (34, 0 fall-through) and HUD
  bounds suites still pass.
- Screenshots of start screen, phone and shop at multiple resolutions
  inspected for clipping (see `screenshot-v0.3.2-*.png`).
- APK signed with the same key as v0.3.1 (installs over, save kept),
  versionCode 7 / versionName 0.3.2, adaptive icon present.

## Honest limits

Not tested on Ian's physical Galaxy — desktop/Xvfb renders at the same
resolutions, but his phone's exact viewport/DPI is the final verdict.
Very long shop/dialogue button text now ellipsises instead of widening
the panel.
