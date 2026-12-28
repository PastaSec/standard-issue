# Standard Issue v0.2 — Wildlife, Swamp, Hotels, Heists + UI Overhaul

Ian's directions, 27 Dec 2026: "Also animals! Sharks, birds, lizards,
crocodiles, other furry friends, maybe you can train a few as pets or kill
and eat. Also fishing!!! Off the boats" · "Airboats and swamps" · "Jetskis
too" · "Ability to hijack cars, boats, planes etc. Also hotels and motels" ·
"Maybe being able to pick locks like fallout 4, on safes, robberies, banks
etc. Safe deposit boxes. Maybe some hidden Easter eggs" · "if this is the ui
we need to vastly improve".

All v0.1 systems remain. v0.1 saves load gracefully (new systems default).
Abstract game actions only — no real-world instructions anywhere.

## Install
1. `StandardIssue-v0.2.apk` (arm64, Android 7.0 / API 24+), landscape.
2. Open with **My Files / package installer** (Termux may hijack `.apk`:
   long-press → Open with → Package installer).
3. Allow "install unknown apps" if prompted. Installs over v0.1, save kept.

## Controls (new/changed)
- **Fish hotbar button**: cast off boat/airboat/jetski (anchored/slow), dock,
  pond, swamp and shore spots. Cast → wait for bobber dip → HOOK → tap REEL
  in rhythm, ease off when tension spikes.
- **Weapon hotbar button**: opens the weapon wheel.
- **Interact pill** labels itself: animals (feed/tame/harvest), vehicles
  (carjack/steal/remount), campfires, hotel desks/beds/safes, safes, back
  doors, secrets.
- Touch: joystick (edge = sprint), drag right to look, Jump/Sneak/Phone/
  Pause/FIRE/Reload. Desktop: WASD+mouse, E, Space, Shift, Ctrl, Tab, Q, R, Esc.
- Watercraft: joystick/W-S throttle, A/D steer. Jetski wake ramps = air;
  hard turns at speed = swim + remount. Airboat slides/drifts, skims swamp.
- Lockpicking: rotate pick ◀ ▶ to find the sweet spot, TURN TENSION;
  forcing it far off-centre snaps bobby pins (noise).
- Settings (phone app): UI scale, button opacity, left-handed layout,
  colourblind-safe heat indicator.

## UI overhaul (headline)
Before (v0.1): default Godot grey boxes, plain labels, cramped tabs.
After (v0.2): cohesive Florida-noir dark-glass theme, sunset-gold accent +
teal secondary, rounded cards with shadows and press states everywhere;
HUD top bar (cash/bank, day/time/weather, heat stars, stamina + health bars),
objective card, compass, minimap with legend, styled district popup/toast/
interact pill, icon hotbar with counts, round joystick + knob, labelled
action buttons, phone with status bar + app grid (Messages, Map, Products,
Money, Science, Wildlife, Skills, Secrets, Settings), start screen with
Play/Continue/How to Play/Settings, pause with settings, damage vignette +
low-health pulse, money +/− floaters, rank-up banner, save indicator.
Verified by screenshots at 2400×1080 (start, HUD/swamp, phone, shop, map,
lockpick, fishing, animals, hotel) — see deliverable screenshots.
Honest limits: icons are glyphs, not bespoke art; no animated transitions
beyond tweens; map filters/territory polygons still roadmap.

## Animals (145 animals, 23 species, distance-culled)
Sharks ×4 (river mouth/Isla/open water, fin + circling, bite risk, flee when
shot, trophy jaw), gulls ×10, pelicans ×4, egrets ×6 (protected), crows ×8,
owls ×4 (night), anoles ×12 (walls, dewlap), iguanas ×6, geckos ×8 (night
lights), alligators ×7 (real now — lunge/bite/death-roll), crocodiles ×4
(longer snout, greyer, teeth, protected, more aggressive), dogs ×6 (incl.
**Bay**, a Belgian shepherd stray at the motel), cats ×8 (incl. **Prudence**,
silver and unimpressed, at the motel office), raccoons ×7 (night, incl. the
Raccoon King), opossums ×4 (play dead), squirrels ×8, rabbits ×7, deer ×6
(dawn/dusk), Florida panther ×1 (rare, protected, dangerous), bullfrogs ×8,
cottonmouths ×4 (hazard), water snakes ×5, turtles ×8 (logs/pond).
Procedural low-poly models, flap/tail-sway/leg-shuffle/bob animation,
wander/graze/flee/predator AI, day/night activity, capped counts + culling.

