#!/usr/bin/env bash
# Export the independent public project from its own resource root.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
godot=( "$root/tools/godot" --headless --audio-driver Dummy --path "$root/public-game" )
out="$root/builds/public"

verify_packages() {
    local package asset
    for asset in "$out"/web/index.{html,js,pck,wasm,audio.worklet.js,audio.position.worklet.js} "$out/linux/Overdrive.x86_64" "$out/windows/Overdrive.exe"; do
        test -s "$asset" || { echo "Missing $asset" >&2; return 1; }
    done
    grep -q 'GODOT_THREADS_ENABLED = false' "$out/web/index.html"
    # An incomplete dependency export can still exit successfully. Check the
    # unencrypted Godot 4.4 pack directory, including the two embedded packs.
    for package in "$out/web/index.pck" "$out/linux/Overdrive.x86_64" "$out/windows/Overdrive.exe"; do
        for asset in arena.gdc effects.gdc enamel.gdc fighter.gdc hud.gdc rig.gdc stadium.gdc riverside.gdc figures/vanguard.json figures/bulwark.json roster.json; do
            LC_ALL=C grep -aqF "$asset" "$package" || { echo "Missing $asset in $package" >&2; return 1; }
        done
    done
    echo "Verified Overdrive Web, Linux and Windows packages."
}

case "${1:-}" in
    --verify) verify_packages; exit ;;
    --test|"") ;;
    *) echo "usage: tools/public-export.sh [--test|--verify]" >&2; exit 2 ;;
esac
test_root="$(mktemp -d)"
trap 'rm -rf -- "$test_root"' EXIT
OVERDRIVE_TEST=1 OD_TEST_ROOT="$test_root" XDG_DATA_HOME="$test_root" \
    XDG_CONFIG_HOME="$test_root" XDG_CACHE_HOME="$test_root" \
    "${godot[@]}" --script res://tests/combat.gd
if [[ "${1:-}" == "--test" ]]; then exit 0; fi
mkdir -p "$out"/{web,linux,windows}
"${godot[@]}" --import
"${godot[@]}" --export-release Web "$out/web/index.html"
"${godot[@]}" --export-release Linux "$out/linux/Overdrive.x86_64"
"${godot[@]}" --export-release Windows "$out/windows/Overdrive.exe"
chmod +x "$out/linux/Overdrive.x86_64"
verify_packages
