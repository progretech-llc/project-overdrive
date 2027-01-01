"""Build only the public alpha, using a fresh target directory on each invocation."""
from pathlib import Path
from html import escape
from urllib.parse import quote
import argparse, hashlib, json, shutil, zipfile, os, io, re
from PIL import Image, ImageDraw, ImageOps

here=Path(__file__).resolve().parent
root=here.parent
source=here/"src"
release=root/"builds/public"
origin="https://overdrive.progretech.com"
read=lambda p:json.loads(p.read_text())
notes=read(here/"release.json")
bots=read(root/"public-game/roster.json")
version=notes["version"]
assert re.fullmatch(r"\d+\.\d+\.\d+-alpha\.\d+",version)
assert all(re.fullmatch('[a-z0-9-]+',r['id']) for r in bots)
assert len({r["id"] for r in bots})==len(bots)
base="/releases/"+version+"/"
parser=argparse.ArgumentParser()
parser.add_argument("--preview",action="store_true",help="Generate local pages before all exports are ready.")
args=parser.parse_args()
out=root/"builds/website"
if out.exists():
    assert out.parent==root/"builds" and not out.is_symlink()
    shutil.rmtree(out)
assets=out/"assets"
assets.mkdir(parents=True)
web=out/base.strip("/")/"web"
web.mkdir(parents=True)
def sha(p):return hashlib.file_digest(p.open("rb"),"sha256").hexdigest()
def info(p):return dict(url="/"+p.relative_to(out).as_posix(),size=p.stat().st_size,sha256=sha(p))
def encode(d):return json.dumps(d,ensure_ascii=False,separators=(",",":")).replace("<",r"\u003c")
def mb(n):return f"{n/1048576:.1f} MiB"
def put(rel,body):
    p=out/rel.lstrip("/")
    p.parent.mkdir(exist_ok=True,parents=True)
    p.write_text(body)
def image(name,sizes):
    im=Image.open(here/"art"/(name+".png")).convert("RGB")
    for size in sizes:
        t=im.copy()
        t.thumbnail((size,2000),Image.Resampling.LANCZOS)
        t.save(assets/f"{name}-{size}.webp",quality=89,method=5)
    return im
def symbol():
    # Slashed hexagonal flywheel. All mark artwork stays inside the mask safe zone.
    for size in (180,192,512,1024):
        im=Image.new("RGB",(1024,1024),"#0b1020")
        d=ImageDraw.Draw(im)
        d.polygon([(176,723),(260,416),(433,296),(852,296),(765,613),(590,723)],"#ffcc32")
        d.polygon([(384,590),(419,466),(478,427),(652,427),(616,551),(552,590)],"#0b1020")
        d.polygon([(140,577),(303,577),(464,480),(532,480),(307,656),(122,656)],"#f34336")
        d.polygon([(713,258),(840,258),(894,186),(767,186)],"#f34336")
        d.polygon([(330,324),(473,435),(622,380),(700,310),(552,499),(445,499)],"#247bff")
        d.polygon([(290,261),(474,375),(673,300),(514,440),(460,440)],"#ffcc32")
        im.resize((min(size,512),)*2,Image.Resampling.LANCZOS).save(assets/("maskable.png" if size==1024 else f"icon-{size}.png"))
def wordmark():
    shapes={"O":"M0 14 14 0H68V66L54 80H0ZM21 20V60H47V20Z",
            "V":"M0 0H23L35 52 47 0H70L48 80H22Z",
            "E":"M0 0H64V19H21V31H57V48H21V61H64V80H0Z",
            "R":"M0 0H56L67 11V42L55 52 70 80H45L33 54H21V80H0ZM21 18V36H46V18Z",
            "D":"M0 0H53L68 15V65L53 80H0ZM21 20V60H46V20Z",
            "I":"M0 0H22V80H0Z"}
    marks=""
    pos=0
    for i,c in enumerate("OVERDRIVE"):
        marks+=f'<path transform="translate({pos})" d="{shapes[c]}" fill-rule="evenodd"/>'
        pos+=dict(I=29,E=70,V=74).get(c,75)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 656 104" role="img" aria-label="Overdrive"><defs><g id="type" transform="translate(27 5) skewX(-14)">{marks}</g></defs><use href="#type" y="7" stroke-width="8" stroke="#0b1020" fill="#0b1020"/><use href="#type" y="6" fill="#f34336"/><use href="#type" fill="#fff8e8"/><path fill="#ffcc32" d="M3 89h102l-16 11H0zM115 89h37l-16 11H99zM162 89h20l-16 11h-20z"/></svg>'''
