# Business Empire

A 3D single-player idle business tycoon for Android, built with Godot 4.

## Playable systems in this build
- Avatarless 3D city exploration with orbit, pan, zoom and district fast travel.
- Seven city districts with unlock costs and progression.
- Nine purchasable businesses.
- Idle income and operating expenses.
- Business upgrades and employee hiring.
- Manager automation bonus.
- USD/EUR display currency.
- Offline earnings with an eight-hour cap.
- Share-based fictional investment portfolio and dividends.
- Missions and cash rewards.
- Automatic local save with a backup copy.

## Controls
- Touch drag: orbit camera.
- Mouse right-drag: orbit camera.
- Mouse wheel / on-screen +/-: zoom.
- WASD / arrow keys: pan camera target.
- Districts tab: quick travel.
- Tap/click a building: select its business.
- On-screen directional controls: pan camera.

## Run
Open the repository root in Godot 4.4.1 or later and run `res://scenes/main.tscn`.

## Validation
GitHub Actions runs project import, startup smoke tests and economy regression tests.

## Notes
USD and EUR are fictional in-game accounting units. No real money, withdrawals, trading,
bank integration or real-world financial advice is involved. The game is offline and
single-player; saves are local to the device.

The current city is a procedural prototype made from primitive 3D meshes. A final
commercial release still requires authored 3D art, audio, localization review,
device testing and Android export/signing.
