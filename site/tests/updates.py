"""Exercise a staged shell upgrade, including a rejected asset and a running session."""
from browser import serve, sync_playwright, watch, wait, battle, press, WEB
import json

with serve(False) as base,sync_playwright() as pw:
    c=pw.chromium.launch(args=['--enable-unsafe-swiftshader'])
    try:
        p=c.new_page(viewport=dict(width=680,height=435))
        watch(p)
        p.goto(base+'/play/')
        battle(p)
        press(p,'b')
        battle(p,'select',6000)
        press(p,'ArrowRight')
        press(p,'Enter')
        battle(p,'battle',6000)
        press(p,'p')
        battle(p,'paused',6000)
        wait(p,"document.querySelector('#slots').textContent.includes('BULWARK')")
        p.evaluate("async()=>{await (await import('/assets/offline.js')).download()}")
        original=json.loads((WEB/'release.json').read_bytes())
        next_release={**original,'revision':original['revision']+'-test'}
        p.route('**/release.json',lambda r:r.fulfill(json=next_release))
        p.evaluate("window.dispatchEvent(new Event('online'))")
        p.locator('#newBuild').wait_for()
        p.route('**/index.pck',lambda r:r.fulfill(body=b'broken'),times=1)
        status=p.evaluate("""async()=>{
          const lib=await import('/assets/offline.js');
          let reason;
          try{await lib.download()}catch(e){reason=e.message}
          return {...await lib.inspect(),reason};
        }""")
        assert status['ready'] and status['revision']==original['revision'] and 'Integrity' in status['reason'],status
        p.unroute('**/index.pck')
        status=p.evaluate("""async()=>{
          const off=await import('/assets/offline.js');
          await off.download();return off.inspect()
        }""")
        assert status['revision']==next_release['revision']
        battle(p,'paused')
        press(p,'p')
        battle(p)
        p.evaluate("async()=>{await (await import('/assets/offline.js')).remove()}")
        assert p.evaluate("async()=>(await (await import('/assets/saves.js')).load(1)).bot")== 'bulwark'
        print("Passed update notification, damaged update rejection, retained cache, promotion, active game and save after removal.")
    finally:c.close()
