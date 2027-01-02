import { spawn, execSync } from 'node:child_process';
import fs from 'node:fs';

const BASE = process.env.AUDIT_URL || 'http://100.114.4.35:4391';
const OUT = '/tmp/blink-live-audit';
fs.mkdirSync(OUT, { recursive: true });

// 1. Mechanical Radius Discipline Check (DESIGN.md Law)
const srcRadius = execSync(`grep -rn "border-radius" /home/katon/workspace/personal/blink.blood/website/src/ || true`).toString();
const badRadii = srcRadius.split('\n').filter(Boolean).filter(line => !/border-radius:\s*var\(--r-(box|round|none)\)/.test(line));
if (badRadii.length > 0) {
  console.error('RADIUS AUDIT FAILED:', badRadii);
  process.exit(1);
}

// 1b. Mechanical Zero-FOUC SSR i18n Check: every /zh/ static HTML must ship Chinese H1 in raw SSR HTML (no client-side EN->ZH flash!)
const DIST = '/home/katon/workspace/personal/blink.blood/website/dist';
const ZH_SSR_CHECKS = [
  ['zh/index.html', '单文件'],
  ['zh/docs/index.html', '开发者指南与生产边界'],
  ['zh/studies/index.html', '实测专题'],
  ['zh/changelog/index.html', '更新日志与路线图'],
  ['zh/kol-atlas/index.html', '华语 AI 圈 30 人内容图谱'],
];
for (const [rel, expectedZh] of ZH_SSR_CHECKS) {
  const html = fs.readFileSync(`${DIST}/${rel}`, 'utf8');
  if (!html.includes(expectedZh)) {
    console.error(`SSR i18n FOUC AUDIT FAILED: ${rel} missing static Chinese heading "${expectedZh}"`);
    process.exit(1);
  }
  if (/data-i18n-html=/.test(html)) {
    console.error(`SSR i18n FOUC AUDIT FAILED: ${rel} still contains client-side data-i18n-html`);
    process.exit(1);
  }
}

const chromeBin = ['/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser']
  .find(p => fs.existsSync(p))
  || execSync('find /home/katon/.cache/ms-playwright /root/.cache/ms-playwright -name chrome -o -name headless_shell 2>/dev/null | head -n 1').toString().trim();

