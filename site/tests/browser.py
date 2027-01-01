"""Run against a fresh localhost server or the released HTTPS origin, with disposable profiles."""
import argparse, contextlib, json, os, tempfile, time
from pathlib import Path
from threading import Thread
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from functools import partial
from playwright.sync_api import sync_playwright

ROOT=Path(__file__).resolve().parents[2]
WEB=ROOT/'builds/website'
REPORTS=ROOT/'reports/public'
class Local(SimpleHTTPRequestHandler):
    def log_message(self,*args): pass

@contextlib.contextmanager
def serve(public):
    if public:
        yield 'https://overdrive.progretech.com'
        return
    with ThreadingHTTPServer(('127.0.0.1',0),partial(Local,directory=WEB)) as server:
        Thread(target=server.serve_forever,daemon=True).start()
        try:yield 'http://127.0.0.1:'+str(server.server_port)
        finally:server.shutdown()

def watch(p):
    p.on('pageerror',lambda e:print('page error',str(e)[:160],flush=True))
    p.on('console',lambda m:print('console',m.text[:170],flush=True) if m.type=='error' else None)
    p.set_default_timeout(20000)
    p.set_default_navigation_timeout(60000)

def wait(p,js,arg=None,timeout=20000):
    # Playwright's built-in predicate helper uses eval, disallowed by the live origin.
    stop=time.monotonic()+timeout/1000
    while time.monotonic()<stop:
        if p.evaluate(js,arg):return
        p.wait_for_timeout(160)
    raise TimeoutError(js)

def battle(p,state='battle',timeout=90000):
    wait(p,"want=>window.overdriveState===want||!document.querySelector('#retry').hidden",arg=state,timeout=timeout)
    assert p.evaluate('window.overdriveState')==state,p.locator('#loading').inner_text()
    wait(p,"document.querySelector('#load').hidden",timeout=5000)
    assert p.evaluate('''()=>{
        const c=document.querySelector('#game'),r=c.getBoundingClientRect(),screen=c.parentElement.getBoundingClientRect();
        return Math.abs(r.width-screen.width)<2 && Math.abs(r.height-screen.height)<2 && Math.abs(r.width/r.height-c.width/c.height)<.015;
    }'''), 'Game canvas does not fit the available screen'
    print('Game',state,flush=True)

def press(p,key):
    p.keyboard.press(key,delay=230)
    p.wait_for_timeout(250)

def landing(p,base,folder):
    requested=[]
    p.on('request',lambda r:requested.append(r.url))
    p.goto(base+'/')
    if p.locator('#skip').is_visible():p.click('#skip')
    wait(p,"document.querySelector('#intro').hidden")
    p.evaluate('document.fonts.ready')
    p.wait_for_timeout(420)
    p.screenshot(path=folder/'desktop.png')
    assert not any(u.endswith(('.wasm','.pck','.mp4')) for u in requested)
    for w,h in [(320,568),(390,844),(768,1024),(844,390),(1366,768)]:
        p.set_viewport_size(dict(width=w,height=h))
        p.wait_for_timeout(170)
        assert p.evaluate("document.documentElement.scrollWidth<=innerWidth && [...document.querySelectorAll('.hero .button')].every(b=>b.getBoundingClientRect().bottom<=innerHeight)"),(w,h)
        if w==390:p.screenshot(path=folder/'mobile.png')
    p.reload()
    assert p.locator('#intro').is_hidden()
    p.click('#watch')
    wait(p,"document.querySelector('video').readyState>1",timeout=30000)
    p.click('dialog button.close')
    p.click('[data-still=battle]')
    wait(p,"document.querySelector('dialog img').naturalWidth>0")
    p.keyboard.press('Escape')
    p.goto(base+'/robots/')
    p.locator('#turntable.loaded').wait_for()
    p.wait_for_timeout(850)
    p.locator('.kit').screenshot(path=folder/'garage.png')
    count=p.locator('[data-model]').count()
    for i in range(count):
        p.click('[data-model="'+str(i)+'"]')
        assert p.locator('#botName').inner_text().lower() in p.locator('#pick').get_attribute('href')
    for i in range(5):p.click('[data-pose="'+str(i)+'"]')
    p.click('[data-model="3"]')
    p.locator('#paint').fill('#fca501')
    assert 'bot=helios&paint=%23fca501' in p.locator('#pick').get_attribute('href')
    p.click('[data-item="4"]')
    assert '50' in p.locator('#hint').inner_text()
    p.locator('#desktop canvas').wait_for()
    print('Landing, controls, deferred engine, responsive layouts and',count,'models passed',flush=True)
    p.click('#pick')
    battle(p)
    assert p.evaluate("window.overdriveBot==='helios' && window.overdrivePaint==='#fca501'")
    p.wait_for_timeout(500)
    p.screenshot(path=folder/'launcher.png')
    press(p,'b');battle(p,'select',6000)
    press(p,'ArrowRight');press(p,'Enter');battle(p,'battle',6000)
    wait(p,"document.querySelector('#slots').innerText.includes('TEMPEST')")
    p.click('#pause');battle(p,'paused',6000)
    p.wait_for_timeout(350)
    p.click('#pause');battle(p,'battle',6000)
    p.click('#audio');assert not p.evaluate('overdriveMuted')
    p.click('#audio')
    p.click('#full')
    wait(p,"!!document.fullscreenElement||document.querySelector('.launch').classList.contains('wide')")
    p.click('#full')
    print('Workshop save, keyboard, audio toggle and fullscreen passed',flush=True)

