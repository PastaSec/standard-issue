# Standard Issue v0.3 — Graphics overhaul + visible plants/equipment/crafting + new icon

Ian's v0.2.1 phone verdict: "Graphics still looking weird, skewed, not high
quality", then "you should be able to see the plants and use a variety of
equipment and buy", "same for other craftable items", "Icon should be better
too for app icon". This build answers all four. Installs over v0.2.1/v0.2.2,
save kept (same signing certificate). versionName 0.3, versionCode 5.
(Interim v0.2.2 / versionCode 4 was a straight re-export of v0.2.1 at Ian's
"Regenerate the signed APK" request.)

## Diagnosis (from Ian's screenshots + code)

- Flat untextured colour slabs: every surface was a plain colour on a shared
  unit box, non-uniformly scaled — hence stretched proportions everywhere.
- Giant floating labels (HOLDING CHAIR / BED - SLEEP / MOTEL ROOM) overlapping;
  EXIT mirrored ("TIXE") because Label3D was double-sided and seen from behind.
- Skew: 72° vertical FOV on a 2400×1080 (~21:9) screen is ~116° horizontal —
  heavy edge distortion. Now 60° default with a slider.
- Flat lighting, washed colours, no sky/clouds, painted-rectangle windows.

## Graphics

- Procedural textures generated in code (original art), world-scale UVs on
  real-size box meshes — no stretching: asphalt speckle/cracks, concrete
  joints, grass, stucco, brick, wood planks, shingles, panelled doors,
  framed windows with curtains/reflection, carpet, wood floor, wallpaper,
  ceiling tiles, sand, water, leaf/trunk, metal, fabric, soil. Shared
  materials, mipmaps + anisotropy.
- Building detail: foundations, parapets/cornices, roof caps + AC/vents,
  corner pillars, recessed framed windows with sills, glass doors, sloped
  awnings on posts, designed sign boards (fictional Florida names) with
  readable text, OPEN neon, hours plaques, posters, parking lines/bumpers,
  curbs, sidewalks, crosswalks, streetlights with fixtures, palms with
  segmented trunks/fronds/coconuts, oaks with branches, hedges, dumpsters.
  Motel: covered walkway on pillars, panelled teal doors, room-number
  plaques 101–106, framed windows, AC units.
- Interiors: real prop models — bed (frame/mattress/pillow/blanket), sofa,
  TV, lamp with emissive shade, kitchen (cabinets/stove/sink/fridge),
  workshop bench (pegboard/tools/jars/scale), holding chair (legs/back/
  restraint straps), rugs, wall art, clock, ceiling lights, warm omni light,
  wallpaper/wainscot/baseboards.
- Labels: giant floaters gone. Small plaques/nameplates/pot tags only,
  single-sided correctly-facing text (no more mirrored EXIT), distance
  visibility limits. Interact caption tells you the action.
- Lighting/atmosphere: procedural sky gradient + sun, drifting clouds, fog,
  ACES tonemapping + colour adjustment, sun shadows (PSSM), emissive
  windows/neon/headlights at night, day/night/weather still drive it all.
- Vehicles/NPCs/animals: cars with glass cabin, pillars, mirrors, handles,
  chrome bumpers/grille, head/taillights, plates, tyres + hubcaps; NPCs with
  hair/eyes/shoes/belt; animals with eyes/noses/collars.
- Camera/render settings (Phone → Settings): quality presets
  Performance (MSAA off, render scale 0.75, shadows 90m, glow off) /
  Balanced (MSAA 2x, 0.9, 180m, glow on — default) / High (MSAA 4x, 1.0,
  260m), FOV slider 48–78 (default 60), FPS counter toggle, frame cap
  (off/30/60/90/120). Real FPS on the Galaxy is Ian's verdict — not claimed.

## Visible plants + equipment (grow)

- Every plant is a real 3D model: seedling → vegetative bush → flowering
  colas with pistil hairs (purple/orange/white by strain) and trichome
  sparkle at maturity; strain height/leaf colour differ; health shows —
  yellowing, droop when dry, nutrient-burn tips, mould spots; gentle sway;
  small pot tags (strain + stage), no giant text.
- Grow spaces: motel tent (open front, reflective back, light bar), house
  room, warehouse rows you can walk between, backyard greenhouse; drying
  rack with hanging buds, curing jars on shelves, pack/mix bench with scales.
- Equipment catalogue — 56 buyable items, visible when placed, functional in
  the science model (light/temp/humidity/smell/quality/power): lights
  (CFL/LED/HPS/full-spectrum pro), tents/room buildout/greenhouse, climate
  (fan, exhaust + carbon filter, AC, heater, humidifier, dehumidifier, CO2),
  water/feed (can, drip, hydro DWC, reservoir, pH/EC meter, nutrient line,
  premium soil/coco/perlite), pots/trellis/shears/loupe, harvest (trim
  machine, curing jars, vacuum sealer, scales, label printer), power
  (generator, solar, breaker panel). Starter kit (CFL + fan + can + shears)
  stays playable with no purchases; objective teaches first light + fan.