## Pets & training
Tame dog/cat/raccoon/iguana/crow/gull/anole/gecko/rabbit/turtle by feeding
(pet food/meat/fish/bait) to 100% bond, adopt with a name (Bay keeps hers),
max 3 pets. Follow/stay/guard commands, training levels 0–5 (guard warns of
police/rivals and can scare robbers, fetch brings loot, scare clears areas),
hunger + feeding, injuries (vet at Sunshine Pharmacy $60, pet medicine),
phone Wildlife page (bond/hunger/training/commands/feed), pets ride in
boat/airboat/car (small pets on jetski), persist in save.

## Hunt / kill / eat
Animals have HP; weapons/melee/syringe (non-lethal) work, minimal gore.
Harvest meat/hide/feathers/scales/trophy with quality. Cook at campfires
(park, marina beach, swamp camp, Isla, motel) or kitchen with timing
minigame; eating restores health/stamina, raw meat risks sickness. Sell at
diner (meat/fish), pawn (hide/feathers/scales/trophy), marina (fish/trophy).
Protected species (panther/croc/egret/owl) + witnesses = fine + wanted;
hunting in town = heat, wilderness = quiet. Populations respawn over days.

## Fishing off boats (headline)
Full minigame from boat/airboat/jetski (anchored; jetski unstable) and
dock/pond/river/swamp/Isla spots — replaces the old instant marina menu.
12 species by zone/depth/bait/time/weather/season (bluegill, bass, catfish,
mullet, redfish, trout, snook, tarpon, mahi, gar, bowfin, peacock bass),
sizes/weights, trophy records in phone, cooler inventory (8, or 16 with big
cooler), sell at marina/diner, cook/eat, pet food, cut for bait. Sharks can
take the bait in open/Isla water (fight or cut line). Rods basic/pro/deep-sea
and worm/shrimp/lure/live bait at marina + hardware. No fishing at speed or
mid-police-chase (comedy toast).

## Palmetto Swamp + airboats
New district NE (map label + popup): cypress with knees, Spanish moss, lily
pads, murky channels, mud banks, local fog, fireflies at night, frogs,
cottonmouths, water snakes, turtles on logs, egrets, dense gators/crocs,
deer/raccoon/opossum/panther habitat, hidden camp stash. Shallow water slows
walking; mud can stick you (tap Jump to wiggle free); deep channels need
boat/airboat — normal boats and jetskis ground in the shallows.
Airboat: rent/buy at marina and **Gator Gus Airboat Tours** swamp shack
(enterable, owner NPC), fan/cage/seats model with spinning fan + night
headlamp, loud (attention + scares birds; muffler upgrade = stealth), fast
in shallow swamp, slide/drift handling, fuel, upgrades (engine/muffler/
cargo/cage), carries pets, fish/hunt from it, tour + charter jobs, swamp
smuggling shortcut (low police visibility, high gator risk), swamp channel
races. Weather/flood raises swamp water; hurricane aftermath debris notes.

## Jetskis
Rent/buy at marina (basic/sport/racing tiers, colours), very fast, tight
turns, wake spray, wake-ramp jumps with air time, shallow draft but grounds
in swamp mud, fall off on hard turns/landings/shark bumps with swim-back
remount, small-pet passenger, tow-tube thrill-ride job, buoy-course races
with stunt score (air time + near-miss buoys), fuel, upgrades (engine/hull/
storage box), marine patrol pursuit at high heat, life vest (fine without),
fishing from anchored jetski (unstable), shark interest at speed / with a
cooler full of fish.