def offline(p,base,folder):
    p.goto(base+'/install/')
    wait(p,"document.querySelector('#readiness').textContent==='Online only'")
    wait(p,"navigator.serviceWorker.ready.then(()=>true)")
    wait(p,'!!navigator.serviceWorker.controller')
    wait(p,"document.querySelector('#slots').innerText.includes('TEMPEST')")
    # Abort a real first download and resume verified files.
    p.route('**/index.wasm',lambda r:r.abort(),times=1)
    p.click('#cache')
    wait(p,"document.querySelector('#readiness').textContent==='Download paused'",timeout=35000)
    p.unroute('**/index.wasm')
    p.click('#cache')
    def verified():
        wait(p,"['Offline ready','Download paused'].includes(document.querySelector('#readiness').textContent)&&!document.querySelector('#cache').disabled",timeout=145000)
        assert p.text_content('#readiness')=='Offline ready',p.inner_text('#feedback')
    verified()
    p.locator('.twins').screenshot(path=folder/'offline.png')
    print('Resume passed',p.inner_text('#usage').replace('\n',' '),flush=True)
    p.evaluate("""async()=>{
      const name=(await caches.match('/release.json',{cacheName:'overdrive-offline:active'})).headers.get('X-Overdrive-Cache');
      const c=await caches.open(name);
      await c.put('/assets/mark.svg',new Response('torn cache'));
    }""")
    p.click('#refresh')
    wait(p,"document.querySelector('#readiness').textContent==='Repair needed'")
    p.click('#manage');p.click('#repair');verified()
    print('Damage detection and repair passed',flush=True)

