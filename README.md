# Congkak Nusantara (Godot 4.3)

Mobile-portrait Congkak with five Malaysian state themes, BM/EN UI, minimax AI, story mode and pass-and-play.
The main menu hosts a live demo board that plays itself while cycling the state themes.

- Run: `godot --path .`
- Rules/AI tests: `godot --headless -s tests/test_logic.gd`
- Screenshots (needs xvfb): `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 540x960 res://tests/shoot.tscn -- /tmp/shots`
- Full-match smoke test: `xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/playthrough.tscn`

Fonts: Cinzel and Plus Jakarta Sans (SIL OFL, from Google Fonts).

## Rules modes
- **Traditional** (default): simultaneous opening (both players sow at once; whoever stops first plays first),
  multi-round match (max 7) where each rumah refills whole 7-seed houses and unfilled houses are burnt (hangus)
  and skipped; you lose if you cannot fill a single house.
- **Quick**: one round, alternating turns.

## Exporting (Android / iOS / Web)
Presets live in `export_presets.cfg`. You need Godot 4.3 plus its export templates (Editor > Manage Export Templates).
- **Android**: install JDK 17 + Android SDK, point Godot at them (Editor Settings > Export > Android), then
  `godot --headless --export-debug Android build/android/congkak-nusantara.apk`.
  For release, create a keystore and fill the preset's release keystore fields. Change `package/unique_name`.
- **iOS**: macOS + Xcode only. Set `application/app_store_team_id`, bundle id and signing identities in the preset,
  then export from the editor (produces an Xcode project/IPA).
- **Web**: `godot --headless --export-release Web build/web/index.html`, then serve `build/web` over HTTP.
