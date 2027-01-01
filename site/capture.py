"""Regenerate unmodified in-game stills and a silent clip from the public WebGL export."""
import base64, io, os, subprocess, tempfile
from pathlib import Path
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from playwright.sync_api import sync_playwright
from PIL import Image

SITE = Path(__file__).resolve().parent
DEST = SITE/'captures'
DEST.mkdir(exist_ok=True)
class Local(SimpleHTTPRequestHandler):
    def log_message(self,*args):pass

def capture(page, origin, tmp):
    page.on('pageerror',lambda x:print(str(x)[:280],flush=True))
    page.on('console',lambda x:print(x.text[:240],flush=True) if x.type=='error' else None)
    page.goto(origin+'/play/?bot=vanguard')
    def state(value):
        page.wait_for_function("value=>window.overdriveState===value || !document.querySelector('#retry').hidden",arg=value,timeout=75000)
        assert page.evaluate('window.overdriveState')==value,page.locator('#loading').inner_text()
    def press(key):
        page.keyboard.press(key,delay=210)
        page.wait_for_timeout(240)
    def shot(name):
        data=page.locator('#game').screenshot(timeout=15000)
        Image.open(io.BytesIO(data)).convert('RGB').save(DEST/(name+'.webp'),quality=94)
        print(name,len(data),flush=True)
    state('battle')
    page.wait_for_timeout(1300)
    page.evaluate("""()=>{
        const stream=document.querySelector('#game').captureStream(30);
        window.parts=[];
        window.recorder=new MediaRecorder(stream,{mimeType:'video/webm;codecs=vp8',videoBitsPerSecond:6500000});
        recorder.ondataavailable=e=>parts.push(e.data);
        recorder.start(500);
    }""")
    shot('battle')
    page.keyboard.down('ArrowRight')
    page.wait_for_timeout(600)
    press('Shift')
    page.keyboard.up('ArrowRight')
    page.keyboard.down('k')
    page.wait_for_timeout(950)
    page.keyboard.up('k')
    for key in ['u','ArrowRight','j','j','k','ArrowRight','j','u','j','k','ArrowRight','k','j','u','j','k']:
        if page.evaluate('window.overdriveState')!='battle':break
        press(key)
    clip=page.evaluate("""()=>new Promise(resolve=>{
        recorder.onstop=()=>{const r=new FileReader();r.onload=()=>resolve(r.result.split(',')[1]);r.readAsDataURL(new Blob(parts))};recorder.stop()
    })""")
    source=Path(tmp)/'arena.webm'
    source.write_bytes(base64.b64decode(clip))
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(source),'-an','-vf','fps=30,scale=1280:720',
                    '-c:v','libx264','-threads','4','-pix_fmt','yuv420p','-crf','21','-movflags','+faststart',str(DEST/'gameplay.mp4')],check=True)
    for i in range(145):
        if page.evaluate("window.overdriveState==='result'"):break
        press(['ArrowRight','k','k','u','j'][i%5])
    state('result')
    page.wait_for_timeout(500)
    # Play rematches through the real keyboard path for a tournament win still.
    for attempt in range(4):
        if page.evaluate("async()=>((await (await import('/assets/saves.js')).load(1))?.wins||0)>0"):break
        press('Enter')
        state('battle')
        for key in ['ArrowRight','u','j']:page.keyboard.down(key)
        state('result')
        for key in ['ArrowRight','u','j']:page.keyboard.up(key)
        page.wait_for_timeout(600)
    shot('ladder')
    press('Enter')
    state('battle')
    press('b')
    state('select')
    press('ArrowRight')
    page.wait_for_timeout(450)
    shot('workshop')
    press('Enter')
    state('battle')
    page.wait_for_function("document.querySelector('#slots').innerText.includes('BULWARK')",timeout=6000)
    print('Workshop save committed')
    press('n')
    state('room')
    press('Enter')
    state('district')
    page.keyboard.down('ArrowRight'); page.wait_for_timeout(1530); page.keyboard.up('ArrowRight')
    page.wait_for_timeout(400)
    shot('district')

if __name__=='__main__':
    with ThreadingHTTPServer(('127.0.0.1',0),partial(Local,directory=SITE.parent/'builds/website')) as server, tempfile.TemporaryDirectory() as tmp, sync_playwright() as pw:
        Thread(target=server.serve_forever,daemon=True).start()
        browser=pw.chromium.launch(args=['--enable-unsafe-swiftshader'])
        try:
            capture(browser.new_page(viewport={'width':1280,'height':774}),'http://127.0.0.1:'+str(server.server_port),tmp)
        finally:
            browser.close()
            server.shutdown()
