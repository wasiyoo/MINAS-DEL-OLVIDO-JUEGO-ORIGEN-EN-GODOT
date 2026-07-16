#!/usr/bin/env python3
"""Empaqueta el export web de Godot en un unico archivo HTML."""
from __future__ import annotations

import base64
import json
import time
from pathlib import Path

WEB = Path(r"C:\Users\wilia\Desktop\MinasDelOlvido\build\web")
OUT = Path(r"C:\Users\wilia\Desktop\MinasDelOlvido-single.html")

ASSETS = {
    "index.js": WEB / "index.js",
    "index.wasm": WEB / "index.wasm",
    "index.pck": WEB / "index.pck",
    "index.audio.worklet.js": WEB / "index.audio.worklet.js",
    "index.audio.position.worklet.js": WEB / "index.audio.position.worklet.js",
}


def main() -> None:
    t0 = time.time()
    print("Reading assets...")
    raw: dict[str, bytes] = {}
    for name, path in ASSETS.items():
        if not path.exists():
            raise SystemExit(f"Missing: {path}")
        data = path.read_bytes()
        raw[name] = data
        print(f"  {name}: {len(data) / 1024 / 1024:.2f} MB")

    icon_path = WEB / "minas-32.png"
    if not icon_path.exists():
        icon_path = WEB / "index.icon.png"
    icon_b64 = base64.b64encode(icon_path.read_bytes()).decode("ascii") if icon_path.exists() else ""

    splash_path = WEB / "loading_splash.png"
    if not splash_path.exists():
        splash_path = Path(r"C:\Users\wilia\Desktop\MinasDelOlvido\assets\ui\loading_splash.png")
    splash_b64 = (
        base64.b64encode(splash_path.read_bytes()).decode("ascii") if splash_path.exists() else ""
    )
    splash_css = (
        f"background:#0a0604 url('data:image/png;base64,{splash_b64}') center center / cover no-repeat;"
        if splash_b64
        else "background:#0a0604;"
    )

    print("Encoding base64...")
    b64 = {k: base64.b64encode(v).decode("ascii") for k, v in raw.items()}
    print(f"Encoded in {time.time() - t0:.1f}s")

    icon_link = (
        f'<link rel="icon" type="image/png" href="data:image/png;base64,{icon_b64}">\n'
        if icon_b64
        else ""
    )

    head = f"""<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">
<title>Minas del Olvido</title>
<meta name="theme-color" content="#0a0604">
{icon_link}<style>
html,body,#canvas{{margin:0;padding:0;border:0}}
body{{background:#0a0604;color:#f0e6d8;overflow:hidden;font-family:Segoe UI,Arial,sans-serif;touch-action:none}}
#canvas{{display:block}}
#canvas:focus{{outline:none}}
#boot{{
  position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;
  {splash_css} z-index:20
}}
#boot::before{{
  content:"";position:absolute;inset:0;
  background:linear-gradient(to top, rgba(6,4,2,.92) 0%, rgba(6,4,2,.55) 22%, rgba(6,4,2,0) 48%);
  pointer-events:none
}}
#boot-ui{{position:relative;z-index:2;width:min(72%,520px);margin:0 0 7vh;display:flex;flex-direction:column;align-items:center;gap:10px}}
#boot h1,#boot p.sub{{display:none}}
#boot #msg{{
  color:#f0d9a0;font-size:13px;letter-spacing:.28em;text-transform:uppercase;margin:0;
  text-shadow:0 2px 8px #000,0 0 12px rgba(255,180,60,.35)
}}
#bar{{
  width:100%;height:16px;background:linear-gradient(180deg,#1a120c,#0c0907);
  border:2px solid #6a4a28;border-radius:10px;overflow:hidden;
  box-shadow:inset 0 1px 3px rgba(0,0,0,.8),0 0 0 1px rgba(255,200,80,.12)
}}
#bar>i{{
  display:block;height:100%;width:0%;
  background:linear-gradient(90deg,#8a5a12 0%,#e0a020 45%,#f5d060 70%,#c87810 100%);
  box-shadow:0 0 10px rgba(255,180,40,.45)
}}
#err{{display:none;position:relative;z-index:2;max-width:28rem;background:rgba(60,25,30,.92);border:1px solid #9b3943;border-radius:.5rem;padding:1rem;text-align:center;margin-bottom:4vh}}
</style>
</head>
<body>
<canvas id="canvas">Canvas no soportado</canvas>
<div id="boot">
  <h1>MINAS DEL OLVIDO</h1>
  <p class="sub">La Veta del Diablo</p>
  <div id="boot-ui">
    <div id="msg">CARGANDO...</div>
    <div id="bar"><i id="barfill"></i></div>
  </div>
  <div id="err"></div>
</div>
<script>
/* Single-file pack — Minas del Olvido (Godot 4.7 Web) */
(function(){{
const MSG = document.getElementById('msg');
const FILL = document.getElementById('barfill');
const ERR = document.getElementById('err');
const BOOT = document.getElementById('boot');
function setMsg(t, p){{ MSG.textContent = t; if(typeof p === 'number') FILL.style.width = Math.max(0,Math.min(100,p)) + '%'; }}
function fail(e){{ console.error(e); ERR.style.display='block'; ERR.textContent = (e && e.message) ? e.message : String(e); }}

const EMBED_B64 = {{
"""

    tail = r"""
};

function b64ToU8(b64){
  const bin = atob(b64);
  const len = bin.length;
  const u8 = new Uint8Array(len);
  for (let i=0;i<len;i++) u8[i] = bin.charCodeAt(i);
  return u8;
}

const FILES = Object.create(null);

function basename(url){
  try {
    const u = String(url);
    const noq = u.split('?')[0].split('#')[0];
    const parts = noq.replace(/\\/g,'/').split('/');
    return parts[parts.length-1] || noq;
  } catch(e){ return String(url); }
}

function mimeFor(name){
  if (name.endsWith('.wasm')) return 'application/wasm';
  if (name.endsWith('.js')) return 'application/javascript';
  if (name.endsWith('.pck')) return 'application/octet-stream';
  return 'application/octet-stream';
}

async function decodeAll(){
  const names = Object.keys(EMBED_B64);
  for (let i=0;i<names.length;i++){
    const name = names[i];
    setMsg('Decodificando ' + name + '…', 5 + (i/names.length)*45);
    await new Promise(r => setTimeout(r, 0));
    FILES[name] = b64ToU8(EMBED_B64[name]);
    EMBED_B64[name] = null;
  }
  setMsg('Archivos listos', 52);
}

function installFetchIntercept(){
  const origFetch = window.fetch.bind(window);
  window.fetch = function(input, init){
    const url = (typeof input === 'string') ? input : (input && input.url) ? input.url : String(input);
    const name = basename(url);
    if (FILES[name]){
      const body = FILES[name];
      return Promise.resolve(new Response(body, {
        status: 200,
        headers: {
          'Content-Type': mimeFor(name),
          'Content-Length': String(body.byteLength || 0)
        }
      }));
    }
    if (/\.(wasm|pck)$/i.test(name) || name === 'index.js'){
      return Promise.reject(new Error('No embebido: ' + name));
    }
    return origFetch(input, init);
  };

  const XO = XMLHttpRequest.prototype.open;
  const XS = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.open = function(method, url){
    this.__sf_url = url;
    return XO.apply(this, arguments);
  };
  XMLHttpRequest.prototype.send = function(body){
    const name = basename(this.__sf_url || '');
    if (FILES[name]){
      const data = FILES[name];
      const self = this;
      setTimeout(function(){
        Object.defineProperty(self, 'readyState', {configurable:true, get:()=>4});
        Object.defineProperty(self, 'status', {configurable:true, get:()=>200});
        Object.defineProperty(self, 'response', {configurable:true, get:()=> data.buffer.slice(data.byteOffset, data.byteOffset+data.byteLength)});
        Object.defineProperty(self, 'responseText', {configurable:true, get:()=> ''});
        Object.defineProperty(self, 'responseType', {configurable:true, get:()=> 'arraybuffer'});
        if (self.onreadystatechange) self.onreadystatechange();
        if (self.onload) self.onload();
      }, 0);
      return;
    }
    return XS.apply(this, arguments);
  };

  if (window.AudioWorklet && AudioWorklet.prototype.addModule){
    const orig = AudioWorklet.prototype.addModule;
    AudioWorklet.prototype.addModule = function(url){
      let name = basename(url);
      if (name === 'godot.audio.worklet.js') name = 'index.audio.worklet.js';
      if (name === 'godot.audio.position.worklet.js') name = 'index.audio.position.worklet.js';
      if (FILES[name]){
        const text = new TextDecoder('utf-8').decode(FILES[name]);
        const blob = new Blob([text], {type: 'application/javascript'});
        return orig.call(this, URL.createObjectURL(blob));
      }
      return orig.call(this, url);
    };
  }
}

function loadEngineScript(){
  setMsg('Cargando motor…', 60);
  const jsBytes = FILES['index.js'];
  const jsText = new TextDecoder('utf-8').decode(jsBytes);
  const blob = new Blob([jsText], {type: 'application/javascript'});
  const url = URL.createObjectURL(blob);
  return new Promise((resolve, reject) => {
    const s = document.createElement('script');
    s.src = url;
    s.onload = () => { URL.revokeObjectURL(url); resolve(); };
    s.onerror = () => reject(new Error('No se pudo cargar index.js embebido'));
    document.body.appendChild(s);
  });
}

async function startGame(){
  setMsg('Iniciando juego…', 75);
  if (typeof Engine === 'undefined') throw new Error('Engine no disponible');

  const wasm = FILES['index.wasm'];
  const pck = FILES['index.pck'];

  const GODOT_CONFIG = {
    args: [],
    canvasResizePolicy: 2,
    emscriptenPoolSize: 8,
    ensureCrossOriginIsolationHeaders: false,
    executable: 'index',
    experimentalVK: false,
    fileSizes: { 'index.pck': pck.byteLength, 'index.wasm': wasm.byteLength },
    focusCanvas: true,
    gdextensionLibs: [],
    godotPoolSize: 4,
    serviceWorker: null,
    mainPack: 'index.pck'
  };

  const engine = new Engine(GODOT_CONFIG);
  if (engine.preloadFile) {
    try {
      await engine.preloadFile(wasm.buffer.slice(wasm.byteOffset, wasm.byteOffset + wasm.byteLength), 'index.wasm');
      await engine.preloadFile(pck.buffer.slice(pck.byteOffset, pck.byteOffset + pck.byteLength), 'index.pck');
    } catch (e) {
      console.warn('preloadFile opcional:', e);
    }
  }

  setMsg('Cargando…', 85);
  await engine.startGame({
    onProgress: function(current, total){
      if (current > 0 && total > 0) {
        const pct = Math.min(100, Math.round(current/total*100));
        setMsg('Cargando… ' + pct + '%', 85 + pct * 0.14);
      } else {
        setMsg('Cargando…', 88);
      }
    }
  });
  setMsg('Listo', 100);
  BOOT.remove();
}

(async function main(){
  try {
    await decodeAll();
    installFetchIntercept();
    await loadEngineScript();
    await startGame();
  } catch (e) {
    fail(e);
  }
})();
})();
</script>
</body>
</html>
"""

    print(f"Writing {OUT} ...")
    with OUT.open("w", encoding="utf-8", newline="\n") as f:
        f.write(head)
        items = list(b64.items())
        for i, (name, data) in enumerate(items):
            f.write(f"  {json.dumps(name)}: \"")
            chunk = 1024 * 1024
            for off in range(0, len(data), chunk):
                f.write(data[off : off + chunk])
            f.write("\"")
            f.write("," if i < len(items) - 1 else "")
            f.write("\n")
            print(f"  embedded {name}")
        f.write(tail)

    mb = OUT.stat().st_size / 1024 / 1024
    print(f"DONE: {OUT}")
    print(f"Size: {mb:.2f} MB in {time.time() - t0:.1f}s")


if __name__ == "__main__":
    main()
