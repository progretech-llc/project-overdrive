"""Public launcher path with W3C input emulation and a disposable Chrome context."""
from browser import sync_playwright, battle, wait, watch, REPORTS

with sync_playwright() as pw:
    browser=pw.chromium.launch(args=['--enable-unsafe-swiftshader'])
    try:
        page=browser.new_page(viewport=dict(width=1280,height=774))
        watch(page)
        page.add_init_script("""(()=>{
          const pad={index:0,id:'Xbox 360 Controller (XInput STANDARD GAMEPAD)',mapping:'standard',
            connected:true,axes:[0,0,0,0],buttons:Array.from({length:17},()=>({value:0,pressed:false,touched:false}))};
          Object.defineProperty(navigator,'getGamepads',{value:()=>[pad,null,null,null]});
          window.testPad=(n,v)=>{pad.buttons[n]={value:+v,pressed:v,touched:v};pad.timestamp=performance.now()};
        })()""")
        page.goto('https://overdrive.progretech.com/play/?slot=2')
        battle(page)
        wait(page,"document.querySelector('#pad').textContent.includes('Gamepad connected')")
        def button(n):
            page.evaluate('n=>testPad(n,true)',n)
            page.wait_for_timeout(280)
            page.evaluate('n=>testPad(n,false)',n)
            page.wait_for_timeout(290)
        button(9)
        battle(page,'paused',8000)
        button(13)
        button(0)
        battle(page,'select',8000)
        button(15)
        button(0)
        battle(page,'battle',8000)
        wait(page,"document.querySelectorAll('#slots article')[1].innerText.includes('BULWARK')")
        button(2)
        REPORTS.mkdir(parents=True,exist_ok=True)
        page.screenshot(path=REPORTS/'gamepad.png')
        print('Simulated controller passed Start, D-pad, A, X and slot 2 save.')
    finally:browser.close()
