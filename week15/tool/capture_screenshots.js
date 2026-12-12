// Mengambil screenshot aplikasi dari build web secara otomatis.
// Jalankan dari folder week15:
//   flutter build web --release
//   node tool/capture_screenshots.js
const http = require('http');
const fs = require('fs');
const path = require('path');
const os = require('os');
const { spawn } = require('child_process');

const ROOT = path.resolve('build/web');
const OUT = path.resolve('screenshots');
const PORT = 8181;
const CHROME = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';

const MIME = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.css': 'text/css',
  '.png': 'image/png',
  '.wasm': 'application/wasm',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
};

function serve() {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      let filePath = path.join(ROOT, decodeURIComponent(req.url.split('?')[0]));
      if (
        req.url === '/' ||
        !fs.existsSync(filePath) ||
        fs.statSync(filePath).isDirectory()
      ) {
        filePath = path.join(ROOT, 'index.html');
      }
      const ext = path.extname(filePath);
      res.writeHead(200, {
        'Content-Type': MIME[ext] || 'application/octet-stream',
      });
      fs.createReadStream(filePath).pipe(res);
    });
    server.listen(PORT, () => resolve(server));
  });
}

function launchChrome() {
  const profile = path.join(os.tmpdir(), `week15-chrome-${Date.now()}`);
  return spawn(
    CHROME,
    [
      '--headless=new',
      '--remote-debugging-port=9333',
      '--disable-gpu',
      '--enable-unsafe-swiftshader',
      '--hide-scrollbars',
      `--user-data-dir=${profile}`,
      'about:blank',
    ],
    { stdio: 'ignore' },
  );
}

async function waitForDebugger() {
  for (let i = 0; i < 50; i++) {
    try {
      const res = await fetch('http://127.0.0.1:9333/json/version');
      if (res.ok) return;
    } catch (_) {}
    await new Promise((r) => setTimeout(r, 200));
  }
  throw new Error('Chrome debugger tidak siap');
}

class Cdp {
  constructor(ws) {
    this.ws = ws;
    this.id = 0;
    this.pending = new Map();
    ws.onmessage = (event) => {
      const msg = JSON.parse(event.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        msg.error
          ? reject(new Error(JSON.stringify(msg.error)))
          : resolve(msg.result);
      }
    };
  }

  send(method, params = {}) {
    const id = ++this.id;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
}

async function connect() {
  const list = await (
    await fetch('http://127.0.0.1:9333/json/list')
  ).json();
  const page = list.find((t) => t.type === 'page');
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
  });
  return new Cdp(ws);
}

async function screenshot(cdp, name) {
  const { data } = await cdp.send('Page.captureScreenshot', { format: 'png' });
  fs.writeFileSync(path.join(OUT, name), Buffer.from(data, 'base64'));
  console.log(`saved ${name}`);
}

async function enableSemantics(cdp) {
  await cdp.send('Runtime.evaluate', {
    expression: `document.querySelector('flt-semantics-placeholder')?.click()`,
  });
  await new Promise((r) => setTimeout(r, 2000));
}

async function clickButton(cdp, index) {
  const result = await cdp.send('Runtime.evaluate', {
    expression: `(() => {
      const out = [];
      const walk = (root) => {
        for (const el of root.querySelectorAll('*')) {
          out.push(el);
          if (el.shadowRoot) walk(el.shadowRoot);
        }
      };
      walk(document);
      const buttons = out.filter((e) =>
        e.tagName === 'FLT-SEMANTICS' && e.getAttribute('role') === 'button');
      if (!buttons[${index}]) return 'button-tidak-ada';
      buttons[${index}].click();
      return 'ok';
    })()`,
    returnByValue: true,
  });
  return result.result.value;
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const server = await serve();
  const chrome = launchChrome();
  try {
    await waitForDebugger();
    const cdp = await connect();
    await cdp.send('Page.enable');
    await cdp.send('Runtime.enable');
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true });
    await cdp.send('Emulation.setDeviceMetricsOverride', {
      width: 780,
      height: 1688,
      deviceScaleFactor: 1,
      mobile: false,
    });
    await cdp.send('Page.navigate', { url: `http://localhost:${PORT}/` });
    await new Promise((r) => setTimeout(r, 9000));

    await screenshot(cdp, 'app-home.png');
    await enableSemantics(cdp);

    // Tombol pertama pada AppBar adalah ikon Security Status.
    console.log('security:', await clickButton(cdp, 0));
    await new Promise((r) => setTimeout(r, 1500));
    await screenshot(cdp, 'security-status.png');

    // Setelah navigasi, tombol back berada di indeks 0 dan self-test di 1.
    console.log('self-test:', await clickButton(cdp, 1));
    await new Promise((r) => setTimeout(r, 2000));
    await screenshot(cdp, 'security-status-self-test.png');
  } finally {
    chrome.kill();
    server.close();
  }
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