symbol()
put("assets/mark.svg",wordmark())
arena=image("arena",[900,1700])
image("bedroom",[900,1700])
ImageOps.fit(arena,(1200,630),method=Image.Resampling.LANCZOS).save(assets/"social.jpg",quality=91)
node=here/"node_modules"
for lib in ("three.module.min.js","three.core.min.js"):
    shutil.copyfile(node/"three/build"/lib,assets/lib)
letters=[('barlow-condensed',900,'normal','headline'),('barlow-condensed',900,'italic','speed'),('barlow',500,'normal','body'),('barlow',800,'normal','label')]
for font,weight,style,name in letters:
    shutil.copyfile(node/f"@fontsource/{font}/files/{font}-latin-{weight}-{style}.woff2",assets/(name+".woff2"))
for lib in ("three","@fontsource/barlow","@fontsource/barlow-condensed"):
    shutil.copyfile(node/lib/"LICENSE",assets/(lib.split("/")[-1]+"-license.txt"))
lic=here/"art/GODOT-LICENSES.txt"
if lic.exists():shutil.copyfile(lic,assets/"engine-license.txt")
for name in ("theme.css","site.js","showroom.js","launcher.js","save-ui.js","saves.js","offline.js"):
    if not (source/name).exists() and args.preview:continue
    shutil.copyfile(source/name,assets/name)
shutil.copyfile(source/"sw.js",out/"sw.js")
put("assets/roster.json",encode(bots))
for b in bots:
    mesh=here/"build"/"models"/(b["id"]+".json")
    assert len(read(mesh)['parts'])==16
    shutil.copyfile(mesh,assets/("rig-"+b["id"]+".json"))
put("manifest.webmanifest",encode({"name":"Overdrive · Robot Arena","short_name":"Overdrive","id":"/play/","lang":"en",
    "start_url":"/play/","scope":"/","display":"standalone","orientation":"any","background_color":"#0b1020",
    "theme_color":"#0b1020","description":"Fight through a miniature robot tournament.","categories":["games","entertainment"],
    "icons":[{"src":"/assets/"+file+".png","type":"image/png","sizes":f"{size}x{size}","purpose":purpose}
    for file,size,purpose in [("icon-192",192,"any"),("icon-512",512,"any"),("maskable",512,"maskable")]]}))
web_files=[]
for name in ("index.js","index.pck","index.wasm","index.audio.worklet.js","index.audio.position.worklet.js","index.side.wasm"):
    src=release/"web"/name
    if src.is_file():
        shutil.copyfile(src,web/name)
        web_files.append(info(web/name))
for name in ("index.js","index.pck","index.wasm"):
    if not args.preview:assert (web/name).is_file(),name
download=sum(i["size"] for i in web_files)
packages=[]
for platform,binary in (("Windows","Overdrive.exe"),("Linux","Overdrive.x86_64")):
    target=release/platform.lower()
    if not (target/binary).is_file():
        if args.preview:continue
        raise RuntimeError("Missing public "+platform+" export")
    filename=f"Overdrive-{version}-{platform.lower()}-x64.zip"
    with zipfile.ZipFile(web.parent/filename,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=7) as z:
        for item in [target/binary,target/"Overdrive.pck",lic]:
            if not item.exists():continue
            entry=zipfile.ZipInfo("Overdrive/"+item.name,(2027,1,1,0,0,0))
            entry.external_attr=(0o100755 if item.name==binary else 0o100644)<<16
            entry.create_system=3
            z.writestr(entry,item.read_bytes(),compress_type=zipfile.ZIP_DEFLATED)
    packages.append(dict(platform=platform,arch="x86-64",**info(web.parent/filename)))
files={i['url'].split('/')[-1]:i["size"] for i in web_files}
revision=hashlib.sha256(b"".join(p.read_bytes() for p in [Path(__file__),here/"story.txt",here/"release.json",*sorted(source.glob("*.js")),source/"theme.css"])).hexdigest()[:12]
release_data={**notes,"revision":revision,"base":base,"webSize":download,"sizes":files,"packages":packages,"roster":bots,
              "engine":"Godot 4.4.1","offline":True}
