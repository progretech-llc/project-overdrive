"""Regression: real-browser battle, quality, bedroom, town walk, shop and Rin."""
import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from browser import REPORTS, battle, press, serve, wait, watch
from playwright.sync_api import sync_playwright


def focus_game(p):
    p.evaluate("document.querySelector('#game').focus()")


def read_trail(p):
    raw = p.evaluate("localStorage.getItem('od-map-1')")
    if not raw:
        raw = p.evaluate("window.overdriveTrail")
    try:
        data = json.loads(raw)
    except Exception:
        return None
    if isinstance(data, list) and len(data) == 2:
        return (float(data[0]), float(data[1]))
    return None


def hold(p, key, ms):
    focus_game(p)
    p.keyboard.down(key)
    p.wait_for_timeout(ms)
    p.keyboard.up(key)
    p.wait_for_timeout(500)


def move_until(p, key, predicate, ms, max_iters):
    for _ in range(max_iters):
        hold(p, key, ms)
        pos = read_trail(p)
        if pos is not None and predicate(pos):
            return pos
    raise AssertionError(f"did not reach target with {key}")


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument('--public', action='store_true')
    opts = cli.parse_args()
    with tempfile.TemporaryDirectory() as td, serve(opts.public) as base, sync_playwright() as pw:
        REPORTS.mkdir(parents=True, exist_ok=True)
        context = pw.chromium.launch_persistent_context(
            Path(td) / 'profile',
            env={**os.environ, 'TMPDIR': '/tmp'},
            channel='chrome' if Path('/usr/bin/google-chrome').exists() else None,
            args=['--enable-unsafe-swiftshader', '--disable-dev-shm-usage'],
            viewport=dict(width=1440, height=900),
            headless=True,
        )
        try:
            p = context.pages[0] if context.pages else context.new_page()
            watch(p)
            p.goto(base + '/play/?slot=1')
            battle(p)
            print('Battle opened', flush=True)

            p.select_option('#quality', '0')
            p.wait_for_timeout(600)
            assert p.evaluate('window.overdriveQuality') == 0
            assert p.evaluate("localStorage.getItem('od-quality')") == '0'
            assert p.evaluate('window.overdriveState') == 'battle'
            p.select_option('#quality', '2')
            p.wait_for_timeout(600)
            assert p.evaluate('window.overdriveQuality') == 2
            assert p.evaluate("localStorage.getItem('od-quality')") == '2'
            assert p.evaluate('window.overdriveState') == 'battle'
            p.screenshot(path=REPORTS / 'neighborhood-quality.png')
            print('Quality Low and High passed', flush=True)

            focus_game(p)
            press(p, 'n')
            wait(p, "window.overdriveState==='room'")
            p.screenshot(path=REPORTS / 'neighborhood-bedroom.png')
            print('Bedroom opened with N', flush=True)

            focus_game(p)
            press(p, 'Enter')
            wait(p, "window.overdriveState==='district'")
            p.screenshot(path=REPORTS / 'neighborhood-town.png')
            print('Left bedroom with Enter', flush=True)

            move_until(p, 'ArrowRight', lambda pos: pos[0] >= -1.2, 250, 8)
            move_until(p, 'ArrowUp', lambda pos: pos[1] <= -1.0, 200, 6)
            focus_game(p)
            press(p, 'Enter')
            wait(p, "window.overdriveState==='select'")
            p.screenshot(path=REPORTS / 'neighborhood-shop.png')
            print('Walked to model shop and opened it', flush=True)

            focus_game(p)
            press(p, 'Escape')
            wait(p, "window.overdriveState==='district'")
            saved = read_trail(p)
            assert saved is not None
            print('Returned from shop', saved, flush=True)

            p.reload()
            battle(p)
            focus_game(p)
            press(p, 'n')
            wait(p, "window.overdriveState==='district'")
            restored = read_trail(p)
            assert restored is not None
            assert abs(restored[0] - saved[0]) < 0.35 and abs(restored[1] - saved[1]) < 0.35, (saved, restored)
            print('Position persisted on reload', restored, flush=True)

            move_until(p, 'ArrowRight', lambda pos: pos[0] >= 2.6, 200, 8)
            move_until(p, 'ArrowDown', lambda pos: pos[1] >= 0.3, 150, 8)
            focus_game(p)
            press(p, 'Enter')
            wait(p, "window.overdriveState==='talk'")
            p.screenshot(path=REPORTS / 'neighborhood-rin.png')
            focus_game(p)
            press(p, 'Enter')
            battle(p)
            p.screenshot(path=REPORTS / 'neighborhood-battle.png')
            print('Rin challenge accepted and battle started', flush=True)
        finally:
            context.close()


if __name__ == '__main__':
    main()
    print('Neighborhood regression passed')
