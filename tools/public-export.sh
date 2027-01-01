#!/usr/bin/env bash
# Export the independent public project from its own resource root.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
godot=( "$root/tools/godot" --headless --audio-driver Dummy --path "$root/public-game" )
out="$root/builds/public"

render_test() {
    local render_root status
    render_root="$(mktemp -d)"
    set +e
    timeout 15 xvfb-run -a -s "-screen 0 1280x1024x24" env LIBGL_ALWAYS_SOFTWARE=1 \
        OVERDRIVE_TEST=1 OD_TEST_ROOT="$render_root" \
        XDG_DATA_HOME="$render_root" XDG_CONFIG_HOME="$render_root" \
        XDG_CACHE_HOME="$render_root" HOME="$render_root" \
        "$root/tools/godot" --path "$root/public-game" --quit-after 120 >"$render_root/log" 2>&1
    status=$?
    set -e
    if [[ $status -ne 0 ]]; then
        cat "$render_root/log"
        rm -rf -- "$render_root"
        echo "Render smoke test exited with status $status." >&2
        return 1
    fi
    if grep -Eq 'SHADER ERROR|SCRIPT ERROR|Shader compilation failed' "$render_root/log"; then
        cat "$render_root/log"
        rm -rf -- "$render_root"
        echo "Render smoke test found shader or script error." >&2
        return 1
    fi
    set +e
    timeout 15 xvfb-run -a -s "-screen 0 1280x1024x24" env LIBGL_ALWAYS_SOFTWARE=1 \
        OVERDRIVE_TEST=1 OD_TEST_ROOT="$render_root" \
        XDG_DATA_HOME="$render_root" XDG_CONFIG_HOME="$render_root" \
        XDG_CACHE_HOME="$render_root" HOME="$render_root" \
        "$root/tools/godot" --path "$root/public-game" --script res://tests/render_moves.gd >"$render_root/log" 2>&1
    status=$?
    set -e
    if [[ $status -ne 0 ]]; then
        cat "$render_root/log"
        rm -rf -- "$render_root"
        echo "Render moves test exited with status $status." >&2
        return 1
    fi
    if grep -Eq 'SHADER ERROR|SCRIPT ERROR|Shader compilation failed' "$render_root/log"; then
        cat "$render_root/log"
        rm -rf -- "$render_root"
        echo "Render moves test found shader or script error." >&2
        return 1
    fi
    rm -rf -- "$render_root"
    echo "Render smoke test passed."
}

verify_packages() {
    local package asset
    for asset in "$out"/web/index.{html,js,pck,wasm,audio.worklet.js,audio.position.worklet.js} "$out/linux/Overdrive.x86_64" "$out/windows/Overdrive.exe"; do
        test -s "$asset" || { echo "Missing $asset" >&2; return 1; }
    done
    grep -q 'GODOT_THREADS_ENABLED = false' "$out/web/index.html"
    # An incomplete dependency export can still exit successfully. Check the
    # unencrypted Godot 4.4 pack directory, including the two embedded packs.
    for package in "$out/web/index.pck" "$out/linux/Overdrive.x86_64" "$out/windows/Overdrive.exe"; do
        for asset in arena.gdc effects.gdc enamel.gdc fighter.gdc hud.gdc rig.gdc stadium.gdc riverside.gdc figures/vanguard.json figures/bulwark.json figures/specter.json figures/helios.json figures/tempest.json figures/titan.json figures/vanguard_low.json figures/bulwark_low.json figures/specter_low.json figures/helios_low.json figures/tempest_low.json figures/titan_low.json roster.json; do
            LC_ALL=C grep -aqF "$asset" "$package" || { echo "Missing $asset in $package" >&2; return 1; }
        done
    done
    echo "Verified Overdrive Web, Linux and Windows packages."
}

case "${1:-}" in
    --verify) verify_packages; exit ;;
    --render-test) render_test; exit ;;
    --test|"") ;;
    *) echo "usage: tools/public-export.sh [--test|--verify|--render-test]" >&2; exit 2 ;;
esac
test_root="$(mktemp -d)"
trap 'rm -rf -- "$test_root"' EXIT
OVERDRIVE_TEST=1 OD_TEST_ROOT="$test_root" XDG_DATA_HOME="$test_root" \
    XDG_CONFIG_HOME="$test_root" XDG_CACHE_HOME="$test_root" \
    "${godot[@]}" --script res://tests/combat.gd
OVERDRIVE_TEST=1 OD_TEST_ROOT="$test_root" XDG_DATA_HOME="$test_root" \
    XDG_CONFIG_HOME="$test_root" XDG_CACHE_HOME="$test_root" \
    "${godot[@]}" --script res://tests/poses.gd
if [[ "${1:-}" == "--test" ]]; then exit 0; fi
if [[ "$(uname -s)" == "Linux" ]] && command -v xvfb-run >/dev/null 2>&1; then
    render_test
fi
mkdir -p "$out"/{web,linux,windows}
"${godot[@]}" --import
"${godot[@]}" --export-release Web "$out/web/index.html"
"${godot[@]}" --export-release Linux "$out/linux/Overdrive.x86_64"
"${godot[@]}" --export-release Windows "$out/windows/Overdrive.exe"
chmod +x "$out/linux/Overdrive.x86_64"
verify_packages