media=here/"captures"
for name in ('battle.webp','workshop.webp','ladder.webp','district.webp','gameplay.mp4'):
    if (media/name).exists():shutil.copyfile(media/name,assets/name)
    elif not args.preview:raise RuntimeError("Capture missing "+name)

disclaimer="""Project Overdrive is an independent, unofficial fan project created out of appreciation for Power Quest and its original development team. This project is not affiliated with, endorsed by, sponsored by or officially associated with Japan System Supply, Capcom, Sunsoft, Nintendo or their respective affiliates. Power Quest and all associated original intellectual property, trademarks and copyrighted materials belong to their respective owners. Project Overdrive is an independently developed tribute featuring original software, artwork and game content."""
credits="""<section class="tribute wrap"><div><small>FAN LETTER &nbsp; / &nbsp; 1998</small><h2>With gratitude to the original creators</h2>
<p>Project Overdrive exists because of the wonderful experience created by the original Power Quest development team.</p><p>To the designers, programmers, artists, composers and everyone who helped bring that little world of miniature robots to life, thank you for creating a game that stayed with us long after the batteries ran out.</p></div>
<div class="liner"><div class="flag">ORIGINAL GAME</div><h3>Power Quest</h3><p>Gekitō Power Modeler · 1998<br>Game Boy / Game Boy Color</p><p>Developed by Japan System Supply<br>Japan · Capcom<br>United States · Sunsoft / Sun Corporation</p><a class="line" href="https://www.mobygames.com/game/48796/power-quest/credits/gameboy-color/">Original staff credits ↗</a></div></section>"""
brand='<img src="/assets/mark.svg" alt="Overdrive" width="204" height="32">'
play='<a class="button hot magnet" href="/play/"><i class="tri"></i>Play now</a>'
install='<a class="button edge" href="/install/"><i class="arrow"></i>Install game</a>'
nav=f'''<header><a class="brand" href="/" aria-label="Overdrive home">{brand}</a>
<button class="menu" aria-controls="links" aria-expanded="false">Menu ☰</button><nav id="links"><a href="/#gameplay">Gameplay</a><a href="/robots/">Figures</a><a href="/#story">The story</a><a href="/development/">Journal</a><a href="/download/">Downloads</a></nav>
<a class="capsule" href="/play/"><i class="tri"></i> Play now</a></header>'''
footer=f'''<footer><div class="wrap"><div class="foot-links"><a href="/">{brand}</a><a href="/credits/">Credits</a><a href="https://github.com/progretech-llc/project-overdrive">Source code ↗</a><a href="/changelog/">Changelog</a><a href="/install/">Install</a><a href="/download/">Downloads</a><a href="https://progretech.com/contact/">Contact &amp; IP concerns ↗</a></div>
<p>{disclaimer}</p><small>Made by Edwin Rodriguez &nbsp; / &nbsp; Free to play &nbsp; / &nbsp; No account required</small></div></footer>'''
with open(here/'story.txt') as file:
    paragraphs=''.join('<p>'+escape(t)+'</p>' for t in file.read().strip().split('\n\n'))
def buttons(items,attr):
    return ''.join(f'<button data-{attr}="{i}">{escape(t)}</button>' for i,t in enumerate(items))
def stats():
    return ''.join(f'<div><dt>{k}</dt><dd><meter min="0" max="100" value="0" data-stat="{k}"></meter><b>—</b></dd></div>' for k in ('attack','defense','speed','agility','energy'))