## Hijacking / vehicle theft
20 stealable/ambient vehicles: parked cars/motorcycles/boats/airboat/
jetskis plus NPC-driven cars and boats. Carjack at gunpoint/melee (driver
flees/surrenders/fights/calls police by personality), syringe the driver
into the capture/ransom system, hotwire timing minigame, Fallout-style door
lockpick, or smash window (fast, loud, alarm). Witnessed = heat/wanted,
owner reports plate after a delay, police recognise stolen vehicles, gang
vehicles bring faction retaliation, premium cars have trackers.
**No Questions Auto** chop shop (Industrial SE, enterable, Salvage Sam):
repaint/plate/VIN scrub to keep it, sell stolen vehicles/parts, disable
trackers, repair, garage storage, fence loot. Plane theft at the airstrip
(tower warning, air patrol/customs risk, huge heat). Return/surrender a
vehicle to cut heat. Non-violent options retained throughout.

## Hotels & motels
Three new enterable lodging properties plus your Sunset Motel room:
**Palmetto Palms Motel** (Motel Row, $45/night), **The Palmetto Grand Hotel**
(Downtown, $140, pool/lounge/suite kitchenette), **Riverside Palms Resort**
(waterfront, $190, pool). Lobby, clerk NPC, corridor rooms, tourists,
rent by night/week, alias rental (cash premium, lower trace), room service,
amenities, lost & found, recruit staff, valet-parking theft temptation.
Room: sleep/save, stash safe (cash/items, raid-proof), shower (heat/
disguise refresh), TV news/weather, suite crafting, hide from police (heat
decays faster), noisy-neighbour/police-knock events, eviction strikes for
lockpicking guest rooms. **All three purchasable** as fronts (legit income +
cash washing + upgrades) — motel $8,000, Grand $26,000, Resort $34,000.
Phone Skills page shows lodging; map shows pink hotel markers; saves persist.

## Lockpicking, safes, robberies, bank, deposit boxes
Fallout-4-style touch lockpicking: rotate pick, feel wobble/feedback, turn
tension, pins snap near edges with noise; Novice/Advanced/Expert/Master
tiers; lockpick skill levels by use; bobby pins from hardware/pawn or craft
from scrap at the workshop; time passes and patrols move while you pick.
Applies to business back doors, safes, deposit boxes, vehicle doors,
warehouse cage, police evidence locker (raid it to cut investigation), gang
stash safes, hotel guest rooms, marina lockers, hangar door, house burglary
at night (dog alarm). Alternatives retained: bribe, smash (loud), syringe.
Safes in pawn/casino/bank/diner/bar/marina/gun store, hotel offices, gang
HQs: lockpick or combination-dial timing, cash/jewellery/seeds/documents,
alarm/dye-pack events. Store robberies (register + safe, clerk compliance,
silent-alarm timer, witness phones, mask/disguise cuts ID, casing intel,
heat by take/violence, fence at pawn/chop), ATM smash, house burglary.
**First Palmetto Bank** expanded: legit account/loan, vault, deposit box
room, cameras/guards/silent alarm, full heist path — case it, recruit crew
(driver/lookout/hacker), loop cameras (abstract), vault drill (abstract
timing), loot cash/gold, police waves, escape via swamp/airboat/plane,
5-day cooldown, news coverage. Rent your own safe deposit box (raid-proof
stash) or pick other boxes for cash/jewellery/deeds/blackmail/rare seeds.
Honest limit: heist crew are menu recruits with timer/heat effects, not
physical NPC crew members; hostages are flavour/heat only, non-graphic.

## Easter eggs (14, phone Secrets page with hints)
Golden gator statue (swamp), sunken treasure chest (Isla, shark-guarded),
UFO crash site (industrial fringe), ghost airboat (fog/night), Raccoon King
(behind diner, trades), buried cartel cache (3 map pieces), speakeasy second
room, rooftop sniper nest (rare rifle), underwater cave, abandoned
Palmetto Kingdom theme-park sign, Bay the Belgian shepherd, Prudence the
silver cat (feed for luck buff), Aegis briefing dossier + Director Silver
Fox suit (Town Hall), daisy in the ash (park, hope buff). Flipper-style
gadget at pawn beeps near secrets. Rewards: cash, items, perks, lore.

## Skills
Phone Skills page: lockpicking, safecracking, stealth, driving, fishing,
animal handling — all level by use with real effects (lock tolerance,
hotwire speed, fishing tension, etc.).