def persistent(pw,base,folder,temp):
    def launch():
        return pw.chromium.launch_persistent_context(temp,env={**os.environ,'TMPDIR':'/tmp'},channel='chrome' if Path('/usr/bin/google-chrome').exists() else None,
          args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'],viewport=dict(width=1440,height=900),headless=True)
    c=launch()
    try:
        p=c.pages[0];watch(p)
        print('Browser',p.evaluate('navigator.userAgent'),flush=True)
        landing(p,base,folder)
        offline(p,base,folder)
    finally:c.close()
    c=launch()
    try:
        c.set_offline(True)
        p=c.pages[0];watch(p)
        p.goto(base+'/play/?slot=1')
        battle(p)
        assert json.loads(p.evaluate('overdriveSave'))['bot']=='tempest'
        press(p,'p');battle(p,'paused',6000)
        p.screenshot(path=folder/'restart.png')
        print('Cold offline restart, restored Tempest and pause passed',flush=True)
    finally:c.close()

def compat(pw,base,folder,kind):
    options=dict(env={**os.environ,'TMPDIR':'/tmp'})
    if kind=='firefox':
        browser=pw.firefox.launch(headless=not os.getenv('DISPLAY'),**options)
    elif kind=='webkit':
        browser=pw.webkit.launch(headless=not os.getenv('DISPLAY'),**options)
    else:
        if kind=='edge':
            edge=Path(os.environ.get('MS_EDGE_PATH','/opt/microsoft/msedge/msedge'))
            if edge.is_file():options.update(executable_path=str(edge))
            else:options.update(channel='msedge')
        else:options.update(channel='chrome')
        browser=pw.chromium.launch(args=['--enable-unsafe-swiftshader'],**options)
    try:
        touch=kind=='touch'
        p=browser.new_page(**({'has_touch':True,'is_mobile':True,'viewport':{'width':844,'height':390},
            'user_agent':pw.devices['Pixel 7']['user_agent']} if touch else {'viewport':{'width':1280,'height':800}}))
        watch(p)
        print(kind,browser.version,p.evaluate('navigator.userAgent'),flush=True)
        p.goto(base+'/')
        if p.locator('#skip').is_visible():p.click('#skip')
        wait(p,"document.querySelector('#intro').hidden")
        print('Landing',p.title(),'GL2',p.evaluate("!!document.createElement('canvas').getContext('webgl2')"),flush=True)
        assert p.locator('.hero a.hot').is_visible()
        p.locator('.hero a.hot').click()
        p.wait_for_url('**/play/')
        battle(p)
        p.wait_for_timeout(440)
        if touch:
            assert p.locator('.pad').is_visible()
            p.locator('#pause').tap()
            battle(p,'paused',6000)
            p.wait_for_timeout(400)
            def tap(mask):
                button=p.locator('[data-key="'+str(mask)+'"]')
                box=button.bounding_box()
                cx,cy=box['x']+box['width']/2,box['y']+box['height']/2
                client=p.context.new_cdp_session(p)
                client.send('Input.dispatchTouchEvent',dict(type='touchStart',touchPoints=[dict(x=cx,y=cy)]))
                assert p.evaluate('window.overdriveInput') & mask
                p.wait_for_timeout(280)
                client.send('Input.dispatchTouchEvent',dict(type='touchEnd',touchPoints=[]))
                p.wait_for_timeout(300)
                client.detach()
            tap(8);tap(512);battle(p,'select',6000)
            tap(2);tap(512)
            battle(p,'battle',6000)
            wait(p,"document.querySelector('#slots').innerText.includes('BULWARK')")
            tap(16)
            print('Touch workshop change and action passed')
        else:
            press(p,'b');battle(p,'select',8000)
            press(p,'ArrowRight');press(p,'Enter')
            battle(p,'battle',8000)
            wait(p,"document.querySelector('#slots').innerText.includes('BULWARK')")
        p.screenshot(path=folder/(kind+'.png'))
        if touch:
            p.set_viewport_size(dict(width=390,height=844))
            p.wait_for_timeout(750)
            battle(p)
            p.screenshot(path=folder/'portrait.png')
        print(kind,'battle and workshop save passed',flush=True)
    finally:
        browser.close()



if __name__=='__main__':
    cli=argparse.ArgumentParser()
    group=cli.add_mutually_exclusive_group(required=True)
    group.add_argument('--public',action='store_true')
    group.add_argument('--local',action='store_true')
    cli.add_argument('--compat',choices=['firefox','webkit','touch','edge'])
    opts=cli.parse_args()
    with tempfile.TemporaryDirectory() as td, serve(opts.public) as base, sync_playwright() as pw:
        folder=REPORTS if opts.public else Path(td)
        folder.mkdir(exist_ok=True,parents=True)
        if opts.compat:compat(pw,base,folder,opts.compat)
        else:persistent(pw,base,folder,Path(td)/'profile')