def scene(tag="h2"):
    return f'''<section class="garage wrap" id="garage"><small>MODEL SELECT &nbsp; / &nbsp; <span id="ordinal"></span></small><{tag}>Figure garage</{tag}>
<div class="list" id="modelList">{buttons([b['name'] for b in bots],'model')}</div>
<div class="kit"><div class="show"><div class="stage" id="turntable" role="group" tabindex="0" aria-label="Rotate the selected robot with left and right. Zoom with plus or minus."><div id="fallback" class="pixel"></div></div>
<div class="spin"><button id="ccw" aria-label="Rotate left">↶</button><button id="cw" aria-label="Rotate right">↷</button><span>DRAG TO ROTATE</span><button id="out" aria-label="Zoom out">−</button><button id="in" aria-label="Zoom in">+</button></div><div class="stances">{buttons(["Idle","Stance","Attack","Signature","Explode"],"pose")}</div></div>
<div class="readout"><small id="role"></small><h3 id="botName"></h3><p id="description"></p><dl class="meters">{stats()}</dl><p id="traits"></p><div class="paint"><label>Paint <input aria-label="Armor paint" type="color" id="paint"></label><button id="factory">Factory color</button></div><a class="button hot" id="pick" href="/play/">Fight</a></div></div></section>'''
desk='''<section class="bench wrap" id="bench"><small>AFTER SCHOOL &nbsp; / &nbsp; 03</small><h2>On the workbench</h2><div class="work"><div class="desktop" id="desktop" aria-label="Model workbench"></div>
<div class="tools"><p id="hint" aria-live="polite">Pick a tool, open the blueprint or power on the handheld.</p><div class="list">'''+buttons(["Robot","Handheld","Arms","Legs","Battery","Paint","Blueprint","Invitation","Driver","Notes"],'item')+'''</div><a id="benchAction" class="line" href="#garage">Visit garage →</a></div></div></section>'''
intro='''<div id="intro" hidden><div class="room"><img src="/assets/bedroom-1700.webp" alt=""><div id="lcd" class="pixel"></div></div><div id="assembly"></div><img class="splash" src="/assets/mark.svg" alt="Overdrive"><button id="skip">Skip intro &nbsp; ↵</button><div class="introActions"><a href="/install/">Install game</a><a class="capsule" href="/play/">Play now</a></div></div>'''
hero=f'''<section class="hero"><picture id="poster"><source media="(max-width:700px)" srcset="/assets/arena-900.webp"><img src="/assets/arena-1700.webp" alt="Vanguard and Bulwark clash over a miniature ring" fetchpriority="high"></picture><canvas id="dust" aria-hidden="true"></canvas>
<div class="herotext"><div class="tag"><span></span>An independent fan project<span></span></div><h1><img src="/assets/mark.svg" alt="Overdrive" width="656" height="104"></h1>
<h2>Small machines. <em>Massive battles.</em></h2><p>Build your robot. Find your rivals. Fight your way to the championship.</p><div class="actions">{play}{install}</div>
<div class="secondary"><button id="watch"><span class="circle">▶</span> Watch gameplay</button><a href="#garage">Explore figures ↓</a></div></div>
<div class="tape"><span><i></i>{escape(notes["channel"])} &nbsp; v{version}</span><span>{mb(download)} web · Offline available</span><span>{" &nbsp; / &nbsp; ".join(notes["inputs"])}</span></div>
</section>'''
story=f'''<section class="story wrap" id="story"><div class="roomprint"><img src="/assets/bedroom-900.webp" alt="A tiny model waiting beside a handheld on a lamp-lit bedroom desk" loading="lazy"><button class="line" id="again">Replay opening ↻</button></div><div><small>EDWIN'S NOTE &nbsp; / &nbsp; 01</small><h2>Some games stay with you.</h2>{paragraphs}<strong>Edwin Rodriguez</strong><br>Creator of ProgreTech</div></section>
<div class="compare wrap"><div class="split" id="split"><div id="modern" aria-label="Vanguard in 3D"></div><div class="pixel" id="retro"></div><div id="divider"></div></div><label for="slider">Vanguard &nbsp; / &nbsp; Pixel to plastic</label><input id="slider" type="range" min="0" max="100" value="50" aria-label="Compare pixel art with cel shading"></div>'''
def showcase():
    rows=[('battle','Challenge your rivals','Close the distance, read their guard and commit to your signature move.'),('workshop','Build your machine','Choose a chassis and paint it. Individual component swaps are planned.'),('district','Explore Riverbend','Visit the blue model shop or meet Rin beside the river.'),('ladder','Enter tournaments','Enter the tournament, beat the ladder and defend your record.')]
    return '''<section class="reel wrap" id="gameplay"><small>IN GAME &nbsp; / &nbsp; FIGURE RPG ALPHA</small><h2>Inside the ring</h2><div class="stills">'''+''.join(f'<article><button data-still="{key}"><img loading="lazy" src="/assets/{key}.webp" alt="Enlarge {title}"></button><h3>{title}</h3><p>{text}</p></article>' for key,title,text in rows)+'''</div><div class="future"><small>AFTER SCHOOL</small><a href="/play/?mode=town">Start at the workbench and explore Riverbend →</a></div><button class="button edge" id="reel">Watch gameplay</button></section><dialog id="viewer"><button class="close">Close ×</button><video controls playsinline preload="none" hidden></video><img alt="Game capture" hidden></dialog>'''