## Verification (actually run)
- Headless parse clean. Headless autotest extended and passing: v0.1 loop
  (plant/grow/harvest/dry/package/mix/craft/shop/deliver/fire/syringe/carry)
  plus tame/feed/train/guard Bay, hunt/harvest/cook/eat, boat fishing
  catch/sell, airboat rent/drive-in-swamp/fishing, jetski
  rent/drive/fall/remount/race, hotwire steal, carjack, chop repaint, stolen
  boat, hotel rent/stash/sleep/alias, lockpick success + pin break, safe
  open, store robbery, deposit rent/stash/pick, Easter egg discovery,
  save/load with pets, all phone tabs. Prints AUTOTEST_OK +
  AUTOTEST_WILDLIFE_OK (145 animals, 23 species).
- Screenshots at 2400×1080 inspected for overlap/clipping.
- APK signed + `apksigner verify`, `aapt2 dump badging` checked.
- **Not tested on Ian's physical phone** — touch feel, FPS with 145 animals,
  and UI at his exact aspect ratio are the open unknowns for v0.2.1.

## Honest roadmap / limits (not in v0.2)
NPC animation + sound, ADS button, territory overlay polygons, full
hurricane chain, checkpoints/roadblocks, physical heist crew NPCs, hostage
negotiation depth, vehicle customisation depth, character customisation
depth, prison/court depth, mayor/elections depth, news/radio depth,
festivals, investing, pool/darts/poker minigames, armoured-truck event,
underwater swimming, bespoke UI icon art, map filters.

## P0 playtest fixes (Ian played v0.1 on his Galaxy)
Ian's findings, verbatim themes: portrait launch, fall through map entering
buildings, UI too tiny, controls should mimic CoD Mobile, controller support
important, running should be an ability affecting stamina, prettier signs
than text (Florida businesses, comically fictional), everything with an
engine drivable with NPC drivers, pickpocketing, Fallout-4-style looting,
traffic lights and signs, I-4 homologue + I-4 Eyesore.

- **Landscape lock:** root cause found — `window/handheld/orientation=6`
  is Godot's *sensor* (any orientation), not landscape. Now `4`
  (sensor-landscape): hard landscape lock, both rotations, no portrait
  letterbox. Verified in APK manifest: screenOrientation=11 (userLandscape - landscape locked, both rotations).
- **Fall-through interiors:** root cause found — interior floor/wall
  colliders were placed at *local* coordinates in the global collider body,
  ignoring the interior's offset, so every enterable interior had visuals
  but no floor collision. Colliders now use world transforms. Regression
  autotest teleports into **34 interiors** (all businesses, motel room,
  house, warehouse, 3 hotels, chop shop, airboat shack), steps 40 physics
  frames each, asserts player stays on floor: **0 fails**. Plus fall
  failsafe: below-floor respawn at last safe ground with toast, teleport
  velocity zeroing.
- **Tiny text:** minimum label 24px, body ~30px at 720p base (scales up on
  2400x1080), buttons min 64px touch targets, text-size default large,
  compact centred start card, world labels capped + distance-faded (no more
  giant pink billboard letters).
- **CoD Mobile controls:** floating-feel joystick with sprint push + Sprint
  Lock toggle, right-drag look with sensitivity, ADS button (tap-toggle or
  hold, FOV zoom), crouch/slide (slide from sprint), prone, jump, melee,
  throwable, reload, weapon wheel, contextual interact pill, minimap
  top-left, toast/killfeed area, HUD scale/opacity/left-handed settings,
  gyroscope aim option, aim-assist slider, auto-sprint option.
- **Controller:** Xbox/PlayStation/generic pads, hot-plug toast + glyphs,
  left stick move/click-sprint, right stick look, LT ADS / RT fire, LB
  throw / RB melee, A jump, X interact/reload, B crouch/slide, Y weapon
  swap, d-pad phone/fish/wheel, Start pause, menu/phone focus navigation,
  lockpick/fishing/timing on pad, deadzone/sensitivity/invert-Y settings,
  rumble on fire/damage. **Physical controller not tested here** — mapping
  verified in code/autotest simulation only.
