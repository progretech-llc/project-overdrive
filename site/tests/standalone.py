"""Install, exercise and uninstall the live PWA inside a temporary Chrome desktop."""
import os,tempfile
from pathlib import Path
from browser import sync_playwright,battle,wait,press,watch,REPORTS

origin='https://overdrive.progretech.com'
app={'manifestId':origin+'/play/'}
with tempfile.TemporaryDirectory() as td, sync_playwright() as pw:
    home=Path(td)
    dirs={key:str(home/key) for key in ('HOME','XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME','XDG_RUNTIME_DIR')}
    for value in dirs.values():Path(value).mkdir(mode=0o700)
    env={**os.environ,**dirs,'TMPDIR':'/tmp'}
    context=pw.chromium.launch_persistent_context(home/'profile',headless=False,channel='chrome',no_viewport=True,
        env=env,args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    try:
        page=context.pages[0]
        watch(page)
        page.goto(origin+'/install/')
        root=context.browser.new_browser_cdp_session()
        cdp=context.new_cdp_session(page)
        cdp.send('Page.enable')
        print('Installability',cdp.send('Page.getInstallabilityErrors'))
        wait(page,"!!navigator.serviceWorker.controller")
        print('Install',root.send('PWA.install',{**app,'installUrlOrBundleUrl':origin+'/install/'}))
        try:
            print('App state',str(root.send('PWA.getOsAppState',app))[:120])
            page.click('#cache')
            wait(page,"document.querySelector('#readiness').textContent==='Offline ready'",timeout=130000)
            context.set_offline(True)
            with context.expect_page(timeout=30000) as new:
                print('Launch',root.send('PWA.launch',app))
            window=new.value
            watch(window)
            window.wait_for_url(origin+'/play/')
            window.wait_for_timeout(800)
            print('Window',window.url,window.evaluate("matchMedia('(display-mode: standalone)').matches"))
            if not window.evaluate("matchMedia('(display-mode: standalone)').matches"):
                print("Testing Chrome's open-in-window preference")
                window.close()
                root.send('PWA.changeAppUserSettings',{**app,'displayMode':'standalone'})
                with context.expect_page(timeout=30000) as next_page:
                    root.send('PWA.launch',app)
                window=next_page.value
                watch(window)
                window.wait_for_url(origin+'/play/')
                window.wait_for_timeout(800)
            assert window.evaluate("matchMedia('(display-mode: standalone)').matches")
            battle(window)
            press(window,'p')
            battle(window,'paused',10000)
            window.screenshot(path=REPORTS/'standalone.png')
            window.close()
            print('Standalone offline PWA passed')
        finally:
            print('Uninstall',root.send('PWA.uninstall',app))
    finally:
        context.close()
