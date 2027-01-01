"""Run with python3 site/tests/saves.py."""
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from playwright.sync_api import sync_playwright

SITE = Path(__file__).resolve().parents[1]


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/assets/saves.js":
            body = (SITE / "src/saves.js").read_bytes()
            mime = "text/javascript"
        else:
            body, mime = b"<!doctype html>", "text/html"
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.end_headers()
        self.wfile.write(body)


def test_saves():
    roster = json.loads((SITE.parent / "public-game/roster.json").read_text())
    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server, sync_playwright() as pw:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            browser = pw.chromium.launch()
            page = browser.new_page()
            page.goto(f"http://127.0.0.1:{server.server_port}/")
            page.evaluate("""async bots => {
              const s = await import('/assets/saves.js');
              for (const bot of bots)
                await s.save(1,{version:1,slot:1,bot,paint:'#2966ec',wins:0,round:0,crowns:0});
            }""", [b["id"] for b in roster])
            page.reload()
            page.evaluate("""async last => {
              const s = await import('/assets/saves.js');
              function check(ok, label) { if (!ok) throw Error(label); }
              async function rejects(p) {
                try { await p; } catch { return; }
                throw Error('Unexpected success');
              }
              const a = await s.load(1);
              check(a.bot === last, 'reload');
              const rows = await s.list();
              check(rows.length === 3 && rows[0].updated > 0 && rows[0].backup &&
                rows.slice(1).every((r,i)=>r.slot===i+2 && !r.backup &&
                  r.data===null && r.updated===0), 'list');
              await rejects(s.exportFile(2));
              const b = await s.save(1,{...a,wins:7,round:5});
              const proto = IDBObjectStore.prototype, put = proto.put;
              proto.put = function(...args) {
                const req = put.apply(this,args);
                req.onsuccess = () => this.transaction.abort();
                return req;
              };
              try { await rejects(s.save(1,{...a,wins:9})); }
              finally { proto.put = put; }
              check((await s.load(1)).wins===7 && (await s.restore(1)).wins===0 &&
                (await s.restore(1)).wins===7, 'abort and reversible restore');
              const file = await s.exportFile(1);
              await s.save(2,{...a,slot:2});
              const copy = await s.importFile(2,new File([file],'save.json'));
              check(copy.slot===2 && copy.wins===7 && (await s.restore(2)).wins===0,'transfer');
              const edited = JSON.parse(await file.text());
              edited.data.wins++;
              for (const text of [JSON.stringify(edited),'null','{',' '.repeat(4097)])
                await rejects(s.importFile(1,new Blob([text])));
              for (const slot of [0,4,1.5,'1',null]) await rejects(s.load(slot));
              for (const patch of [{version:2},{slot:2},{bot:'unknown'},{paint:'#zzz'},
                  {round:6},{wins:-1},{wins:Infinity},{crowns:0.5},{extra:true}])
                await rejects(s.save(1,{...b,...patch}));
              check((await s.load(1)).wins===7, 'invalid writes');
              async function mutate(slot, fn) {
                const db = await new Promise(resolve => {
                  const req = indexedDB.open('overdrive-public');
                  req.onsuccess = () => resolve(req.result);
                });
                await new Promise((resolve,reject)=>{
                  const tx = db.transaction('slots','readwrite');
                  const store = tx.objectStore('slots'), req = store.get(slot);
                  req.onsuccess = () => store.put(fn(req.result),slot);
                  tx.oncomplete = resolve;
                  tx.onabort = reject;
                });
                db.close();
              }
              await mutate(1,row=>{row.current.data.wins++; return row;});
              check((await s.load(1)).wins===0 && !(await s.list())[0].backup,'recovery');
              await mutate(3,()=>({...a,slot:3}));
              check((await s.list())[2].backup && (await s.load(3)).slot===3,'migration');
              await Promise.all([1,2].map(wins=>s.save(3,{...a,slot:3,wins})));
              check((await s.load(3)).wins + (await s.restore(3)).wins === 3,'concurrency');
            }""", roster[-1]["id"])
            browser.close()
        finally:
            server.shutdown()


if __name__ == "__main__":
    test_saves()
    print("Chromium save tests passed")