- **Sprint + stamina:** walk/jog/sprint tiers, FOV kick, head bob, weapon
  lowered while sprinting, slide from sprint. Stamina drains sprinting/
  wading/carrying, faster in heatwave/wet-season humidity, regen delay,
  exhausted state blocks sprint until 35% refill, food/drink restore, gym
  raises max stamina, stamina in save, tutorial toast teaches sprint.
  Autotest: drain/exhaustion/regen verified.
- **Signage:** designed sign boards (panel + arch + brand trim + procedural
  mascot icon: gator, leaf, pill, pawn balls, dice, burger, anchor, palm,
  plane, car, bed, shield, target, scissors, columns...), taglines, OPEN
  neon at night, hours plaques, window posters, striped awnings, pole signs.
  Renamed: Gator Gas & Go, Sunshine Rx, Lucky Pawn & Loan, Spin Cycle Suds,
  Daisy's Waffle Barn, Flats Hardware & Feed, Palmetto Arms & Ammo, Sunset
  Palms Motel. Extra Florida-parody storefronts (clearly fictional, no real
  trademarks): Dollar Admiral, Gator-ee's Travel Plaza, Cracker Shack,
  Flamingo Fresh Market, SwampTrac, 7 Palms, Gator Glaze Donuts, Smokey
  Palmetto BBQ, Checkered Gator Burgers, Palmetto Flats Tacos.
- **Everything with an engine drives:** golf carts, riding mower, forklift,
  tractor, bus, van, ambulance, fire truck, ice-cream truck, street
  sweeper, excavator, scooter, armoured truck, tow truck, helicopter
  (parked at police station, flyable via plane controls), plus all previous
  cars/motorcycles/boats/airboats/jetskis/plane. NPC traffic: lane traffic
  by district, golf carts, scooters weaving, delivery vans, bus, police
  patrol car, gang car, boats/jetskis/airboats on water, interstate trucks,
  brake + honk for player, distance caps. Carjack any of them.
- **Pickpocketing:** sneak behind peds/tourists, timing-needle minigame,
  loot cash/wallet/jewellery/phone, caught = heat/wanted/witnesses, plant
  product to frame rivals, plant $50 gift for reputation, stealth skill,
  fence jewellery/phones at pawn. Autotest: success + caught verified.
- **Fallout-style looting:** 82 searchable containers (dumpsters, crates,
  mailbox, vending, wrecked trunk, camp cache, gator nest, hollow log,
  sunken crate, tackle/ammo boxes, lost luggage, Eyesore cache, desk +
  locker in every business interior), quick-loot menu take one/all, locked
  containers lockpick by difficulty, searched state persists + respawns
  after days, loot tables by type, junk/scrap (cans, gears, screws, duct
  tape, batteries, circuits) with workshop breakdown + lure/lockpick
  crafting, inventory weight + backpack upgrade, witnessed-looting heat.
  Autotest: search/take-all/locked/weight-limit verified.
- **Traffic lights & signs:** 8 working intersections (red/yellow/green,
  WALK/DON'T WALK, crosswalks), stop/yield/speed/school-zone/gator-crossing/
  hurricane-evacuation/no-wake/street-name/welcome/no-parking signs,
  construction cones/barriers, parking meters, airstrip windsock. NPC
  traffic stops at reds, brakes/honks; player red-light/speeding tickets
  with fines + phone record, speedometer with limit. Hurricane = lights
  dark. Autotest: NPC movement, red-light ticket verified.
- **I-404 + The Eyesore:** fictional interstate homologue "I-404 Palmetto
  Expressway" elevated along the south edge — ramps, exit signs (Motel Row/
  Downtown/Marina/Airstrip-Isla Verde), toll gantry, rest stop, billboards
  ("Hurt in a swamp? Call Palmetto Law", "Gator World", "Florida OJ"),
  high-speed NPC traffic + state trooper, forever-construction cones.
  **The Palmetto Eyesore** (Majesty Tower, est. never): 9 unfinished
  concrete floors, crane, scaffolding, "COMING SOON since 2001" banner,
  climbable stair ramps to roof loot cache, Gary the conspiracy NPC, photo
  spot, secrets-page entry. Autotest: interstate traffic + Eyesore roof
  reachable verified.
