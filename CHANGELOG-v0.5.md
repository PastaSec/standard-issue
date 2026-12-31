# Standard Issue v0.5 — audio pass

Version 0.5 adds a complete soundscape and a mixer you can actually reach from the
pause menu. There are no audio files in the repository: all 34 sounds are synthesised
into `AudioStreamWAV` buffers during load, from oscillators and filtered noise. That
keeps the APK small, keeps the project licence-clean, and means the whole bank costs
about 0.45 s of CPU once at startup.

## The mixer

Three buses sit under Master, so the mix can be balanced rather than just turned down:

| Bus | Carries | Default |
| --- | --- | --- |
| SFX | weapons, reloads, footsteps, jumps, impacts, engines, sirens, thunder | 85% |
| UI | menu clicks, phone open/close, errors, tick, cash and progress chimes | 85% |
| Ambient | birds, crickets, swamp frogs, rain bed | 60% |

Phone > Settings > AUDIO gives Master, Sound effects and Ambience steppers in 10%
increments, a Mute all toggle, and a test button that fires a gunshot, a pickup and a
click so you can set the level without leaving the menu. Values persist in the HUD
layout JSON alongside the existing HUD settings, and are also stored in the save file's
`ui_settings`, so they survive a reinstall of the app data only if you keep the save.

## The sound bank

34 streams, 16-bit mono, 22.05 kHz for effects and 11.025 kHz for the long ambience
beds (halves the memory and generation cost; the content is noise and chirps, so the
lower rate is inaudible).

| Group | Sounds |
| --- | --- |
| Weapons | pistol, rifle, shotgun, dry fire, reload (three-stage), melee whoosh, taser zap, throw, impact |
| Movement | grass step, hard-surface step, water step, jump |
| Interface | click, back, open, close, error, tick |
| Progress | cash, pickup, success, fail, level-up, alarm |
| World | door, splash, thunder, engine loop, siren loop |
| Ambience | birds (day), crickets (night), swamp frogs, rain |

## Where they fire

Weapons route through one mapping function (`_weapon_sound_key`), so every gun in
`WEAPON_DEFS` — including fists, bat, wrench, taser and smoke grenade — resolves to a
real sound. A suppressor drops the shot by 7 dB. Empty magazines click, low-condition
jams throw an error tone.

Footsteps are distance-based rather than timer-based, so they track actual speed
instead of frame rate, and they pick a surface from the world: grass in town, hard
surface in interiors and on the island, water in the swamp and shallows. Sneaking and
prone drop the level by 8 dB, sprinting raises it. Volume and pitch jitter slightly per
step so repeated steps do not machine-gun.

Ambience switches with time of day and location: birds by day, crickets at night, frogs
in the swamp. Rain and thunderstorms layer a rain bed, and a thunderclap lands every
7–18 s during a storm. Boarding any vehicle starts the engine loop, whose pitch tracks
speed; the police siren fades in by distance to the nearest cruiser and only while you
are wanted.

Menu clicks are attached in the two button factories (`_btn`, `_circle_btn`), which
covers the HUD, phone, menus and pause screen at once.

## Verification

The sandbox has no audio device, so verification is by measurement rather than by ear.
`-- --dumpaudio` writes every stream to `user://audio` as a WAV, and
`tools/analyze_audio.py` checks each one for silence, clipping, DC offset, duration and
spectral centroid:

```
All 34 sounds: audible, unclipped, no DC offset.
```

DC offset was a real bug found this way: sawtooth and square bursts that start
mid-cycle left a constant offset that wasted headroom and would have thumped on a
phone speaker. `_norm()` now removes the mean and re-measures the peak around it.

`AUTOTEST_AUDIO_OK` is part of the autotest suite. It asserts the buses exist, that
mute and volume actually reach `AudioServer` (0.5 linear lands at -6.0 dB), that every
weapon name maps to a stream that exists, that all 28 required keys are present, and
that a one-shot reaches a pool player.

## Cost

| Metric | Value |
| --- | --- |
| Sounds generated | 34 |
| Generation time | ~0.45 s, deferred one frame after the start screen paints |
| One-shot voices | 10, round-robin |
| Dedicated loops | 4 (ambience, weather, engine, siren) |
| Added APK size | 0 (no assets) |

The bank is built after the title screen is already visible, so launch still feels
instant; the cost lands while you are reading the title.

## Files

`scripts/main.gd` gains a `v0.5 PROCEDURAL AUDIO` section at the end: synthesis
helpers (`_abuf`, `_tone`, `_noise`, `_norm`, `_fade_edges`, `_wav`), the bank builder,
bus/mixer setup, the runtime mixer (`_audio_tick`, `_play_footstep`) and the audio
autotest. Hooks into existing systems are one or two lines each.
