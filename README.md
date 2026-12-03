# Congkak Nusantara (Godot 4.3)

Mobile-portrait Congkak with five Malaysian state themes, BM/EN UI, minimax AI, story mode and pass-and-play.
The main menu hosts a live demo board that plays itself while cycling the state themes.

- Run: `godot --path .`
- Rules/AI tests: `godot --headless -s tests/test_logic.gd`
- Screenshots (needs xvfb): `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 540x960 res://tests/shoot.tscn -- /tmp/shots`
- Full-match smoke test: `xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/playthrough.tscn`

Fonts: Cinzel and Plus Jakarta Sans (SIL OFL, from Google Fonts).
