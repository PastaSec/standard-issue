# Standard Issue v0.1 — changelog & player guide

**What it is:** a 3D first-person open-world tycoon game for Android (Godot 4.8),
set in Palmetto Flats, a fictional Florida town. Original name/town/art;
Schedule I-style mechanics. All growing/crafting/mixing is abstract game
actions modelled on real underlying science — **no real-world illicit
instructions, quantities or procedures anywhere in the game or this document.**

## Install
1. Download `StandardIssue-v0.1.apk` (25 MB, arm64, Android 7.0 / API 24+).
2. Open it with **My Files / the package installer** — on Ian's phone Termux
   may hijack `.apk` files; if it opens in Termux, long-press the file →
   Open with → Package installer (or clear Termux defaults in Settings).
3. Allow "install unknown apps" for the installer if prompted. Landscape.
4. First loop: Play → walk to the motel room door in front of you → Interact →
   grow tent → plant Palmetto Purple → water/feed → harvest → dry → package →
   phone orders → deliver. You start with $120, 4 seeds, soil, pots, baggies.

## Controls
- **Touch:** left joystick (push to edge = sprint), drag right side to look,
  Interact (labels itself), Jump, Sneak toggle, Phone, Pause, FIRE, Reload,
  hotbar (seeds / bags / eat / skateboard / weapon / drop product).
- **Desktop fallback:** WASD + mouse (click captures), E interact, Space jump,
  Shift sprint, Ctrl/C sneak, Tab/M phone, Q swap weapon, R reload, Esc pause.
- Vehicles: joystick/W-S throttle, A/D steer; plane: hold Jump/Space to climb.

## In v0.1 (verified in build)
- **World:** ~900×900 m town + airstrip + Isla Verde island; districts Motel
  Row, Downtown, Suburbs, Industrial, Palmetto Park, River & Docks, Airstrip.
  Per-run procedural counts (headless-verified): ~140 buildings, ~59 houses,
  ~198 trees, 162 streetlights, **41 enterable interiors**, 89 NPC bodies,
  26 businesses, 18 named customers. Fog + shared meshes/materials for phone
  performance. District popups, minimap, compass, phone map with markers,
  objective distance. Sprint/stamina + skateboard.
- **Enterable businesses (26):** Palmetto Grow Supply, Bulk Barn Grow Co-op
  (2nd supplier, different prices/hours), Flats Hardware, Gas & Go (late),
  Sunshine Pharmacy, Lucky Pawn, Spin Cycle Laundromat, Suds & Shine Car
  Wash, Daisy's Diner, Rusty Anchor Bar, Palmetto Realty, First Palmetto
  Bank, Golden Palmetto Casino, Velvet Palmetto (strip club, clothed,
  non-explicit, $20 cover), Palmetto Athletic Club (gym/pool), Palmetto
  Marina, Palmetto Air Hangar, Palmetto Police Station, Sunset Motel Office,
  hidden Back Room speakeasy (rep/password), Palmetto Arms & Tackle (gun
  store), Palmetto Auto Sales, Threads & Thrift, Sharp Cuts Barber & Tattoo,
  Palmetto Courthouse & Jail, Palmetto Town Hall. Plus motel room, purchasable
  house, warehouse, 12 customer houses with generic interiors. Each business:
  door prompt, interior, counter/props, named keeper, hours, exit.
- **Supply stores:** grow, co-op, hardware, convenience/gas, pharmacy, pawn —
  distinct stock, price multipliers, daily restock, stock limits, buy 1 /
  bulk ×5 (10% off) on cheap items, insufficient-funds handling.
- **Ownership/fronts:** buy house $2,500, warehouse $7,500, pawn $6,000,
  laundromat $3,500, car wash $5,000, casino $20,000, strip club $12,000 via
  Realty. Fronts wash cash → bank over time (capacity/rate), legit daily
  income, collect inside, shown in phone Money.
- **Core loop:** 4 strains (genetics: yield/potency/hardiness/cycle), grow →
  harvest → dry/cure → package; mixing bench (named blends + effects);
  phone text orders (accept / counter +20% / decline, deadlines, meeting
  spots), 18 customers with preferences, street samples unlock customers,
  player-set prices, reputation + rank (Street Rat → Kingpin), cash vs bank
  + ATM, dealer Milo (recruit $400, hand product, auto-sell, collect 70%).
- **Crafting families (all five landed):** flower; kitchen (brownies,
  gummies, lemonade, coffee); oils/concentrates (infused oil, balm, tincture,
  vape cartridge); abstract lab (fictional pressed tablets / Verde Crystal,
  precursors via speakeasy); legit front goods (soap, candles, coffee bags,
  fishing bait). Stations in motel/house/warehouse; station temperature vs
  ideal affects quality.
- **Science simulation:** plants track soil moisture, N-P-K by stage, pH,
  temperature, humidity, light hours/intensity/spectrum (tent menu + LED
  upgrade). Overwatering/root stress, nutrient burn/deficiency (yellowing,
  stunting), heat stress, mould at high humidity in flower, light issues.
  Harvest by trichome maturity (clear/cloudy/amber); drying moisture band
  (target ~10–13%; too wet = mould, too dry/fast = harsh); curing improves
  quality. Mixing: caffeine energising, mint cooling, citrus bright,
  lavender calming, sugar sweet/harsh, etc., with diminishing returns and
  quality loss for nonsense combos. Phone Science tab explains why.