def banner(eyebrow,title,copy):
    return f'<div class="pagehead wrap"><small>{eyebrow}</small><h1>{title}</h1><p>{copy}</p></div>'
def bullets(lines):return '<ul>'+''.join(f'<li>{escape(t)}</li>' for t in lines)+'</ul>'
get=banner("RELEASE CENTER","Download Overdrive","Play free in your browser or take a native copy with you.")+f'''<section class="wrap"><div class="actions">{play}{install}</div><h2>Desktop editions</h2><div class="twins">'''
for p in packages:
    tip='Extract the zip and launch Overdrive.exe. This alpha is unsigned.' if p["platform"]=="Windows" else 'Extract the zip and open Overdrive.x86_64. Enable execute permission if your file manager requires it.'
    get+=f'''<article class="panel"><small>{p["arch"]} &nbsp; / &nbsp; {mb(p["size"])}</small><h3>{p["platform"]}</h3><p>{version} · {notes["date"]}</p><a class="button hot" href="{p["url"]}" download>Download ZIP</a><p>{tip}</p><small>SHA-256</small><code>{p["sha256"]}</code></article>'''
get+='</div><h3>Release notes</h3>'+bullets(notes["notes"])+'<a href="/changelog/" class="line">All changes →</a></section>'
archive=banner("PUBLIC FILES","Releases","Only published game packages and their checksums appear here.")+f'<section class="wrap"><h2>v{version}</h2><p><a href="/release.json">Release manifest</a> · <a href="{base}SHA256SUMS">Checksums</a></p><a href="/download/" class="button hot">Get the game</a></section>'
saves='''<div class="saves"><h2>Local saves</h2><p>Progress saves automatically on this device. Clearing site data removes it. Export a backup to keep it or import it on another device.</p><div id="slots"></div><output id="saveNote" role="status"></output></div>'''
setup=banner("INSTALL OVERDRIVE","Take the arena with you.","Install the game on your device and play offline whenever you want.")+f'''<section class="wrap"><div class="twins"><article class="panel"><small>01 &nbsp; / &nbsp; APPLICATION</small><h3>Home screen</h3><p>Install a shortcut that opens the launcher. Download the offline files separately.</p><button id="install" class="button hot">Install application</button><div id="guides">'''
for name,tip in [("Chrome · Windows, Linux or macOS","Choose the install icon in the address bar or open the Chrome menu, then Cast, save, and share → Install page as app."),("Edge · Windows","Open Settings and more → More tools → Apps → Install this site as an app."),("Chrome · Android","Open the browser menu and choose Add to Home screen, then Install."),("Safari · iPhone or iPad","Open in Safari, tap Share, then Add to Home Screen. Enable Open as Web App if offered, then tap Add."),("Safari · macOS","On macOS Sonoma or later choose File → Add to Dock in Safari.")]:
    setup+=f"<details><summary>{name}</summary><p>{tip}</p></details>"
