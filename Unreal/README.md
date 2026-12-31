# Unreal Engine 5.9 port

This is a separate C++ Unreal project alongside the original Godot project at the repository root. The Godot version remains preserved as a fallback.

## Current slice

The first-person motel-shift prototype builds a procedural room and workstations around a compact management loop: plant and water, wait for growth, harvest, dry and package, accept a phone order, then deliver for cash and reputation. Progress is shown on a touch-friendly HUD.

Keyboard controls: **E** interact, **Q** accept a phone order, and **Esc** pause or resume. On-screen controls provide the same core actions for touch devices. The Settings panel includes an SFX-volume slider. Action tones are synthesized at runtime and respond to that slider; ambient music and a full environmental soundscape are not part of this slice yet.

## Open and build

Open `StandardIssueUE/StandardIssueUE.uproject` with Unreal Engine 5.9. For Android packaging, configure the Android SDK, NDK, and JDK through Unreal Turnkey or the Android SDK settings for the local machine. Do not commit machine-specific SDK/JDK paths.

## Repository hygiene

The project source, configuration, maps, and content assets are tracked here. Unreal-generated `Binaries`, `DerivedDataCache`, `Intermediate`, `Saved`, and `Build` folders are ignored. APK/AAB outputs are build artifacts and are not committed.
