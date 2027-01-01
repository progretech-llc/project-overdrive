# OVERDRIVE

**Small machines. Massive battles.**

[Play for free](https://overdrive.progretech.com/play/) · [Install offline](https://overdrive.progretech.com/install/) · [Windows and Linux](https://overdrive.progretech.com/download/) · [Development journal](https://overdrive.progretech.com/development/)

![Vanguard and Bulwark meet in the miniature arena](site/art/arena.png)

Some games stay with you. Edwin Rodriguez created Overdrive out of appreciation for Power Quest and the miniature robot games of the handheld era.

The 0.2.0-alpha.2 combat alpha includes six articulated action figures, custom paint, a five-bout tournament and a workshop. Choose a chassis, study its signature move and try to earn a crown. The browser launcher offers three local save slots with import, export and recovery. You can play without an account. Press N to visit Riverbend. Walk toward the blue shop to change your figure, then meet Rin near the river. Enter interacts with a landmark or person. Low quality uses reduced figure geometry of 7680 to 8940 triangles per figure, loaded lazily only when Low is selected. Component swaps are planned.

## Run the game

Open `public-game/project.godot` with Godot 4.4.1 Standard and press F5. The project includes the robot definitions and generates all combat geometry locally. No cartridge or third-party game files are needed.

Use the arrow keys to move and jump. J and K strike, L guards, Shift dashes and U spends 50 energy on a special. B opens the workshop. Enter confirms and Escape pauses. See the [game guide](public-game/README.md) for gamepad controls.

## Build for the web and PC

Install Godot 4.4.1 and its matching export templates, Node.js with npm, Python 3.11 or newer and FFmpeg. The scripts run in Bash on Linux. Put the Godot executable on your PATH as `godot`. In a Python virtual environment, run

```sh
python3 -m pip install Pillow playwright
python3 -m playwright install chromium
./tools/public-export.sh --test
./tools/build-site.sh
python3 -m http.server --directory builds/website --bind 127.0.0.1 8080
```

Open [the local site](http://127.0.0.1:8080/). The build includes the captures from this release. To replace them with captures from your build, run `./tools/build-site.sh --capture`. See the [website guide](site/README.md) for the release manifest, offline checks and browser tests.

## Credits and licensing

The original Overdrive code and original project assets are available under [MIT](LICENSE) to the extent of the contributors’ rights. Third-party dependencies retain their own licenses. [Asset provenance](site/provenance.json) records the illustration process and dependencies. [Engine notices](site/art/GODOT-LICENSES.txt) accompany the native packages.

This is an unofficial fan project. It has no affiliation with Japan System Supply, Capcom, Sunsoft or Nintendo. The original game, names and trademarks belong to their respective owners. Read our [tribute to the original team](https://overdrive.progretech.com/credits/) or [contact ProgreTech](https://progretech.com/contact/).