setup+='''</div></article><article class="panel"><small>02 &nbsp; / &nbsp; GAME FILES</small><h3 id="readiness">Checking storage…</h3><dl id="usage"></dl><progress max="1" value="0"></progress><p id="feedback" role="status"></p>
<button class="button hot" id="cache">Download for offline play</button><div class="smallrow"><button id="refresh">Check for updates</button><button id="manage">Manage storage</button></div><div id="maintenance" hidden><p>These actions keep your local saves.</p><button id="repair">Repair files</button><button id="clear">Remove offline files</button></div></article></div>'''+saves+'''</section>'''
def pad(items):return ''.join(f'<button data-key="{mask}" aria-label="{title}">{key}</button>' for mask,key,title in items)
launcher=f'''<div class="launch"><div class="toolbar"><a href="/" aria-label="Return to website">← <span>Website</span></a><a id="newBuild" href="/install/" hidden>Update ready</a><span id="pad">Keyboard</span><button id="town">Town</button><button id="touch">Touch</button><button id="audio">Sound off</button><button id="pause">Pause</button><button id="full">Fullscreen</button></div>
<div class="screen"><canvas id="game" tabindex="0" aria-label="Overdrive arena"></canvas><div id="load"><img src="/assets/mark.svg" alt="Overdrive"><p id="loading" role="status">Reading the release…</p><progress id="bar" max="1" value="0"></progress><button id="retry" hidden>Retry launch</button></div></div>
<div class="pad" hidden><div>{pad([(1,'←','Left'),(4,'↑','Jump'),(8,'↓','Down'),(2,'→','Right')])}</div><div>{pad([(128,'D','Dash'),(64,'G','Guard'),(16,'J','Light'),(32,'K','Heavy'),(256,'U','Special'),(512,'OK','Confirm')])}</div></div></div>
<section class="wrap playinfo"><small>FIGURE RPG ALPHA · {version}</small><h1>Play Overdrive</h1><p>Move with the arrows, jump with ↑, use J and K to strike, L to guard, Shift to dash and U for your special. Enter confirms. Escape pauses. B opens the workshop. N or the controller Back button opens the neighborhood. Press Enter or OK at a doorway or near Rin.</p><p>On touch screens rotate to landscape for a larger arena. Use OK to confirm a menu choice.</p><label>Figure quality <select id="quality"><option value="0">Low</option><option value="1">Medium</option><option value="2">High</option><option value="3">Ultra</option></select></label> <label><input id="calm" type="checkbox"> Reduce motion</label> <a class="line" href="/play/?mode=town">Neighborhood →</a><output id="update"></output><p><a class="line" href="/install/">Offline play and updates →</a></p>{saves}</section>'''

journal=banner("DEVELOPMENT JOURNAL","From the workbench",f"{notes['channel']} · {version} · {notes['date']}")+'''<section class="wrap"><img class="feature" src="/assets/battle.webp" alt="Combat build in play"><h2>''' +notes['title']+'</h2>'+bullets(notes["notes"])+'''<details open><summary>Robot progress</summary>'''+bullets([f"{b['name']} · {b['special']} · playable" for b in bots])+'''</details><details><summary>Engine improvements</summary><p>Godot 4.4.1 drives the same tournament in a single-threaded web export and two native PC builds. Battles use articulated 3D miniatures on a side-view plane.</p></details><details><summary>Upcoming features</summary>'''+bullets(notes["next"])+'</details><details><summary>Known issues</summary>'+bullets(notes["issues"])+'</details><a href="/changelog/" class="line">Release history →</a></section>'
changelog=banner("PUBLIC BUILDS","Changelog","Release history for the original combat alpha.")+'<section class="wrap">'+''.join(f'<details open><summary>{r["date"]} · {r["version"]} · {escape(r["title"])}</summary>'+bullets(r["notes"])+'</details>' for r in [notes,*notes["history"]])+play+'</section>'
tribute=credits+'''<section class="wrap"><h2>Behind the original</h2><p>In 1998 Capcom published Gekitō Power Modeler in Japan. Sun Corporation released Power Quest under the Sunsoft name in the United States that December.</p>
<p>For the Game Boy Color edition, Kuniharu Takeuchi programmed the game. Mitsuyasu Nomoto designed the characters. Kazunori Shimizu, Hideki Shibagaki and Kazuo Asakura created graphics, and Koichi Fujiwara worked on sound. Atsushi Naono and Takashi Sugioka provided production and tool support.</p>
<p><a href="https://www.mobygames.com/game/48796/power-quest/releases/">Regional publishing record ↗</a> · <a href="https://www.mobygames.com/game/48796/power-quest/credits/gameboy/">Japanese staff record ↗</a></p>
<h2>Overdrive</h2><p>Created by Edwin Rodriguez, creator of ProgreTech. The articulated figures and miniature arena in this alpha are built with Godot. Promotional illustrations were made with AI assistance. The garage and workbench use Three.js. Motion design draws on licensed VividSites resources.</p>
<p>Licenses &nbsp; <a href="/assets/engine-license.txt">Godot</a> · <a href="/assets/three-license.txt">Three.js</a> · <a href="/assets/barlow-license.txt">Barlow</a> · <a href="/assets/barlow-condensed-license.txt">Barlow Condensed</a></p></section>'''
pages={"":("Overdrive — A Fan-Made 2.5D Robot Fighting RPG",hero+showcase()+scene()+desk+story+credits+intro),
       "robots":("Figure garage",scene("h1")+desk),"play":("Play Overdrive",launcher),
       "development":("Development journal",journal),"changelog":("Changelog",changelog),"credits":("Credits",tribute),
       "download":("Download Overdrive",get),"install":("Install Overdrive",setup),"releases":("Published releases",archive)}
