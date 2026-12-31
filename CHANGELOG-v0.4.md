# Standard Issue v0.4 - mobile performance pass

Scope: one focused change to how the world is submitted to the GPU, plus the
build plumbing needed to produce a signed test APK. No gameplay, balance or
content changes. Every existing system autotest still passes.

## Why

The town is generated procedurally out of about 27,700 individual
`MeshInstance3D` nodes. Vertices were never the problem (1.42M is fine for a
phone); draw calls were. Measured at the downtown start position before this
change: **4,649 draw calls/frame, 6,350 rendered objects, 33,491 scene nodes**.
That is the profile of a scene that runs at single-digit FPS on a mid-range
Android device no matter how simple the shaders are.

## What changed

**Static geometry batching (`_batch_static_geometry`).**

- Every static builder registers its container with `_mark_static()`:
  `World`, `Businesses`, `PalmettoSwamp`, `ParodyStorefronts`, and every
  interior room shell.
- After the world is fully built, those containers are walked and their leaf
  meshes are merged into one `ArrayMesh` per **material + spatial chunk +
  shadow flag**. Vertices are transformed into world space in bulk
  (`Transform3D * PackedVector3Array`), normals by an orthonormalised basis.
- Chunking keeps frustum culling useful: 96 m cells outdoors, 24 m cells for
  interiors (rooms sit 80 m apart along +X, so each room stays its own cell).
- Anything that moves or is toggled at runtime is excluded by instance id:
  pots and plant meshes, crafting animation props, stock shelves, equipment
  models, greenhouse/solar, NPCs, customers, cops, animals, stealables,
  race buoys, clouds, fireflies, the player rig, viewmodel, marker, bobber
  and flood plane.

**Result at the same camera position:** 4,649 -> 1,671 draw calls/frame
(-64%), 6,350 -> 3,372 rendered objects, 33,491 -> 15,729 scene nodes.
With all dynamic objects hidden, static geometry alone now costs 812 draw
calls, down from the full 4,649.

21,131 static meshes collapse into 4,027 chunk meshes. The merge costs about
1.0 s once at startup (desktop, ARM64) and frees the originals as it goes.

## Build

- `version/name` 0.3.3 -> 0.4, `version/code` 8 -> 9, so it installs over the
  previous build.
- Export templates, Android SDK (build-tools 36.1.0, platform android-36,
  platform-tools, cmdline-tools) and the JDK are documented in the README.
- APK is signed with a self-signed release keystore and zipaligned.

## Launcher icon

New app icon: a gold badge shield with a gator head, palmetto fronds and sunset
stripes on deep teal, replacing the procedural one. Ships as `icon.png` (legacy)
plus 432x432 `icon_background.png` / `icon_foreground.png` adaptive layers and a
white `icon_monochrome.png` for themed icons. `tools/make_icon.py` is kept as
the procedural fallback and now resolves paths from its own location instead of
a hard-coded home directory.

## Verification

- `--check-only` parse check: clean.
- Full `--autotest` suite: `AUTOTEST_OK` plus every subsystem marker
  (`AUTOTEST_WILDLIFE_OK`, `AUTOTEST_INTERIORS` 34/34, `AUTOTEST_EQUIPMENT_OK`,
  `AUTOTEST_CRAFTFAMILIES_OK`, HUD, save roundtrip, animal collision).
- Screenshot regression at the start screen, downtown and HUD town views:
  1-2% of pixels differ from the pre-batch build, which is the expected
  variance from randomised tree/prop placement, not missing geometry.

## Still on the roadmap

1,671 draw calls is much better but not free. The remaining cost is mostly
dynamic: character and animal bodies are still 5-8 separate meshes each.
Merging each NPC/animal body into per-material meshes is the next win
(estimated -300 to -400 draw calls).