- Power bill scales with draw; breaker trips over ~3.5kW without panel/
  generator; solar offsets. Phone → Equipment: placed room, power/bill,
  light/temp/humidity/smell/quality, move gear between motel/house/
  warehouse, reset breaker, sell at 50%. Shops: Palmetto Grow Supply, Bulk
  Barn (second supplier), Flats Hardware, Sunshine Rx stock gear by family.

## Same for other craftable items

- Kitchen: brownie/cookie trays, mixing bowl (stirs), gummy moulds, lemonade
  pitcher, ingredient jars; buyable candy thermometer, gummy depositor,
  bottling line, fridge/freezer (+ pro stove, stand mixer).
- Oils/concentrates: press with moving ram + dripping oil into jar, infuser
  pot, balm tins, dropper bottles, cartridges; hand press, hydraulic press,
  rosin plates, filtration kit, cartridge filler, light-proof storage safe.
- Lab (abstract fictional kit only): bubbling flasks, crystallising trays,
  tablet press stamping; fume hood, precision scales, tablet press, blister
  sealer, bench tiers.
- Legit goods: soap moulds/curing bars, lit candles, coffee roaster + bags,
  bait tub; soap cutter, candle melter, roaster, grinder, display shelves.
- Mixing bench: bowls + coloured ingredient jars + named strain jars.
- Finished-goods shelves visibly fill per family as you craft/package;
  equipment quality feeds craft quality (and +1 yield at high gear);
  phone Equipment page grouped by family. Employees/station timers remain
  as before (no new visible-worker animation this build).

## App icon

- New original icon: Florida-noir gold shield badge on deep teal, palmetto
  fronds, sunset stripes, gator silhouette, star — no text, readable small.
- Android adaptive icon (foreground + background layers, safe zone), legacy
  icon, monochrome themed layer included as source (Godot's exporter does
  not wire the monochrome layer into the manifest — noted honestly).
  Preview sheet: screenshot-v0.3-icon-sheet.png. Source: icon.svg +
  tools/make_icon.py in the repo.

## Kept from v0.2.1

Circular CoD-style HUD + preset editor, controller support, landscape lock,
all gameplay systems, save compatibility (old saves load; equipment defaults
to the starter kit).

## Verification (actually run)

- Headless parse clean. Full `--autotest` exit 0: v0.1 loop, wildlife
  145 animals/23 species, interiors 34 checked 0 fall-through fails, HUD
  inside viewport + layout roundtrip, sprint/stamina, traffic/lights/ticket,
  loot/pickpocket, Eyesore, equipment (buy LED + fan, light x1.08 → x1.404),
  plant stages seedling/veg/flower/ready, craft families (buy one gear item
  per family, craft all four stations, visible finished-goods stock),
  AUTOTEST_OK.
- Screenshots 2400×1080 inspected (flawed ones fixed and re-shot): motel
  exterior, grow tent, downtown day, downtown night, vehicle, equipment
  shop, warehouse rows, kitchen, oils, lab, legit goods, icon sheet,
  before/after pair vs Ian's v0.2.1 phone screenshots.
- APK: StandardIssue-v0.3.apk, 26,697,333 bytes, SHA256
  1c711328046fc6d1152d9dc125dc63693e5b0addf36ebff5d623bea3bdeb0075.
  apksigner verify OK, certificate SHA-256 digest
  76f9f8a80773d1ca8afe7c8c9aa49921807cae9da70d89e7924a22e647bff58a —
  identical to v0.2.1/v0.2.2 (installs over, save kept). aapt2 badging:
  package com.servicestandardgroup.standardissue, versionCode 5,
  versionName 0.3, minSdk 24, targetSdk 36, arm64-v8a, label
  "Standard Issue", only permission VIBRATE, adaptive icon
  res/mipmap-anydpi-v26/icon.xml plus legacy/foreground/background/
  monochrome mipmaps mdpi–xxxhdpi present. One aapt2 warning: Godot's
  template references a themed_icon.xml that is not in the package;
  adaptive + monochrome resources themselves are present.

## Honest limits

- Not tested on Ian's Galaxy or a physical controller; FPS/touch verdict his.
  Mature plants are detailed (hundreds of small parts each) — if Balanced
  stutters with a full warehouse, drop to Performance and tell us.
- Smell stat is modelled (filter/tent/sealer) and shown on the phone; it does
  not yet feed police heat decay. Equipment has no per-item wear/repair —
  breaker reset, move and sell are the maintenance loop this build.
- Screenshots rendered on desktop software GL; the phone will differ slightly.
- GitHub push still held pending Ian's public/private call on the repo.
