# Business Empire

A 3D single-player idle business tycoon for Android, built with Godot 4.

## Phase 1 — City foundation
- Avatarless free camera with orbit, pan movement and zoom.
- Quick travel between commercial districts.
- Procedurally generated 3D prototype city.
- Initial mobile-friendly HUD.
- Headless project validation in GitHub Actions.

## Development
Open this repository's root folder in Godot 4.4.1 or later (Godot 4.x).
The main scene is `res://scenes/main.tscn`.

## Controls
- Drag on touch screen: orbit camera.
- Mouse wheel / on-screen +/-: zoom.
- WASD or arrow keys: move camera target.
- District buttons: quick travel.
- On-screen directional controls: move camera target.

## Scope
This is the foundation prototype. Economy, businesses, employees, offline earnings,
save migration, missions and the full district progression system are planned for
subsequent milestones.

## Build validation
GitHub Actions downloads the pinned Godot 4.4.1 Linux headless editor and runs
project import plus a short headless startup smoke test.