- **Venues/vehicles/missions:** casino slots + blackjack with chips;
  speakeasy premium stock; athletic club training raises max stamina, pool
  heals; marina rent/buy/board boat (drivable, throttle/steer), fishing off
  the dock; airstrip + hangar + mission board; flyable tiny plane
  (takeoff/climb/stall/crash respawn cost) and Isla Verde cartel cargo run
  ($1,500) + boat delivery ($350). Buyable sedan $2,500 / motorcycle $1,600,
  drivable. Alligators in river/pond.
- **Police/factions:** 5 district patrols + K9 Rex (longer detection) +
  Detective Marlowe; curfew 22:00–06:00, searches/confiscation/fines,
  wanted/heat, arrest (lose cash/product/time), investigation meter, raid
  warning → raid, station fine + risky bribe, police cars driving routes.
  3 factions (Palmetto Crew, Iron Palms MC, Syndicate) with territory,
  reputation, tribute/supply/territory-split negotiation, 6 rival dealers,
  poaching/robbery events.
- **Weapons/combat:** gun store + speakeasy black market; fists, bat, wrench,
  taser, pistol, revolver, SMG, shotgun, assault rifle, sniper, smoke
  grenade; damage/range/rate/mag/reload/noise/spread, attachments
  (suppressor/sight/extended mag), ammo, armour, condition/jams/repair,
  viewmodel, tracers, recoil, hit feedback; civilians flee, rivals shoot
  back, police armed response at wanted ≥2, surrender by sneaking with
  fists, hospital respawn. Minimal gore (fall + despawn).
- **Capture:** fictional night-night syringe (rank-gated, limited charges),
  stealth takedown, taser/melee knockouts, carry body (slow), holding chair
  in grow rooms, interrogate / ransom / release / recruit / kill choices with
  faction + investigation consequences. Abstract mechanics only.
- **Weather/seasons:** clear/cloudy/rain/thunderstorm/lightning/fog/heatwave/
  cold snap; rain particles, fog, lightning flashes; forecast in phone;
  Florida calendar from 1 June (wet/hurricane season → dry season); weather
  feeds grow humidity/temperature, heat drains stamina, rain cuts police
  visibility/heat gain, lightning risk on water. Rare hurricane warning →
  landfall (flooding, debris) and tornado (funnel, shelter indoors) events.
- **Roadmap venues already in world:** car dealership, clothing, barber/
  tattoo, courthouse (lawyer/plea), town hall (fund candidate/permit),
  news/weather feed in phone Messages.
- **Save/load:** JSON save (cash/bank/rep/heat/day/inventory/plants/orders/
  owned/dealer/weapons/factions/position…), autosave + sleep save, New Game.

## Known limitations (honest)
- Not tested on Ian's physical phone — verified headless + screenshot render
  on this machine only. Touch feel and frame rate on the S24 Ultra are the
  main unknowns; report back and v0.1.1 tunes them.
- Interiors are teleport rooms (door prompt → interior), not physically
  inside the exterior shell. NPCs are simple low-poly figures, basic AI,
  no animation rig. No sound effects/music yet.
- No fuel consumption, plane/boat upgrades, checkpoints/roadblocks,
  stash-house raids, rescue missions, vehicle body transport, ADS zoom
  button, or formal territory overlay polygons (territory is text/map labels).
- Hurricane/tornado are compact events, not the full multi-day chain
  (prep economy, outages, insurance, cleanup jobs) — roadmap.
- Procedural filler counts vary slightly per run; named content is fixed.

## Roadmap v0.2+ (Ian approved "add all of those")
Cars/motorcycles depth (steal/customise/garage/repair/fuel, chases, trunk
cargo incl. captive transport); character customisation + disguises depth;
property security (cameras/alarms/guards/guard dog Bay/locks/raid defence);
prison/court/bail/lawyer depth (charges, sentence, run operation by phone,
escape); mayor/elections/corruption depth; town news/radio feed depth;
Florida wildlife (airboat swamp, hunting, hazards); festivals/holidays;
investing (stocks/crypto); minigames (pool/darts/poker/street racing);
full hurricane chain; checkpoints/roadblocks; faction missions/raids;
sound; NPC animation; performance pass from device feedback.

## Verification (this build)
- Godot 4.8-stable headless parse: clean. Headless run: READY, counts above.
- `--autotest`: plant→grow→harvest→dry/cure→package→mix→craft brownie→shop→
  order/delivery→fire pistol→syringe/carry→save/load roundtrip: AUTOTEST_OK.
- Xvfb screenshot render checked (Motel Row, HUD, minimap, hotbar).
- APK: apksigner verify (v2+v3, 1 signer); aapt2 badging package
  `com.servicestandardgroup.standardissue`, versionCode 1, versionName 0.1,
  minSdk 24, targetSdk 36, arm64-v8a, launcher `GodotAppLauncher`, label
  "Standard Issue", only permission VIBRATE.
