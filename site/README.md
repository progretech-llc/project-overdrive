# Overdrive web distribution

Run `./tools/build-site.sh` at the repository root. Godot exports a single-threaded WebGL 2 game and two desktop executables. The site generator uses the committed public captures by default. Pass `--capture` to record a new silent clip and stills from real browser play with Playwright and FFmpeg.

Serve only `builds/website/` over HTTPS, or loopback HTTP for development. Use `application/wasm` for WASM, JavaScript MIME types for scripts and `application/octet-stream` for the game pack. Serve the service worker from the site root. Cache versioned game files as immutable and revalidate HTML, assets, the service worker and `release.json`. Keep previous game versions accessible to open sessions. This export needs no shared memory or cross-origin isolation.

## What to edit

- `story.txt` holds the signed story. Separate paragraphs with an empty line.
- `release.json` contains the public channel, date, version, features, issues, plans and history. Copy the previous entry’s title, notes, version and date into history when publishing a new game version. Each game build gets a unique version.
- `../public-game/roster.json` drives both the workshop and garage. `extract.gd` reads the game rigs, exports their meshes and poses and derives paint masks by comparing black and white finishes.
- `build.py` emits the pages, metadata, local fonts and Three.js, icons, SHA-256 checksums and offline asset list. The script replaces its own output directory each run.
- `src/launcher.js` supplies the Godot bridge. `src/saves.js` stores the current and previous snapshots in one IndexedDB transaction per slot. JSON backups include the format and an accidental-corruption check.
- `src/offline.js` verifies each decoded response. An atomic cache entry selects a complete release. Downloading offline files and installing a home-screen icon are separate operations. Offline mode includes the game, landing page and garage. Streaming the showcase and downloading desktop archives need a connection.

## Tests

Use `python3 site/tests/saves.py` to check migration, recovery and malformed saves. `python3 site/tests/browser.py --local` serves a temporary build on loopback, runs gameplay in Chrome or Chromium, interrupts a download, damages and repairs cached files and restarts offline. Specify `--compat firefox`, `--compat webkit`, `--compat edge` or `--compat touch` for additional browser tests. The touch test uses Chrome and emulates a phone. The optional standalone test requires a graphical Chrome session and tests the published site in a disposable profile.

Run `python3 site/tests/updates.py` against the built local site to exercise a website-only update, a rejected game file and slot survival after cache removal. The additional `site/tests/gamepad.py` check uses a simulated standard controller on the public launcher and plays in slot two of an isolated profile. For the installed PWA use `python3 site/tests/standalone.py` in a graphical Chrome session or under Xvfb. The launcher uses the manifest’s standalone mode. Chrome can remember a user preference for opening installed sites in a tab. Choose Open in window for a separate app window.

### Action figure sources

Regenerate the segmented surfaces with `python3 tools/figures/sculpt.py` from the repository root. Use the Godot extraction step in tools/build-site.sh to sample the actual game poses into site/build/models. Run tools/figures/bake.py with Python and bpy 4.5.4 for editable Blender and glTF copies. The game consumes the compact segmented surfaces directly. Material and pose changes belong in public-game. Rebuild both targets after edits.