urls=[]
for slug,(name,body) in pages.items():
    path="/"+slug+"/" if slug else "/"
    url=origin+path
    urls.append(url)
    title=escape(name+(" · Overdrive" if slug else ""))
    desc=escape((name+". " if slug else "")+"Build miniature robots, challenge rivals and compete in tournaments in Overdrive, an independent fan-made fighting RPG inspired by classic handheld gaming and Power Quest.")
    structured={"@context":"https://schema.org","@type":"VideoGame","name":"Overdrive","url":origin+"/play/","description":desc,
          "image":origin+"/assets/social.jpg","gamePlatform":["Web browser","Windows","Linux"],"playMode":"SinglePlayer",
          "author":{"@type":"Person","name":"Edwin Rodriguez"},"softwareVersion":version,"isAccessibleForFree":True,
          "offers":{"@type":"Offer","price":"0","priceCurrency":"USD"},"genre":["Fighting","Action"]}
    put(path+"index.html",f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>{title}</title><link rel="canonical" href="{url}"><meta name="description" content="{desc}">
<meta name="theme-color" content="#0b1020"><link rel="manifest" href="/manifest.webmanifest"><link rel="apple-touch-icon" href="/assets/icon-180.png"><link rel="icon" href="/assets/icon-192.png">
<meta name="apple-mobile-web-app-capable" content="yes"><meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta property="og:title" content="{title}"><meta property="og:description" content="{desc}"><meta property="og:url" content="{url}"><meta property="og:type" content="website"><meta property="og:image" content="{origin}/assets/social.jpg"><meta name="twitter:card" content="summary_large_image">
<link rel="preload" href="/assets/speed.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/assets/theme.css"><script type="application/ld+json">{encode(structured)}</script>
<script id="release" type="application/json">{encode(release_data)}</script>
<script type="module" src="/assets/{"launcher" if slug=="play" else "site"}.js"></script></head>
<body class="page-{slug or "home"}"><a class="skip" href="#content">Skip to content</a>{"" if slug=="play" else nav}
<main id="content">{body}</main>{footer}</body></html>''')
manifest=[info(out/'play/index.html')|dict(url='/play/'),info(out/'install/index.html')|dict(url='/install/'),info(out/'index.html')|dict(url='/'),info(out/'manifest.webmanifest'),*web_files]
for page in ("development","changelog","robots","credits"):
    manifest.append(info(out/page/"index.html")|dict(url="/"+page+"/"))
for path in sorted(assets.iterdir()):
    if path.name in ("social.jpg","gameplay.mp4"):continue
    manifest.append(info(path))
release_data.update(files=manifest,offlineSize=sum(x['size'] for x in manifest))
put("release.json",encode(release_data))
put(base+"release.json",encode({**notes,"packages":packages,"webSize":download,"files":web_files,"engine":release_data["engine"]}))
put(base+"SHA256SUMS","".join(r["sha256"]+"  "+r["url"][len(base):]+"\n" for r in web_files+packages))
put("robots.txt","User-agent: *\nAllow: /\nSitemap: "+origin+"/sitemap.xml\n")
put("sitemap.xml",'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'+''.join('<url><loc>'+u+'</loc></url>' for u in urls)+'</urlset>')
for file in out.rglob('*'):
    if not file.is_file():continue
    assert not file.is_symlink() and file.suffix not in {'.gbc','.gd','.py','.cfg','.env','.import','.sh','.sav'}
print(version,mb(download),"web",len(packages),"native downloads",mb(release_data["offlineSize"]),"offline")

