# Standard Issue v0.3.3 — HUD header + animal/NPC collision

Bugfixes from Ian's v0.3.2 Galaxy screenshots: "What's up with the words on
the side? They should be in header, no?" and "Also animals walk right
through buildings etc".

Installs over v0.3.2, same signing key, save kept. Landscape locked.

## HUD header

Root cause: the top-left status was a bare VBoxContainer placed at a
position with no width. Its labels autowrap (v0.3.2 change), and an
autowrap label's minimum width collapses to about one character — so
cash/day/heat rendered vertically, one character per line, down the left
edge.

- Status is now a proper header card top-left with an explicit rect
  (refit on resize/UI-scale change, capped width, ends before the compass
  strip): cash/bank, day/time/rank/weather, heat/wanted/investigation in
  three horizontal rows on a dark-glass backing.
- Header rows are single-line (no autowrap, ellipsis if squeezed).
- Audited every other HUD label for the same collapse: objective/prompt/
  toast keep autowrap only with explicit anchor widths; district, banner,
  money floater, SAVED and FPS labels are single-line; crosshair already
  was; hotbar counts and weapon card are custom-drawn in fixed slots.
- Regression autotest asserts header width >200px, sane height, clear of
  the compass, at 2400/2340/1920/2560×1080 and 1280×720 aspects × UI
  scales 0.75/1.0/1.35.

## Animals/NPCs no longer walk through buildings

Animals and NPCs are plain Node3Ds with no physics body, so nothing
stopped them crossing walls. Now every solid world collider (buildings,
houses, businesses, fences/posts, props, parked vehicles, tree trunks,
streetlights) also registers as a steering obstacle in a 40m spatial
grid (~860 obstacles), and movers path around them:

- Ground/hop animals, pets, customers, pedestrians, rival dealers and
  cops steer with deflection/wall-following and axis slides; wander
  targets and spawn points are relocated out of buildings (including
  obstacles added by later world builders).
- Pets follow around obstacles and, if stuck behind a wall for >2.5s,
  rejoin beside the player; door transitions still teleport pets inside
  with the player. Animals don't enter interiors on their own.
- Birds avoid facades below roofline or climb over; above roofs they're
  exempt. Wall lizards (anole/gecko) still climb walls deliberately.
  Swimmers (shark/gator/croc) stay in river/swamp/pond/open water and
  stop at the bank instead of crossing land/buildings.
- Distance culling unchanged; steering only runs for visible animals.

## Verified

- Headless parse clean; full `--autotest` passes including new
  `AUTOTEST_ANIMAL_COLLISION_OK`: a dog steered straight at the motel for
  10 simulated seconds never enters its footprint (stops at the wall
  face), no ground animal spawns inside an obstacle, pet follows through
  the motel door, bird-over-roof and swimmer-water checks pass. Header,
  responsive, back/map, interiors (34, 0 fall-through), HUD and wildlife
  suites still pass.
- Screenshots inspected: in-game HUD header + dog/cat in the motel
  forecourt at 2400×1080 and 1920×1080, start screen still centred
  (`screenshot-v0.3.3-*.png`).
- APK signed with the same key as v0.3.2 (installs over, save kept),
  versionCode 8 / versionName 0.3.3, adaptive icon present.

## Honest limits

Not tested on Ian's physical Galaxy. Steering is local avoidance, not
full pathfinding: an animal whose target is directly behind a wide
building will wall-follow around it, but may occasionally take the long
way or pick a new wander target instead. Moving traffic vehicles are not
steering obstacles (parked ones are); animals can still cross roads in
front of cars, Florida-style.