const port = 19966 + Math.floor(Math.random() * 1000);
const proc = spawn(chromeBin, [
  '--headless=new', '--no-sandbox', '--disable-gpu',
  `--remote-debugging-port=${port}`, '--window-size=1440,900', 'about:blank'
], { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function getJson(u) {
  for (let i = 0; i < 40; i++) {
    try { const r = await fetch(u); if (r.ok) return await r.json(); } catch {}
    await sleep(150);
  }
  throw new Error('CDP timeout');
}

const ROUTES = ['/', '/zh/', '/kol-atlas/', '/zh/kol-atlas/', '/docs/', '/zh/docs/', '/studies/', '/zh/studies/', '/changelog/', '/zh/changelog/'];
const failures = [];

(async () => {
  try {
    const pages = await getJson(`http://127.0.0.1:${port}/json`);
    const ws = new WebSocket(pages.find(p => p.type === 'page').webSocketDebuggerUrl);
    await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
    let id = 0; const pending = new Map(); let errs = [];
    let loadResolve = () => {};
    ws.onmessage = (ev) => {
      const msg = JSON.parse(ev.data);
      if (msg.id && pending.has(msg.id)) {
        const { res, rej } = pending.get(msg.id); pending.delete(msg.id);
        msg.error ? rej(new Error(msg.error.message)) : res(msg.result);
      } else if (msg.method === 'Page.loadEventFired') loadResolve();
      else if (msg.method === 'Runtime.exceptionThrown') errs.push(msg.params.exceptionDetails.text);
      else if (msg.method === 'Log.entryAdded' && msg.params.entry.level === 'error') errs.push(msg.params.entry.text);
    };
    const send = (m, p = {}) => new Promise((res, rej) => { const mid = ++id; pending.set(mid, { res, rej }); ws.send(JSON.stringify({ id: mid, method: m, params: p })); });
    const nav = async (url) => {
      errs = [];
      const p = new Promise(r => { loadResolve = r; });
      await send('Page.navigate', { url });
      await Promise.race([p, sleep(8000)]);
      await sleep(500);
    };
    const shot = async (name) => {
      const r = await send('Page.captureScreenshot', { format: 'png', fromSurface: true });
      fs.writeFileSync(`${OUT}/${name}`, Buffer.from(r.data, 'base64'));
    };

    await send('Page.enable'); await send('Runtime.enable'); await send('Log.enable');

    for (const [vp, w, h, mob] of [['desk', 1440, 900, false], ['mob', 390, 844, true]]) {
      await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: mob ? 2 : 1, mobile: mob });
      for (const route of ROUTES) {
        await nav(BASE + route);
        const r = await send('Runtime.evaluate', {
          returnByValue: true,
          expression: `(() => {
            const overflow = document.documentElement.scrollWidth > document.documentElement.clientWidth;
            const wraps = [...document.querySelectorAll('.wrap')].map(el => {
              const rect = el.getBoundingClientRect();
              const cs = getComputedStyle(el);
              return { left: Math.round(rect.left), right: Math.round(rect.right), pl: cs.paddingLeft, pr: cs.paddingRight };
            });
            const uniqueLefts = [...new Set(wraps.map(x => x.left))];
            const uniqueRights = [...new Set(wraps.map(x => x.right))];
            const mobNav = document.querySelector('.ds-mob-nav');
            const mobNavClip = mobNav && getComputedStyle(mobNav).display !== 'none'
              ? mobNav.scrollWidth > mobNav.clientWidth + 1
              : false;
            const topInner = document.querySelector('.ds-topbar-inner');
            let topbarClip = null;
            if (topInner) {
              const tr = topInner.getBoundingClientRect();
              const tcs = getComputedStyle(topInner);
              const maxRight = tr.right - parseFloat(tcs.paddingRight) + 1;
              const minLeft = tr.left + parseFloat(tcs.paddingLeft) - 1;
              for (const child of topInner.querySelectorAll('a, button')) {
                const cr = child.getBoundingClientRect();
                if (cr.width === 0 || cr.height === 0) continue;
                if (cr.right > maxRight || cr.left < minLeft) {
                  topbarClip = { text: (child.textContent || child.id || '').trim(), left: Math.round(cr.left), right: Math.round(cr.right), maxRight: Math.round(maxRight) };
                  break;
                }
              }
            }
            const brokenImgs = [...document.querySelectorAll('img')].filter(i => !i.complete || i.naturalWidth === 0).length;
            const h1 = (document.querySelector('h1')?.textContent || '').trim();
            return { overflow, uniqueLefts, uniqueRights, mobNavClip, topbarClip, brokenImgs, h1 };
          })()`
        });
        const d = r.result.value;
        const tag = `${vp} ${route}`;
        if (d.overflow) failures.push(`${tag}: horizontal overflow`);
        if (d.uniqueLefts.length > 1 || d.uniqueRights.length > 1) failures.push(`${tag}: misaligned .wrap lefts=${d.uniqueLefts} rights=${d.uniqueRights}`);
        if (d.mobNavClip) failures.push(`${tag}: mobile subnav clipped`);
        if (d.topbarClip) failures.push(`${tag}: topbar child clipped ${JSON.stringify(d.topbarClip)}`);
        if (d.brokenImgs > 0) failures.push(`${tag}: ${d.brokenImgs} broken images`);
        if (errs.length > 0) failures.push(`${tag}: console errors=${errs.join('; ')}`);
        if (route.startsWith('/zh/')) {
          await shot(`${vp}_${route.replace(/\//g, '_') || 'root'}.png`);
        }
      }
    }
    ws.close();
    if (failures.length > 0) {
      console.error('UI AUDIT FAILED:\n' + failures.join('\n'));
      process.exit(1);
    }
    console.log(`PASS: All ${ROUTES.length} routes x 2 viewports (20 checks) passed radius, alignment, mobile nav, image, and 0-error gates!`);
  } finally { proc.kill('SIGKILL'); }
})();
