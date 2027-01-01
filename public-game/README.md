# Project Overdrive combat alpha

Figure RPG alpha · 0.2.0-alpha.2 · Godot 4.4.1 · GL Compatibility · 1280 × 720

`public-game/` is a self-contained Godot resource root. The game opens directly in a 75-second duel against the first remaining CPU rival. Win five bouts with one chassis to earn a crown. A knockout ends the bout immediately. If the clock expires, the higher health total wins. A loss or draw offers a rematch. The Workshop changes the bot and paint. Applying a different chassis starts a fresh circuit and keeps total wins and crowns.

## Play

Press N for Riverbend. Enter leaves the bedroom and activates the nearby location. Visit the blue shop to customize your figure or meet Rin to start a duel. The browser stores location separately from the transferable combat save.

| Action             | Keyboard              | Standard gamepad           |
| ------------------ | --------------------- | -------------------------- |
| Move               | Left / Right or A / D | D-pad or left stick        |
| Jump               | Up, W or Space        | Up or A                    |
| Crouch             | Down or S             | Down                       |
| Jab / heavy        | J / K                 | X / Y                      |
| Guard / dash       | L / Shift             | LB / RB                    |
| Special            | U                     | B                          |
| Confirm            | Enter or J            | A or X                     |
| Pause / back       | Esc or P              | Start                      |
| Workshop / credits | B / C, or pause menu  | Pause menu                 |
| Mute               | M on desktop          | Web launcher audio control |

Use Up and Down to select a menu row, then Left and Right in the Workshop to cycle options. A special spends 50 energy, shown by the center mark in each energy bar. Landing or absorbing hits and time in battle restore energy.

## Build and verify

Run these from the parent project directory. The existing Godot wrapper uses the local 4.4.1 engine and matching `web_nothreads_release.zip`, `linux_release.x86_64` and `windows_release_x86_64.exe` export templates. A system Godot install can supply the same version and templates.

```sh
./tools/godot --path public-game
./tools/public-export.sh --test
./tools/public-export.sh --render-test
./tools/public-export.sh
./tools/public-export.sh --verify
```

The test run isolates its native save in a temporary data directory. It runs `tests/combat.gd` (movement, guard, all six specials, one hit per activation, knockout, timeout, AI, tournament progress, workshop changes, credits, rematch and a save round trip) and `tests/poses.gd` (pose, guard, jump, landing, victory, calm mode, and live Low/High quality switches). Both must pass before `--test` exits. The standard build runs both tests before exporting. The export verifies runtime resource names in each package, including all six standard figure JSON files and all six `*_low.json` files. Outputs are `builds/public/web/index.html` and its adjacent files, `builds/public/linux/Overdrive.x86_64` and `builds/public/windows/Overdrive.exe`. Desktop builds embed their resource packs. The web export uses a single-threaded WebGL 2 runtime. Serve the web directory over HTTP with the WASM MIME type or load `index.js` from a custom shell.

`./tools/public-export.sh --render-test` runs a real-renderer smoke test: non-headless Godot under `xvfb-run` with software OpenGL (`LIBGL_ALWAYS_SOFTWARE=1`) and a disposable profile. It first runs the normal interactive duel (`--quit-after 120`), then `tests/render_moves.gd`, which exercises every fighter's jab, heavy, and special, guarded and unguarded hits, and calm plus Low/High/Ultra HUD modes. It fails on nonzero exit or any `SHADER ERROR`, `SCRIPT ERROR`, or `Shader compilation failed` log line (VSync warnings are ignored). The full build runs it before exporting when `xvfb-run` is available on Linux.

## Figure LOD

`rig.gd` keeps the 16-joint skeleton and uses high-detail meshes at quality 1, 2, and 3. Quality 0 (Low) uses separate `*_low.json` meshes built from the same `tools/figures/sculpt.py` loft/orb generator with reduced radial segments (7680–8940 triangles per figure, versus 12800–14884 for high detail). The rig builds only the initially selected family and caches the other family only on a real quality change, then switches `parts` to the active 16 without rebuilding geometry or dropping the skeleton transform.

To rebuild figure data: run `python3 tools/figures/sculpt.py`, then re-extract and rebuild artist files:

```sh
./tools/godot --headless --audio-driver Dummy --path public-game --script "$PWD/site/extract.gd" -- "$PWD/site/build/models"
.toolchain/blender/bin/python tools/figures/bake.py
```

Delete any generated `assets/figures/Workshop.blend1` backup after `bake.py`.

## Runtime

`arena.gd` advances the fight at 60 physics ticks per second. `fighter.gd` implements windup, contact, recovery, stun, guard and energy. `roster.json` supplies the six frames and their tuning. `rig.gd`, `stadium.gd` and `enamel.gd` construct and pose original 3D geometry. `hud.gd` draws the interface, credits and impact effects. `effects.gd` synthesizes short mechanical sounds. No game server, external asset downloads or music are required.

Native progress is stored as JSON in `user://overdrive-1.json`. Web storage belongs to the launcher. Before starting the engine, provide `window.overdriveSlot` (1–3), `overdriveBot` (lowercase ID), `overdrivePaint` (hex color), and `overdriveSave` (serialized JSON or an empty string). The game reads `overdriveMuted` and the integer `overdriveInput` mask each physics tick. The mask combines left 1, right 2, jump 4, crouch 8, jab 16, heavy 32, guard 64, dash 128, special 256, confirm 512 and pause 1024. Release buttons by clearing their bits.

On transition the game writes `window.overdriveState` as `battle`, `paused`, `select`, `credits` or `result`. On workshop confirmation and bout completion it calls `window.overdriveCommit(serializedJson)`. The zero-based `round` selects the next rival in roster order, skipping the player.

```json
{
  "version": 1,
  "slot": 1,
  "bot": "vanguard",
  "paint": "#2966ec",
  "wins": 0,
  "round": 0,
  "crowns": 0
}
```

Open Credits from the pause menu for the unofficial fan project disclaimer and contact information.
